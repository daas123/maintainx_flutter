import 'package:dio/dio.dart';
import 'api_service.dart';

class BillService {
  final ApiService _api = ApiService();

  Future<Response> getMyBills() async {
    return await _api.get('/bills/my');
  }

  Future<Response> getAllBills({
    int? month,
    int? year,
    String? status,
    String? flatId,
    String? wing,
    String? search,
    int? page,
    int? limit,
  }) async {
    final query = <String, dynamic>{};
    if (month != null) query['month'] = month;
    if (year != null) query['year'] = year;
    if (status != null && status.isNotEmpty) query['status'] = status;
    if (flatId != null && flatId.isNotEmpty) query['flatId'] = flatId;
    if (wing != null && wing.isNotEmpty) query['wing'] = wing;
    if (search != null && search.trim().isNotEmpty) query['search'] = search.trim();
    if (page != null) query['page'] = page;
    if (limit != null) query['limit'] = limit;
    return await _api.get('/admin/bills', queryParameters: query);
  }

  Future<Response> generateBills({
    required int month,
    required int year,
    required double overrideAmount,
    int dueDayOfMonth = 25,
    double lateFeeAmount = 0,
    String penaltyMode = 'NONE',
    int minUnpaidMonths = 3,
    double defaulterPenaltyAmount = 0,
    String? defaulterPenaltyNote,
  }) async {
    return await _api.post('/admin/bills/generate', data: {
      'month': month,
      'year': year,
      'overrideAmount': overrideAmount,
      'dueDayOfMonth': dueDayOfMonth,
      'lateFeeAmount': lateFeeAmount,
      'penaltyMode': penaltyMode,
      'minUnpaidMonths': minUnpaidMonths,
      'defaulterPenaltyAmount': defaulterPenaltyAmount,
      if (defaulterPenaltyNote != null && defaulterPenaltyNote.trim().isNotEmpty)
        'defaulterPenaltyNote': defaulterPenaltyNote.trim(),
    });
  }

  Future<Response> updateBillStatus(String billId, Map<String, dynamic> payload) async {
    return await _api.patch('/admin/bills/$billId/status', data: payload);
  }

  Future<Response> adjustBill(String billId, Map<String, dynamic> payload) async {
    return await _api.patch('/admin/bills/$billId/adjust', data: payload);
  }
}
