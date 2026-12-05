import 'package:dio/dio.dart';
import 'package:maintain_x/core/network/api_endpoints.dart';
import 'package:maintain_x/core/network/api_service.dart';

class CommitteeService {
  final ApiService _apiService = ApiService();

  Future<Response> getSocietyCommittee() async {
    return await _apiService.get(ApiEndpoints.committee);
  }

  Future<Response> getAdminCommitteeFlats() async {
    return await _apiService.get(ApiEndpoints.adminCommittee);
  }

  Future<Response> updateCommitteeRole(
    String flatId, {
    required String committeeRole,
    bool? isBuildingAdmin,
    bool replaceExisting = false,
  }) async {
    return await _apiService.put(
      '${ApiEndpoints.adminCommittee}/$flatId/role',
      data: {
        'committeeRole': committeeRole,
        if (isBuildingAdmin != null) 'isBuildingAdmin': isBuildingAdmin,
        'replaceExisting': replaceExisting,
      },
    );
  }

  Future<Response> toggleFlatAdminAccess(
    String flatId, {
    bool? isBuildingAdmin,
  }) async {
    return await _apiService.post(
      '${ApiEndpoints.adminCommittee}/$flatId/toggle-admin',
      data: {
        if (isBuildingAdmin != null) 'isBuildingAdmin': isBuildingAdmin,
      },
    );
  }
}
