import 'package:dio/dio.dart';
import 'api_service.dart';

class ExpenseService {
  final ApiService _api = ApiService();

  Future<Response> getExpenses() async {
    return await _api.get('/expenses');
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
