import 'package:dio/dio.dart';
import 'api_service.dart';
import 'api_endpoints.dart';

class AuthService {
  final ApiService _api = ApiService();

  Future<Response> login(String loginValue, String password) async {
    return await _api.post(ApiEndpoints.login, data: {
      'email': loginValue,
      'phone': loginValue,
      'password': password,
    });
  }

  Future<Response> otpLogin(String phone, String otp) async {
    return await _api.post('/auth/otp-login', data: {
      'phone': phone,
      'otp': otp,
    });
  }

  Future<Response> getProfile() async {
    return await _api.get(ApiEndpoints.me);
  }

  Future<Response> getMyFlats() async {
    return await _api.get(ApiEndpoints.myFlats);
  }

  Future<Response> switchFlat(String flatId) async {
    return await _api.post('${ApiEndpoints.switchFlat}/$flatId');
  }

  Future<Response> joinFlat(String buildingCode, String flatNumber, String wing, String ownerName) async {
    return await _api.post(ApiEndpoints.addFlat, data: {
      'buildingCode': buildingCode,
      'flatNumber': flatNumber,
      'wing': wing,
      'ownerName': ownerName,
    });
  }

  Future<Response> getPendingRequests() async {
    return await _api.get('/admin/pending-requests');
  }

  Future<Response> approveRequest(String id) async {
    return await _api.post('/admin/approve-request/$id');
  }

  Future<Response> rejectRequest(String id) async {
    return await _api.post('/admin/reject-request/$id');
  }
}
