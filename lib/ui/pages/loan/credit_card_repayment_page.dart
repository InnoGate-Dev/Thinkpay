import 'package:flutter/material.dart';
import '../../../core/constant/app_colors.dart';
import '../../../model/credit_card_model.dart';
import '../../../model/credit_card_repayment_model.dart';
import '../../../services/creditCardRepaymentService.dart';
import '../../../util/credit_card_format.dart';

class CreditCardRepaymentPage extends StatefulWidget {
  const CreditCardRepaymentPage({super.key, required this.card});
  final CreditCardModel card;

  @override
  State<CreditCardRepaymentPage> createState() =>
      _CreditCardRepaymentPageState();
}

class _CreditCardRepaymentPageState extends State<CreditCardRepaymentPage> {
  final _service = CreditCardRepaymentService();
  late Future<_Data> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_Data> _load() async {
    final s = await _service.statements(widget.card.id);
    final r = await _service.repayments(widget.card.id);
    return _Data(s, r);
  }

  Future<void> _reload() async {
    setState(() => _future = _load());
    try {
      await _future;
    } catch (_) {}
  }

  Future<void> _generateStatement() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final thisMonthClose =
        statementCloseFor(now.year, now.month, widget.card.statementDay);
    // Generate for the latest monthly closing date that has arrived.
    // If this month's close is still ahead, use last month's close.
    final date = thisMonthClose.isAfter(today)
        ? statementCloseFor(now.year, now.month - 1, widget.card.statementDay)
        : thisMonthClose;
    try {
      print("Date for statement => $date");
      await _service.generateStatement(widget.card.id, date);
      if (!mounted) return;
      await _reload();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Statement generated for ${fmtShortDate(date)}.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not generate statement: $e')),
        );
      }
    }
  }

  Future<void> _record(CreditCardStatementModel? statement) async {
    if (statement == null || statement.remainingBalance <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Generate or select an unpaid statement first.'),
        ),
      );
      return;
    }
    final amount = TextEditingController(
      text: statement.remainingBalance.toStringAsFixed(2),
    );
    String method = 'BANK_TRANSFER';
    bool busy = false;
    bool allocateExcess = false;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Record repayment',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Text(
                'Statement balance remaining: ${fmtCardMoney(statement.remainingBalance)}',
              ),
              TextField(
                controller: amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Payment amount'),
              ),
              DropdownButtonFormField<String>(
                initialValue: method,
                decoration: const InputDecoration(labelText: 'Payment method'),
                items: const [
                  DropdownMenuItem(
                    value: 'BANK_TRANSFER',
                    child: Text('Bank transfer'),
                  ),
                  DropdownMenuItem(value: 'CASH', child: Text('Cash')),
                  DropdownMenuItem(value: 'OTHER', child: Text('Other')),
                ],
                onChanged: (v) => setSheet(() => method = v ?? method),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: allocateExcess,
                title: const Text('Allocate excess to this statement'),
                subtitle: const Text('Leave excess unallocated unless selected.'),
                onChanged: (v) => setSheet(() => allocateExcess = v ?? false),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: busy
                      ? null
                      : () async {
                          final n = double.tryParse(amount.text);
                          if (n == null || n <= 0) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(
                                content: Text('Enter a positive amount.'),
                              ),
                            );
                            return;
                          }
                          setSheet(() => busy = true);
                          try {
                            final allocation =
                                n > statement.remainingBalance && !allocateExcess
                                    ? statement.remainingBalance
                                    : n;
                            await _service.create(
                              widget.card.id,
                              amount: n,
                              date: DateTime.now(),
                              method: method,
                              allocations: allocation > 0
                                  ? [
                                      {
                                        'statement_id': statement.id,
                                        'amount': allocation.toStringAsFixed(2),
                                      }
                                    ]
                                  : [],
                            );
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          } catch (e) {
                            setSheet(() => busy = false);
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(content: Text('$e')),
                              );
                            }
                          }
                        },
                  child: busy
                      ? const CircularProgressIndicator()
                      : const Text('Save repayment'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    amount.dispose();
    if (ok == true) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final c = ThemeColors.of(context);
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(title: Text('${widget.card.name} repayments')),
      body: FutureBuilder<_Data>(
        future: _future,
        builder: (context, s) {
          if (s.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (s.hasError) {
            return Center(
              child: Text('Could not load repayments: ${s.error}'),
            );
          }
          final d = s.data!;
          final current =
              d.statements.where((x) => x.remainingBalance > 0).firstOrNull;
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Repayment overview',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                if (current == null)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'No unpaid statements yet. Generate a statement to start tracking repayments.',
                      ),
                    ),
                  )
                else
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _line(
                            'Statement balance',
                            fmtCardMoney(current.statementBalance),
                          ),
                          _line('Paid', fmtCardMoney(current.paidAmount)),
                          _line(
                            'Remaining',
                            fmtCardMoney(current.remainingBalance),
                          ),
                          _line(
                            'Minimum payment',
                            fmtCardMoney(current.minimumPayment),
                          ),
                          _line(
                            'Due date',
                            fmtShortDate(current.dueDate),
                          ),
                          _line('Status', current.status),
                          const SizedBox(height: 10),
                          Text(
                            'Interest estimate: ${fmtCardMoney(current.estimatedInterest)}. Informational estimate using APR/365; bank calculations may differ.',
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: () => _record(current),
                            icon: const Icon(Icons.payment),
                            label: const Text('Record repayment'),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _generateStatement,
                    icon: const Icon(Icons.receipt_long),
                    label: const Text('Generate statement'),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Statements',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                for (final x in d.statements)
                  Card(
                    child: ListTile(
                      title: Text(
                        '${fmtShortDate(x.periodStart)} – ${fmtShortDate(x.periodEnd)}',
                      ),
                      subtitle: Text(
                        'Due ${fmtShortDate(x.dueDate)} · ${x.status}\nBalance ${fmtCardMoney(x.statementBalance)} · Paid ${fmtCardMoney(x.paidAmount)} · Remaining ${fmtCardMoney(x.remainingBalance)}',
                      ),
                      isThreeLine: true,
                      trailing: x.remainingBalance > 0
                          ? IconButton(
                              onPressed: () => _record(x),
                              icon: const Icon(Icons.add),
                            )
                          : null,
                    ),
                  ),
                const SizedBox(height: 20),
                Text(
                  'Repayment history',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (d.repayments.isEmpty)
                  const ListTile(title: Text('No repayments recorded yet.')),
                for (final x in d.repayments)
                  ListTile(
                    leading: const Icon(Icons.check_circle_outline),
                    title: Text(fmtCardMoney(x.amount)),
                    subtitle: Text(
                      '${fmtShortDate(x.paymentDate)} · ${x.method} · ${x.status}',
                    ),
                    trailing: x.unallocatedAmount > 0
                        ? Text(
                            'Unallocated ${fmtCardMoney(x.unallocatedAmount)}',
                          )
                        : null,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _line(String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(a)),
            Text(b, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      );
}

class _Data {
  const _Data(this.statements, this.repayments);
  final List<CreditCardStatementModel> statements;
  final List<CreditCardRepaymentModel> repayments;
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
