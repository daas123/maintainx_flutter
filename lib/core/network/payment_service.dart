import 'package:dio/dio.dart';
import 'api_service.dart';

class PaymentService {
  final ApiService _api = ApiService();

  Future<Response> payBill(String billId, double amount, String method) async {
    return await _api.post('/payments', data: {
      'billId': billId,
      'amount': amount,
      'method': method,
    });
  }

  Future<Response> getMyPayments() async {
    return await _api.get('/payments/my');
  }
}
