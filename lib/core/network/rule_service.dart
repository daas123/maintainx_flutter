import 'package:dio/dio.dart';
import 'api_service.dart';

class RuleService {
  final ApiService _api = ApiService();

  Future<Response> getRules() async {
    return await _api.get('/rules');
  }

  Future<Response> createRule(String title, String description) async {
    return await _api.post('/rules', data: {
      'title': title,
      'description': description,
    });
  }

  Future<Response> deleteRule(String id) async {
    return await _api.delete('/rules/$id');
  }
}
