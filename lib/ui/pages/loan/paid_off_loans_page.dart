import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:DayOne/core/constant/app_colors.dart';

import '../../../model/loan_model.dart';
import '../../component/loan_card.dart';

class PaidOffLoansPage extends StatelessWidget {
  const PaidOffLoansPage({
    super.key,
    required this.loans,
    required this.onOpenLoan,
    required this.onDeleteLoan,
  });

  final List<LoanModel> loans;
  final ValueChanged<LoanModel> onOpenLoan;
  final ValueChanged<LoanModel> onDeleteLoan;

  @override
  Widget build(BuildContext context) {
    final tc = ThemeColors.of(context);
    return Scaffold(
      backgroundColor: tc.background,
      appBar: AppBar(
        title: Text('Paid Off Loans', style: TextStyle(fontFamily: 'FiraSans',fontWeight: FontWeight.w700)),
      ),
      body: loans.isEmpty
          ? Center(
              child: Text(
                'No paid off loans',
                style: TextStyle(fontFamily: 'FiraSans',color: tc.text40, fontSize: 14),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              itemCount: loans.length,
              itemBuilder: (context, index) {
                final loan = loans[index];
                return Dismissible(
                  key: ValueKey('paid_off_loan_${loan.id}'),
                  direction: DismissDirection.endToStart,
                  confirmDismiss: (_) async {
                    onDeleteLoan(loan);
                    return false;
                  },
                  background: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: tc.accentExpense.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.delete_outline_rounded, color: tc.accentExpense),
                  ),
                  child: LoanCard(loan: loan, onTap: () => onOpenLoan(loan)),
                );
              },
            ),
    );
  }
}
