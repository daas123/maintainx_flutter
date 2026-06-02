import 'package:dio/dio.dart';
import 'api_service.dart';

class NoticeService {
  final ApiService _api = ApiService();

  Future<Response> getNotices() async {
    return await _api.get('/notices');
  }

  Future<Response> createNotice(String title, String body, String type) async {
    return await _api.post('/notices', data: {
      'title': title,
      'body': body,
      'type': type,
    });
  }

  Future<Response> deleteNotice(String id) async {
    return await _api.delete('/notices/$id');
  }
}
