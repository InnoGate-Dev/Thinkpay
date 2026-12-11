import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:DayOne/core/constant/app_colors.dart';
import 'package:DayOne/model/onboarding/onboarding_draft.dart';
import 'package:DayOne/ui/pages/onboarding/steps/step_country.dart';
import 'package:DayOne/ui/pages/onboarding/steps/step_credit_cards.dart';
import 'package:DayOne/ui/pages/onboarding/steps/step_goals.dart';
import 'package:DayOne/ui/pages/onboarding/steps/step_loans.dart';
import 'package:DayOne/ui/pages/onboarding/steps/step_money_list.dart';

/// Onboarding flow: country → income → expenses → cards → loans → goals →
/// account.
///
/// Each step writes into one shared [OnboardingDraft] held here and cached
/// locally as the user moves through the flow. The pages live in an
/// [IndexedStack], and the system back button walks the steps in order.
class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key});

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  /// Data steps are 0–5 (6 steps total).
  static const int _lastStep = 5;
  static const Duration _transition = Duration(milliseconds: 220);

  final OnboardingDraft _draft = OnboardingDraft();
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _restoreDraft();
  }

  Future<void> _restoreDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('onboarding_draft_v1');
    if (saved == null) return;
    try {
      _draft.restore(Map<String, dynamic>.from(jsonDecode(saved) as Map));
      if (mounted) setState(() {});
    } catch (_) {
      await prefs.remove('onboarding_draft_v1');
    }
  }

  Future<void> _saveDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('onboarding_draft_v1', jsonEncode(_draft.toJson()));
  }

  void _goTo(int index) {
    if (index < 0 || index > _lastStep || index == _index) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _index = index);
  }

  Future<void> _back() async {
    await _saveDraft();
    _goTo(_index - 1);
  }

  Future<void> _next() async {
    await _saveDraft();
    if (!mounted) return;
    if (_index < _lastStep) {
      _goTo(_index + 1);
    } else {
      Navigator.pushNamed(context, '/signup');
    }
  }

  @override
  Widget build(BuildContext context) {
    final tc = ThemeColors.of(context);

    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _back();
      },
      child: ColoredBox(
        color: tc.background,
        child: TweenAnimationBuilder<double>(
          key: ValueKey<int>(_index),
          tween: Tween<double>(begin: 0, end: 1),
          duration: _transition,
          curve: Curves.easeOutCubic,
          builder: (context, t, child) => Opacity(
            opacity: 0.35 + 0.65 * t,
            child: Transform.translate(
              offset: Offset(12 * (1 - t), 0),
              child: child,
            ),
          ),
          child: IndexedStack(
            index: _index,
            children: [
              CountryStep(draft: _draft, onNext: _next),
              MoneyListStep(
                draft: _draft,
                isIncome: true,
                stepIndex: 1,
                onNext: _next,
                onBack: _back,
                onSkip: _next,
              ),
              MoneyListStep(
                draft: _draft,
                isIncome: false,
                stepIndex: 2,
                onNext: _next,
                onBack: _back,
                onSkip: _next,
              ),
              // CreditCardsStep(
              //   draft: _draft,
              //   stepIndex: 3,
              //   onNext: _next,
              //   onBack: _back,
              //   onSkip: _next,
              // ),
              LoansStep(
                draft: _draft,
                stepIndex: 4,
                onNext: _next,
                onBack: _back,
                onSkip: _next,
              ),
              GoalsStep(
                draft: _draft,
                stepIndex: 5,
                onNext: _next,
                onBack: _back,
                onSkip: _next,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
