import 'package:dio/dio.dart';
import 'api_service.dart';

class DashboardService {
  final ApiService _api = ApiService();

  Future<Response> getDashboardData() async {
    return await _api.get('/dashboard');
  }

  Future<Response> castVote(String pollId, int optionIndex) async {
    return await _api.post('/polls/$pollId/vote', data: {
      'optionIndex': optionIndex,
    });
  }
}
