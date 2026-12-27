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

  Future<Response> getSocietyArchitecture(int societyId) async {
    return await _api.get('/societies/$societyId/architecture');
  }

  Future<Response> joinFlat({
    required String flatId,
    String? buildingCode,
    String? preferredApprovalTarget,
  }) async {
    return await _api.post(ApiEndpoints.addFlat, data: {
      'flatId': flatId,
      if (buildingCode != null && buildingCode.isNotEmpty) 'buildingCode': buildingCode,
      if (preferredApprovalTarget != null && preferredApprovalTarget.isNotEmpty)
        'preferredApprovalTarget': preferredApprovalTarget,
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

  // Flat Owner approval & member management
  Future<Response> getFlatPendingRequests() async {
    return await _api.get('/auth/flat-pending-requests');
  }

  Future<Response> approveFlatMemberRequest(String userFlatId) async {
    return await _api.post('/auth/flat-requests/$userFlatId/approve');
  }

  Future<Response> rejectFlatMemberRequest(String userFlatId) async {
    return await _api.post('/auth/flat-requests/$userFlatId/reject');
  }

  Future<Response> getMyFlatMembers(String flatId) async {
    return await _api.get('/auth/flat-members/$flatId');
  }

  Future<Response> unlinkMyFlatMember(String flatId, String userFlatId) async {
    return await _api.delete('/auth/flat-members/$flatId/$userFlatId');
  }

  Future<Response> updateFlatOwnerDetails({
    required String flatId,
    String? ownerName,
    String? ownerPhone,
    String? residentType,
    String? tenantName,
  }) async {
    return await _api.patch('/admin/flats/$flatId/owner', data: {
      if (ownerName != null) 'ownerName': ownerName,
      if (ownerPhone != null) 'ownerPhone': ownerPhone,
      if (residentType != null) 'residentType': residentType,
      if (tenantName != null) 'tenantName': tenantName,
    });
  }

  Future<Response> addFlatAccount({
    required String flatId,
    required String name,
    required String phone,
    String role = 'RESIDENT',
  }) async {
    return await _api.post('/admin/flats/$flatId/accounts', data: {
      'name': name,
      'phone': phone,
      'role': role,
    });
  }
}
