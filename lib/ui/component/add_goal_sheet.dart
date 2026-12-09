import 'package:DayOne/core/repository/goalTrasection.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constant/app_colors.dart';
import '../../core/utils/number_format.dart';
import '../../core/repository/goalRepo.dart';
import 'amount_text.dart';
import 'package:DayOne/model/goal_model.dart';
import 'package:DayOne/providers/finance_provider.dart';
import 'package:lottie/lottie.dart';
// ─────────────────────────────────────────────────────────────────────────────
// Add / Edit Goal Bottom Sheet
// ─────────────────────────────────────────────────────────────────────────────
class AddGoalSheet extends StatefulWidget {
  const AddGoalSheet({super.key, this.existing, this.initialType});

  /// When provided, the sheet opens in edit mode prefilled with this goal.
  final GoalModel? existing;

  /// Default type derived from the active tab.
  final GoalType? initialType;

  @override
  State<AddGoalSheet> createState() => _AddGoalSheetState();
}

class _AddGoalSheetState extends State<AddGoalSheet> {
  final _nameCtrl = TextEditingController();
  final _targetAmountCtrl = TextEditingController();
  final _expectSpentAmountCtrl = TextEditingController();
  late GoalType _type;
  bool _submitting = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _nameCtrl.text = widget.existing!.name;
      _targetAmountCtrl.text = widget.existing!.targetAmount.toStringAsFixed(2);
      _expectSpentAmountCtrl.text = widget.existing!.expectedMonthlySpend.toStringAsFixed(2);
      _type = widget.existing!.type;
    } else {
      _type = widget.initialType ?? GoalType.savings;
      _expectSpentAmountCtrl.text = '0.00';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _targetAmountCtrl.dispose();
    _expectSpentAmountCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    final targetAmount = double.tryParse(
      _targetAmountCtrl.text.replaceAll(',', ''),
    );
    final expectedMonthPayment =
        double.tryParse(_expectSpentAmountCtrl.text.replaceAll(',', '')) ?? 0.0;

    if (name.isEmpty || targetAmount == null || targetAmount <= 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Please enter a goal name and valid target amount.',
          ),
          backgroundColor: ThemeColors.of(context).red,
        ),
      );
      return;
    }

    if (expectedMonthPayment < 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Actual amount cannot be negative.'),
          backgroundColor: ThemeColors.of(context).red,
        ),
      );
      return;
    }

    final isComplete =  expectedMonthPayment >= targetAmount && targetAmount > 0;

    setState(() => _submitting = true);
    try {
      final repo = GoalRepository();
      final provider = FinanceProvider();

      if (_isEditing) {
        // ── Edit existing goal ────────────────────────────────────────────
        final updated = await repo.updateGoal(
          widget.existing!.id,
          widget.existing!.copyWith(expectedMonthlySpend: expectedMonthPayment),
          name: name,
          targetAmount: targetAmount,
          type: _type,
        );
        provider.updateGoal(updated, preserveSaved: false);
      } else {
        // ── Create new goal ───────────────────────────────────────────────
        final created = await repo.createGoal(
          name: name,
          targetAmount: targetAmount,
          expectedMonthlySpend: expectedMonthPayment,
          isComplete: isComplete,
          type: _type,
        );
        provider.addGoal(created);
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Failed to update goal: $e'
                : 'Failed to create goal: $e',
          ),
          backgroundColor: ThemeColors.of(context).red,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tc = ThemeColors.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final accent = _type == GoalType.savings
        ? tc.lime
        : const Color(0xFF72B4FF);

    return Container(
      decoration: BoxDecoration(
        color: tc.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: tc.text20,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              _isEditing ? 'Edit Goal' : 'Create New Goal',
              style: TextStyle(
                color: tc.text100,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _isEditing
                  ? 'Update your goal details below.'
                  : 'Set a savings or investment target and track your progress.',
              style: TextStyle(color: tc.text40, fontSize: 13),
            ),
            const SizedBox(height: 20),

            // Type toggle
            Container(
              decoration: BoxDecoration(
                color: tc.surface2,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  _TypeBtn(
                    label: 'Savings',
                    icon: Icons.savings_rounded,
                    selected: _type == GoalType.savings,
                    color: tc.lime,
                    onTap: () => setState(() => _type = GoalType.savings),
                  ),
                  _TypeBtn(
                    label: 'Investment',
                    icon: Icons.trending_up_rounded,
                    selected: _type == GoalType.investment,
                    color: const Color(0xFF72B4FF),
                    onTap: () => setState(() => _type = GoalType.investment),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            _Label('Goal Name', tc),
            const SizedBox(height: 6),
            _Field(
              controller: _nameCtrl,
              hint: 'e.g. Emergency Fund',
              icon: Icons.flag_rounded,
              tc: tc,
            ),
            const SizedBox(height: 14),

            _Label('Expected Monthly Spent Amount', tc),
            const SizedBox(height: 6),
            _Field(
              controller: _expectSpentAmountCtrl,
              hint: '500.00',
              icon: Icons.account_balance_wallet_rounded,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              tc: tc,
            ),
            const SizedBox(height: 14),

            _Label('Target Amount ($activeCurrencySymbol)', tc),
            const SizedBox(height: 6),
            _Field(
              controller: _targetAmountCtrl,
              hint: '6000.00',
              icon: Icons.currency_rupee_rounded,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              tc: tc,
            ),
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: tc.background,
                  disabledBackgroundColor: accent.withValues(alpha: 0.5),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _submitting
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: tc.background,
                        ),
                      )
                    : Text(
                        _isEditing ? 'Save Changes' : 'Create Goal',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Add Amount to Goal Bottom Sheet
// ─────────────────────────────────────────────────────────────────────────────
class AddAmountToGoalSheet extends StatefulWidget {
  const AddAmountToGoalSheet({super.key, required this.goal});

  /// The goal to contribute to. The full model is needed so the repo can
  /// issue a proper update call.
  final GoalModel goal;

  @override
  State<AddAmountToGoalSheet> createState() => _AddAmountToGoalSheetState();
}

class _AddAmountToGoalSheetState extends State<AddAmountToGoalSheet> {
  final _amountCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_amountCtrl.text.replaceAll(',', ''));

    // ── Validation: valid positive amount ───────────────────────────────────
    if (amount == null || amount <= 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please enter a valid amount greater than 0.'),
          backgroundColor: ThemeColors.of(context).red,
        ),
      );
      return;
    }

    // ── Validation: goal not already complete ───────────────────────────────
    if (widget.goal.isCompleted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Goal "${widget.goal.name}" is already complete! 🎉'),
          backgroundColor: ThemeColors.of(context).lime,
        ),
      );
      return;
    }

    // ── Validation: amount must not exceed remaining balance ─────────────────
    final remaining = widget.goal.remaining;
    if (amount > remaining) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Amount exceeds remaining balance '
            '(${compactMoney(remaining)}). '
            'Please enter a smaller amount.',
          ),
          backgroundColor: ThemeColors.of(context).red,
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    // ── Parse numeric goal ID from composite string e.g. "42_S" → 42 ────────
    final idParts = widget.goal.id.split('_');
    final numericGoalId = int.tryParse(idParts.first);
    if (numericGoalId == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Invalid goal ID format: "${widget.goal.id}".'),
          backgroundColor: ThemeColors.of(context).red,
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final repo = GoalRepository();
      final goalTransactionRepo = GoalTrasectionRepository();
      final provider = FinanceProvider();
      final now = DateTime.now();

      // Completion is decided from the balance before this contribution. The
      // API response may carry a stale completion flag, so the dialog is
      // driven by the returned balance instead.
      final wasComplete = widget.goal.isCompleted;

      // 1. Update the goal saved amount on the backend
      final updatedGoal = await repo.addAmountToGoal(
        widget.goal.id,
        amount,
        widget.goal,
      );

      // 2. Record the goal transaction
      await goalTransactionRepo.createGoalTrasection(
        goalId: numericGoalId,
        amount: amount,
        transactionDateTime: now,
      );

      // 3. Sync the provider with the balance the backend now holds.
      provider.addAmountToGoal(widget.goal.id, updatedGoal.savedAmount);

      if (!mounted) return;

      final isJustCompleted =
          !wasComplete && updatedGoal.savedAmount >= widget.goal.targetAmount;
      final completedGoal = isJustCompleted
          ? widget.goal.copyWith(savedAmount: widget.goal.targetAmount)
          : null;

      Navigator.pop(context, completedGoal);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to add amount: $e'),
          backgroundColor: ThemeColors.of(context).red,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tc = ThemeColors.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final remaining = widget.goal.remaining;
    final progress = widget.goal.progress;

    return Container(
      decoration: BoxDecoration(
        color: tc.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: tc.text20,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Add to "${widget.goal.name}"',
            style: TextStyle(
              color: tc.text100,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'How much are you adding to this goal?',
            style: TextStyle(color: tc.text40, fontSize: 13),
          ),
          const SizedBox(height: 14),

          // ── Goal progress info ─────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: tc.surface2,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: tc.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: AmountText(
                        'Saved: ${compactMoney(widget.goal.savedAmount)}',
                        style: TextStyle(color: tc.text70, fontSize: 12),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AmountText(
                        'Target: ${compactMoney(widget.goal.targetAmount)}',
                        textAlign: TextAlign.right,
                        style: TextStyle(color: tc.text70, fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: tc.text20,
                    valueColor: AlwaysStoppedAnimation<Color>(tc.lime),
                    minHeight: 6,
                  ),
                ),
                const SizedBox(height: 6),
                AmountText(
                  remaining <= 0
                      ? 'Goal already complete! 🎉'
                      : 'Remaining: ${compactMoney(remaining)}',
                  style: TextStyle(
                    color: remaining <= 0 ? tc.lime : tc.text40,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          _Label('Amount to Add ($activeCurrencySymbol)', tc),
          const SizedBox(height: 6),
          _Field(
            controller: _amountCtrl,
            hint: '0.00',
            icon: Icons.currency_rupee_rounded,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            tc: tc,
          ),
          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: _submitting ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: tc.lime,
                foregroundColor: tc.background,
                disabledBackgroundColor: tc.lime.withValues(alpha: 0.5),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _submitting
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: tc.background,
                      ),
                    )
                  : const Text(
                      'Add Amount',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Type toggle button ────────────────────────────────────────────────────────
class _TypeBtn extends StatelessWidget {
  const _TypeBtn({
    required this.label,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.all(4),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: selected
              ? Border.all(color: color.withValues(alpha: 0.4))
              : null,
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: selected ? color : ThemeColors.of(context).text40,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected ? color : ThemeColors.of(context).text40,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

// ── Shared field ──────────────────────────────────────────────────────────────
class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.hint,
    required this.icon,
    required this.tc,
    this.keyboardType = TextInputType.text,
  });
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final ThemeColors tc;
  final TextInputType keyboardType;

  @override
  Widget build(BuildContext context) => Container(
    height: 50,
    decoration: BoxDecoration(
      color: tc.surface2,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: tc.border),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: Row(
      children: [
        Icon(icon, color: tc.text40, size: 18),
        const SizedBox(width: 12),
        Expanded(
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            style: TextStyle(color: tc.text100, fontSize: 14),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: tc.text40, fontSize: 14),
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
      ],
    ),
  );
}

// ── Label ─────────────────────────────────────────────────────────────────────
class _Label extends StatelessWidget {
  const _Label(this.text, this.tc);
  final String text;
  final ThemeColors tc;
  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: TextStyle(
      color: tc.text40,
      fontSize: 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.8,
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Goal Completed Pop-up Screen / Dialog
// ─────────────────────────────────────────────────────────────────────────────
void showGoalCompletedDialog(BuildContext context, GoalModel goal) {
  final tc = ThemeColors.of(context);
  final isDark = Theme.of(context).brightness == Brightness.dark;

  showDialog(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        decoration: BoxDecoration(
          color: tc.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: tc.coreAction.withValues(alpha: 0.3),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.1),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 140,
              height: 140,
              child: Lottie.asset(
                'lib/assets/animations/Thumbs up birdie.json',
                fit: BoxFit.contain,
                repeat: true,
                errorBuilder: (context, error, stackTrace) => Icon(
                  Icons.emoji_events_rounded,
                  color: tc.coreAction,
                  size: 60,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ── Pop-Up Title ──────────────────────────────────────────
            Text(
              'Goal Completed! 🎉',
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: 'FiraSans',
                color: tc.text100,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),

            // ── Congratulations Subtitle ──────────────────────────────
            Text(
              'Congratulations! You have successfully completed your goal for "${goal.name}".',
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: 'FiraSans',
                color: tc.text70,
                fontSize: 13,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),

            // ── Goal Details Card ─────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: tc.surface2,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: tc.border,
                  width: 0.8,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Saved',
                        style: TextStyle(fontFamily: 'FiraSans',
                          color: tc.text40,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Flexible(
                        child: AmountText(
                          compactMoney(goal.savedAmount),
                          textAlign: TextAlign.right,
                          style: TextStyle(fontFamily: 'FiraSans',
                            color: tc.coreAction,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: 1.0,
                      minHeight: 8,
                      backgroundColor: tc.text10,
                      valueColor: AlwaysStoppedAnimation<Color>(tc.coreAction),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        color: tc.coreAction,
                        size: 15,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '100% Target Reached',
                        style: TextStyle(fontFamily: 'FiraSans',
                          color: tc.coreAction,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Dismiss Button ────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: tc.coreAction,
                  foregroundColor: tc.background,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'Awesome!',
                  style: TextStyle(fontFamily: 'FiraSans',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
