import '../core/constant/api_endpoints.dart';import '../core/constant/app_config.dart';import '../core/network/api_client.dart';import '../model/credit_card_repayment_model.dart';
class CreditCardRepaymentService {
 final ApiClient _api;CreditCardRepaymentService([ApiClient? api]):_api=api??ApiClient(baseUrl:AppConfig.baseUrl);
 Future<List<CreditCardStatementModel>> statements(int cardId) async {final r=await _api.get(ApiEndpoints.creditCardStatements(cardId));return _list(r).map(CreditCardStatementModel.fromJson).toList();}
 Future<CreditCardStatementModel> current(int cardId) async {final r=await _api.get(ApiEndpoints.currentCreditCardStatement(cardId));return CreditCardStatementModel.fromJson(_obj(r));}
 Future<CreditCardStatementModel> generateStatement(int cardId,DateTime statementDate) async {final dateOnly=DateTime.utc(statementDate.year,statementDate.month,statementDate.day);final r=await _api.post(ApiEndpoints.generateCreditCardStatement(cardId),data:{'statement_date':dateOnly.toIso8601String()});return CreditCardStatementModel.fromJson(_obj(r));}
 Future<List<CreditCardRepaymentModel>> repayments(int cardId) async {final r=await _api.get(ApiEndpoints.creditCardRepayments(cardId));return _list(r).map(CreditCardRepaymentModel.fromJson).toList();}
 Future<void> create(int cardId,{required double amount,required DateTime date,required String method,required List<Map<String,dynamic>> allocations,String? reference,String? notes}) async {await _api.post(ApiEndpoints.creditCardRepayments(cardId),data:{'amount':amount.toStringAsFixed(2),'payment_date':date.toIso8601String(),'payment_method':method,'allocations':allocations,'idempotency_key':'${cardId}_${DateTime.now().microsecondsSinceEpoch}',if(reference!=null&&reference.trim().isNotEmpty)'reference_number':reference.trim(),if(notes!=null&&notes.trim().isNotEmpty)'notes':notes.trim()});}
 List<Map<String,dynamic>> _list(dynamic r){final d=r is Map?r['data']:r;return d is List?d.whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).toList():[];}
 Map<String,dynamic> _obj(dynamic r){final d=r is Map?r['data']:r;return Map<String,dynamic>.from(d as Map);}
}
