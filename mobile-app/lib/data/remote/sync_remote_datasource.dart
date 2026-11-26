import '../../core/network/dio_client.dart';

class SyncRemoteDatasource {
  SyncRemoteDatasource(this._client);

  final DioClient _client;

  Future<Map<String, dynamic>> pushBatch({
    required String deviceId,
    required List<Map<String, dynamic>> orders,
    required List<Map<String, dynamic>> gpsLogs,
  }) async {
    final response = await _client.dio.post('/sync/push', data: {
      'device_id': deviceId,
      'orders': orders,
      'gps_logs': gpsLogs,
    });
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> pullDelta({String? lastSyncedAt}) async {
    final response = await _client.dio.get(
      '/sync/pull',
      queryParameters: {
        if (lastSyncedAt != null) 'last_synced_at': lastSyncedAt,
      },
    );
    return Map<String, dynamic>.from(response.data as Map);
  }
}
