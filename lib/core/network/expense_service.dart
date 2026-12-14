import 'package:dio/dio.dart';
import 'api_service.dart';

class ExpenseService {
  final ApiService _api = ApiService();

  Future<Response> getExpenses({int? month, int? year}) async {
    final queryParameters = <String, dynamic>{};
    if (month != null) queryParameters['month'] = month;
    if (year != null) queryParameters['year'] = year;
    return await _api.get(
      '/expenses',
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );
  }

  Future<Response> getExpenseSummary() async {
    return await _api.get('/expenses/summary');
  }

  Future<Response> createExpense({
    required String category,
    required double amount,
    required String description,
    required int month,
    required int year,
  }) async {
    return await _api.post('/expenses', data: {
      'category': category,
      'amount': amount,
      'description': description,
      'month': month,
      'year': year,
    });
  }
}
