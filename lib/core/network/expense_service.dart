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

  Future<Response> getExpenseSummary({required int year, int? month}) async {
    return await _api.get('/expenses/summary', queryParameters: {
      'year': year,
      if (month != null) 'month': month,
    });
  }

  Future<Response> createExpense({
    required String category,
    required double amount,
    required String description,
    required int month,
    required int year,
    bool isRecurring = false,
  }) async {
    return await _api.post('/admin/expenses', data: {
      'category': category,
      'amount': amount,
      'description': description,
      'month': month,
      'year': year,
      'isRecurring': isRecurring,
    });
  }

  Future<Response> updateExpense(
    String id, {
    String? category,
    double? amount,
    String? description,
    int? month,
    int? year,
    bool? isRecurring,
  }) async {
    return await _api.put('/admin/expenses/$id', data: {
      if (category != null) 'category': category,
      if (amount != null) 'amount': amount,
      if (description != null) 'description': description,
      if (month != null) 'month': month,
      if (year != null) 'year': year,
      if (isRecurring != null) 'isRecurring': isRecurring,
    });
  }

  Future<Response> deleteExpense(String id) async {
    return await _api.delete('/admin/expenses/$id');
  }
}
