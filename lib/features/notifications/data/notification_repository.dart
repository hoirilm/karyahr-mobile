import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'models/notification_models.dart';

/// Repository notifikasi persisten tersinkron dengan `/api/v1/notifications`.
class NotificationRepository {
  NotificationRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<NotificationsPage> fetchNotifications({
    String filter = 'all',
    String type = 'all',
    int page = 1,
  }) async {
    final response = await _apiClient.get(
      '/notifications',
      queryParameters: {
        if (filter != 'all') 'filter': filter,
        if (type != 'all') 'type': type,
        if (page > 1) 'page': page,
      },
    );
    return NotificationsPage.fromJson(response.data ?? const {});
  }

  Future<String> markRead(String notificationId) async {
    final response = await _apiClient.post(
      '/notifications/$notificationId/read',
    );
    return (response.data?['message'] as String?)?.trim() ??
        'Notifikasi ditandai dibaca.';
  }

  Future<String> markUnread(String notificationId) async {
    final response = await _apiClient.post(
      '/notifications/$notificationId/unread',
    );
    return (response.data?['message'] as String?)?.trim() ??
        'Notifikasi ditandai belum dibaca.';
  }

  Future<int> markAllRead() async {
    final response = await _apiClient.post('/notifications/read-all');
    final raw = response.data?['updated'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return 0;
  }

  Future<({String message, int deleted})> clearRead() async {
    final response = await _apiClient.delete('/notifications/clear-read');
    final raw = response.data?['deleted'];
    final deleted = raw is int ? raw : (raw is num ? raw.toInt() : 0);
    return (
      message: (response.data?['message'] as String?)?.trim() ??
          'Notifikasi terbaca berhasil dibersihkan.',
      deleted: deleted,
    );
  }
}

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepository(ref.watch(apiClientProvider)),
);
