import 'package:dio/dio.dart';
import 'api_service.dart';

class HelpService {
  final ApiService _api = ApiService();

  Future<Response> getHelpData() async {
    return await _api.get('/help');
  }
}
