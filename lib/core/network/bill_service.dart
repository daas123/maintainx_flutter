import 'package:dio/dio.dart';
import 'api_service.dart';

class BillService {
  final ApiService _api = ApiService();

  Future<Response> getMyBills() async {
    return await _api.get('/bills/my');
  }

  Future<Response> getAllBills({int? month, int? year, String? status, String? flatId}) async {
    final query = <String, dynamic>{};
    if (month != null) query['month'] = month;
    if (year != null) query['year'] = year;
    if (status != null) query['status'] = status;
    if (flatId != null) query['flatId'] = flatId;
    return await _api.get('/admin/bills', queryParameters: query);
  }

  Future<Response> generateBills({
    required int month,
    required int year,
    required double overrideAmount,
    int dueDayOfMonth = 25,
    double lateFeeAmount = 0,
  }) async {
    return await _api.post('/admin/bills/generate', data: {
      'month': month,
      'year': year,
      'overrideAmount': overrideAmount,
      'dueDayOfMonth': dueDayOfMonth,
      'lateFeeAmount': lateFeeAmount,
    });
  }

  Future<Response> updateBillStatus(String billId, Map<String, dynamic> payload) async {
    return await _api.patch('/admin/bills/$billId/status', data: payload);
  }

  Future<Response> adjustBill(String billId, Map<String, dynamic> payload) async {
    return await _api.patch('/admin/bills/$billId/adjust', data: payload);
  }
}
