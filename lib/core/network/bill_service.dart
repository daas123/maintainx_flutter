import 'package:dio/dio.dart';
import 'api_service.dart';

class BillService {
  final ApiService _api = ApiService();

  Future<Response> getMyBills() async {
    return await _api.get('/bills/my');
  }

  Future<Response> getAllBills({int? month, int? year, String? status}) async {
    final query = <String, dynamic>{};
    if (month != null) query['month'] = month;
    if (year != null) query['year'] = year;
    if (status != null) query['status'] = status;
    return await _api.get('/admin/bills', queryParameters: query);
  }

  Future<Response> generateBills({required int month, required int year, required double overrideAmount}) async {
    return await _api.post('/admin/bills/generate', data: {
      'month': month,
      'year': year,
      'overrideAmount': overrideAmount,
      'dueDayOfMonth': 10,
      'lateFeeAmount': 0
    });
  }
}
