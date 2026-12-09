import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:DayOne/core/constant/app_colors.dart';
import 'package:DayOne/core/utils/number_format.dart';

import '../../../core/errors/exceptions.dart';
import '../../../model/loan_model.dart';
import '../../../model/loan_payment_model.dart';
import '../../../services/loan_service.dart';


/// Shows a bottom sheet to record a payment against [loan].
/// Returns the created [LoanPaymentModel], or null if the sheet was dismissed.
Future<LoanPaymentModel?> showAddPaymentSheet({
  required BuildContext context,
  required LoanModel loan,
  LoanService? service,
}) {
  final activeService = service ?? LoanService();
  return showModalBottomSheet<LoanPaymentModel>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AddPaymentSheet(loan: loan, service: activeService),
  );
}

class _AddPaymentSheet extends StatefulWidget {
  const _AddPaymentSheet({required this.loan, required this.service});
  final LoanModel loan;
  final LoanService service;

  @override
  State<_AddPaymentSheet> createState() => _AddPaymentSheetState();
}

class _AddPaymentSheetState extends State<_AddPaymentSheet> {
  late final TextEditingController _amountCtrl = TextEditingController(
    text: widget.loan.monthlyPayment % 1 == 0
        ? widget.loan.monthlyPayment.toInt().toString()
        : widget.loan.monthlyPayment.toStringAsFixed(2),
  );
  final TextEditingController _noteCtrl = TextEditingController();
  late DateTime _paidAt = DateTime.now();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_amountCtrl.text.trim());
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Enter a valid amount');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final payment = await widget.service.addPayment(
        LoanPaymentModel(
          id: 0,
          loanId: widget.loan.id,
          amount: amount,
          paidAt: _paidAt,
          note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        ),
      );
      if (mounted) Navigator.pop(context, payment);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e is ApiException
              ? e.message
              : 'Could not record the payment. Please try again.';
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tc = ThemeColors.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: BoxDecoration(
          color: tc.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(color: tc.text20, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            Text('Record Payment', style: TextStyle(fontFamily: 'FiraSans',color: tc.text100, fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(widget.loan.purpose, style: TextStyle(fontFamily: 'FiraSans',color: tc.text40, fontSize: 12)),
            const SizedBox(height: 18),

            Text('Amount', style: TextStyle(fontFamily: 'FiraSans',color: tc.text70, fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextField(
              controller: _amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: TextStyle(fontFamily: 'FiraSans',color: tc.text100, fontSize: 15, fontWeight: FontWeight.w700),
              decoration: InputDecoration(
                prefixText: '$activeCurrencySymbol ',
                filled: true,
                fillColor: tc.surface2,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
            const SizedBox(height: 14),

            Text('Payment Date', style: TextStyle(fontFamily: 'FiraSans',color: tc.text70, fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () async {
                final now = DateTime.now();
                final firstDate = widget.loan.startDate.isAfter(now)
                    ? now.subtract(const Duration(days: 365))
                    : widget.loan.startDate;
                final initialDate = _paidAt.isBefore(firstDate)
                    ? firstDate
                    : (_paidAt.isAfter(now) ? now : _paidAt);
                final picked = await showDatePicker(
                  context: context,
                  initialDate: initialDate,
                  firstDate: firstDate,
                  lastDate: now,
                );
                if (picked != null) setState(() => _paidAt = picked);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(color: tc.surface2, borderRadius: BorderRadius.circular(10)),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_outlined, size: 16, color: tc.text40),
                    const SizedBox(width: 10),
                    Text(
                      '${_paidAt.year}-${_paidAt.month.toString().padLeft(2, '0')}-${_paidAt.day.toString().padLeft(2, '0')}',
                      style: TextStyle(fontFamily: 'FiraSans',color: tc.text100, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Text('Note (optional)', style: TextStyle(fontFamily: 'FiraSans',color: tc.text70, fontSize: 12, fontWeight: FontWeight.w600)),
            // const SizedBox(height: 6),
            // TextField(
            //   controller: _noteCtrl,
            //   style: TextStyle(fontFamily: 'FiraSans',color: tc.text100, fontSize: 13),
            //   decoration: InputDecoration(
            //     hintText: 'e.g. Paid via bank transfer',
            //     hintStyle: TextStyle(fontFamily: 'FiraSans',color: tc.text20, fontSize: 13),
            //     filled: true,
            //     fillColor: tc.surface2,
            //     border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
            //     contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            //   ),
            // ),

            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: TextStyle(fontFamily: 'FiraSans',color: tc.accentExpense, fontSize: 12)),
            ],

            const SizedBox(height: 20),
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
                    : const Text('Save Payment'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
