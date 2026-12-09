import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:DayOne/core/constant/app_colors.dart';
import 'package:DayOne/core/utils/number_format.dart';

import '../../../model/loan_model.dart';
import '../../../services/loan_service.dart';


class AddLoanPage extends StatefulWidget {
  AddLoanPage({super.key, LoanService? service})
      : service = service ?? LoanService();
  final LoanService service;

  @override
  State<AddLoanPage> createState() => _AddLoanPageState();
}

class _AddLoanPageState extends State<AddLoanPage> {
  final _formKey = GlobalKey<FormState>();
  final _purposeCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _rateCtrl = TextEditingController();
  final _durationCtrl = TextEditingController();
  final _paymentCtrl = TextEditingController();
  DateTime _startDate = DateTime.now();
  bool _submitting = false;
  String? _error;
  double? _calculatedInterestRate;
  bool _rateManuallyEdited = false;
  bool _paymentManuallyEdited = false;

  @override
  void dispose() {
    _purposeCtrl.dispose();
    _amountCtrl.dispose();
    _rateCtrl.dispose();
    _durationCtrl.dispose();
    _paymentCtrl.dispose();
    super.dispose();
  }

  /// Derives the nominal annual rate from principal, installment and term.
  /// The monthly rate is the solution to payment = P*r/(1-(1+r)^-n).
  double? _impliedAnnualRate(double principal, double payment, int months) {
    if (principal <= 0 || payment <= 0 || months <= 0) return null;
    if (payment * months < principal) return null;
    if ((payment * months - principal).abs() < 0.005) return 0;

    double amountAt(double monthlyRate) {
      final growth = (1 + monthlyRate).pow(months);
      return payment * (1 - 1 / growth) / monthlyRate;
    }

    var low = 0.0;
    var high = 1.0;
    while (amountAt(high) > principal && high < 1e6) {
      high *= 2;
    }
    for (var i = 0; i < 100; i++) {
      final mid = (low + high) / 2;
      if (amountAt(mid) > principal) {
        low = mid;
      } else {
        high = mid;
      }
    }
    return ((low + high) / 2) * 12 * 100;
  }

  void _suggestFromInputs({required bool rateWasEdited}) {
    final principal = double.tryParse(_amountCtrl.text.trim());
    final months = int.tryParse(_durationCtrl.text.trim());
    if (principal == null || principal <= 0 || months == null || months <= 0) return;

    if (rateWasEdited || (_rateManuallyEdited && !_paymentManuallyEdited)) {
      final annualRate = double.tryParse(_rateCtrl.text.trim());
      if (annualRate == null || annualRate < 0) return;
      final monthlyRate = annualRate / 1200;
      final payment = monthlyRate == 0
          ? principal / months
          : principal * monthlyRate / (1 - 1 / (1 + monthlyRate).pow(months));
      _paymentCtrl.value = TextEditingValue(
        text: payment.toStringAsFixed(2),
        selection: TextSelection.collapsed(offset: payment.toStringAsFixed(2).length),
      );
      _paymentManuallyEdited = false;
      return;
    }

    final payment = double.tryParse(_paymentCtrl.text.trim());
    final rate = payment == null ? null : _impliedAnnualRate(principal, payment, months);
    _calculatedInterestRate = rate;
    _rateCtrl.value = TextEditingValue(
      text: rate?.toStringAsFixed(2) ?? '',
      selection: TextSelection.collapsed(offset: rate?.toStringAsFixed(2).length ?? 0),
    );
    _rateManuallyEdited = false;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final draft = LoanModel(
        id: 0,
        userId: 0,
        purpose: _purposeCtrl.text.trim(),
        amount: double.parse(_amountCtrl.text.trim()),
        interestRate: double.parse(_rateCtrl.text.trim()),
        loanDurationMonths: int.parse(_durationCtrl.text.trim()),
        monthlyPayment: double.parse(_paymentCtrl.text.trim()),
        startDate: _startDate,
        status: LoanStatus.active,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      final created = await widget.service.createLoan(draft);
      if (mounted) Navigator.pop(context, created);
    } catch (_) {
      setState(() {
        _error = 'Could not create the loan. Please check your details and try again.';
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tc = ThemeColors.of(context);
    return Scaffold(
      backgroundColor: tc.background,
      appBar: AppBar(
        backgroundColor: tc.background,
        elevation: 0,
        title: Text('Add Loan', style: TextStyle(fontFamily: 'FiraSans',color: tc.text100, fontSize: 17, fontWeight: FontWeight.w700)),
        iconTheme: IconThemeData(color: tc.text100),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            _label(tc, 'Loan Purpose'),
            _textField(tc, _purposeCtrl, hint: 'e.g. Home Renovation', validator: _req),
            const SizedBox(height: 16),

            _label(tc, 'Principal Amount'),
            _textField(
              tc,
              _amountCtrl,
              hint: '0.00',
              prefix: '$activeCurrencySymbol ',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: _reqNumber,
              onChanged: (_) => setState(() => _suggestFromInputs(rateWasEdited: false)),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label(tc, 'Interest Rate (% p.a.)'),
                      _textField(
                        tc,
                        _rateCtrl,
                        hint: '0.00',
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        suffix: '% p.a.',
                        validator: _reqNumber,
                        onChanged: (_) {
                          _rateManuallyEdited = true;
                          _calculatedInterestRate = double.tryParse(_rateCtrl.text.trim());
                          setState(() => _suggestFromInputs(rateWasEdited: true));
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label(tc, 'Duration (months)'),
                      _textField(
                        tc,
                        _durationCtrl,
                        hint: '0',
                        keyboardType: TextInputType.number,
                        validator: _reqNumber,
                        onChanged: (_) => setState(() => _suggestFromInputs(rateWasEdited: false)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            _label(tc, 'Monthly Payment'),
            _textField(
              tc,
              _paymentCtrl,
              hint: '0.00',
              prefix: '$activeCurrencySymbol ',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: _reqNumber,
              onChanged: (_) {
                _paymentManuallyEdited = true;
                setState(() => _suggestFromInputs(rateWasEdited: false));
              },
            ),
            const SizedBox(height: 16),

            _label(tc, 'Start Date'),
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _startDate,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (picked != null) setState(() => _startDate = picked);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                decoration: BoxDecoration(color: tc.surface2, borderRadius: BorderRadius.circular(10)),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_outlined, size: 16, color: tc.text40),
                    const SizedBox(width: 10),
                    Text(
                      '${_startDate.year}-${_startDate.month.toString().padLeft(2, '0')}-${_startDate.day.toString().padLeft(2, '0')}',
                      style: TextStyle(fontFamily: 'FiraSans',color: tc.text100, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),

            if (_error != null) ...[
              const SizedBox(height: 14),
              Text(_error!, style: TextStyle(fontFamily: 'FiraSans',color: tc.accentExpense, fontSize: 12)),
            ],

            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: tc.coreAction,
                  foregroundColor: tc.background,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _submitting
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: tc.background),
                      )
                    : const Text('Create Loan'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(ThemeColors tc, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: TextStyle(fontFamily: 'FiraSans',color: tc.text70, fontSize: 12, fontWeight: FontWeight.w600)),
      );

  Widget _textField(
    ThemeColors tc,
    TextEditingController ctrl, {
    String? hint,
    String? prefix,
    String? suffix,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    void Function(String)? onChanged,
    bool readOnly = false,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboardType,
      validator: validator,
      onChanged: onChanged,
      readOnly: readOnly,
      style: TextStyle(fontFamily: 'FiraSans',color: tc.text100, fontSize: 14, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        hintText: hint,
        prefixText: prefix,
        suffixText: suffix,
        hintStyle: TextStyle(fontFamily: 'FiraSans',color: tc.text20, fontSize: 13),
        filled: true,
        fillColor: tc.surface2,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: tc.accentExpense)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }

  String? _req(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;

  String? _reqNumber(String? v) {
    if (v == null || v.trim().isEmpty) return 'Required';
    final number = double.tryParse(v.trim());
    if (number == null || number < 0) return 'Enter a valid non-negative number';
    return null;
  }
}

extension on double {
  double pow(int exponent) {
    var result = 1.0;
    for (var i = 0; i < exponent; i++) {
      result *= this;
    }
    return result;
  }
}
