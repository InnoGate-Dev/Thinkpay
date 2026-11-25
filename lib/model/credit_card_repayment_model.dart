class CreditCardStatementModel {
  const CreditCardStatementModel({required this.id,required this.cardId,required this.statementDate,required this.periodStart,required this.periodEnd,required this.dueDate,required this.statementBalance,required this.minimumPayment,required this.paidAmount,required this.remainingBalance,required this.status,required this.estimatedInterest});
  final int id,cardId; final DateTime statementDate,periodStart,periodEnd,dueDate; final double statementBalance,minimumPayment,paidAmount,remainingBalance,estimatedInterest; final String status;
  factory CreditCardStatementModel.fromJson(Map<String,dynamic> j)=>CreditCardStatementModel(id:_i(j['id']),cardId:_i(j['credit_card_id']),statementDate:_d(j['statement_date']),periodStart:_d(j['billing_period_start']),periodEnd:_d(j['billing_period_end']),dueDate:_d(j['due_date']),statementBalance:_n(j['statement_balance']),minimumPayment:_n(j['actual_minimum_payment_amount']??j['minimum_payment_amount']),paidAmount:_n(j['paid_amount']),remainingBalance:_n(j['remaining_balance']),status:'${j['status']??'UNPAID'}',estimatedInterest:_n(j['estimated_interest']));
}
class CreditCardRepaymentModel {
  const CreditCardRepaymentModel({required this.id,required this.cardId,required this.paymentDate,required this.amount,required this.method,required this.status,required this.unallocatedAmount});
  final int id,cardId;final DateTime paymentDate;final double amount,unallocatedAmount;final String method,status;
  factory CreditCardRepaymentModel.fromJson(Map<String,dynamic> j)=>CreditCardRepaymentModel(id:_i(j['id']),cardId:_i(j['credit_card_id']),paymentDate:_d(j['payment_date']),amount:_n(j['amount']),method:'${j['payment_method']??'OTHER'}',status:'${j['status']??'COMPLETED'}',unallocatedAmount:_n(j['unallocated_amount']));
}
int _i(dynamic v)=>int.tryParse('$v')??0;double _n(dynamic v)=>double.tryParse('$v')??0;DateTime _d(dynamic v)=>DateTime.tryParse('$v')??DateTime.now();
