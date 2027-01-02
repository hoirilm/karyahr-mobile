import '../../../../core/router/app_router.dart';

/// Filter tipe notifikasi persisten yang selaras dengan API v1 & web KaryaHR.
const List<({String key, String label})> notificationTypeFilters = [
  (key: 'all', label: 'Semua Tipe'),
  (key: 'approval', label: 'Persetujuan'),
  (key: 'announcement', label: 'Pengumuman'),
  (key: 'task', label: 'Tugas'),
  (key: 'poll', label: 'Polling'),
  (key: 'onboarding', label: 'Onboarding'),
  (key: 'reprimand', label: 'SP & Teguran'),
  (key: 'system', label: 'Pengingat'),
];

/// Satu item notifikasi persisten dari `GET /api/v1/notifications`
/// (tersinkron 2-arah dengan inbox lonceng web KaryaHR).
class ServerNotificationItem {
  const ServerNotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.linkUrl,
    required this.readAt,
    required this.createdAt,
  });

  factory ServerNotificationItem.fromJson(Map<String, dynamic> json) {
    return ServerNotificationItem(
      id: (json['id'] ?? '').toString(),
      type: (json['type'] ?? 'system').toString(),
      title: (json['title'] ?? '').toString(),
      body: json['body']?.toString(),
      linkUrl: json['link_url']?.toString(),
      readAt: json['read_at']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }

  final String id;
  final String type;
  final String title;
  final String? body;
  final String? linkUrl;
  final String? readAt;
  final String? createdAt;

  bool get isUnread => readAt == null || readAt!.isEmpty;

  ServerNotificationItem copyWith({
    String? readAt,
    bool clearReadAt = false,
  }) {
    return ServerNotificationItem(
      id: id,
      type: type,
      title: title,
      body: body,
      linkUrl: linkUrl,
      readAt: clearReadAt ? null : (readAt ?? this.readAt),
      createdAt: createdAt,
    );
  }
}

class NotificationsMeta {
  const NotificationsMeta({
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  factory NotificationsMeta.fromJson(Map<String, dynamic> json) {
    return NotificationsMeta(
      currentPage: _toInt(json['current_page'], fallback: 1),
      lastPage: _toInt(json['last_page'], fallback: 1),
      total: _toInt(json['total']),
    );
  }

  final int currentPage;
  final int lastPage;
  final int total;

  bool get hasMore => currentPage < lastPage;
}

class NotificationsPage {
  const NotificationsPage({
    required this.unreadCount,
    required this.items,
    required this.meta,
  });

  factory NotificationsPage.fromJson(Map<String, dynamic> json) {
    final rawList = json['data'];
    final items = rawList is List
        ? rawList
            .whereType<Map<String, dynamic>>()
            .map(ServerNotificationItem.fromJson)
            .where((n) => n.id.isNotEmpty)
            .toList()
        : <ServerNotificationItem>[];
    final metaRaw = json['meta'];
    return NotificationsPage(
      unreadCount: _toInt(json['unread_count']),
      items: items,
      meta: metaRaw is Map<String, dynamic>
          ? NotificationsMeta.fromJson(metaRaw)
          : NotificationsMeta(
              currentPage: 1,
              lastPage: 1,
              total: items.length,
            ),
    );
  }

  final int unreadCount;
  final List<ServerNotificationItem> items;
  final NotificationsMeta meta;

  int get readCountInLoaded => items.where((e) => !e.isUnread).length;

  NotificationsPage copyWith({
    int? unreadCount,
    List<ServerNotificationItem>? items,
    NotificationsMeta? meta,
  }) {
    return NotificationsPage(
      unreadCount: unreadCount ?? this.unreadCount,
      items: items ?? this.items,
      meta: meta ?? this.meta,
    );
  }
}

/// Memetakan `link_url` internal web HRIS ke route aplikasi mobile.
/// Mengembalikan `null` jika halaman hanya tersedia di versi web admin.
String? resolveNotificationMobileRoute(
  String? rawUrl, {
  required bool canApproveTeam,
  required bool hasEmployee,
}) {
  if (rawUrl == null || rawUrl.trim().isEmpty) return null;
  final uri = Uri.tryParse(rawUrl.trim());
  if (uri == null) return null;
  // Tolak URL eksternal agar tetap aman (paritas dengan safeInternalUrl backend).
  if (uri.hasScheme || uri.host.isNotEmpty) return null;

  final path = uri.path;
  final tab = uri.queryParameters['tab'] ?? '';

  if (path == '/kehadiran' || path == '/absensi') {
    if (tab == 'persetujuan') {
      return canApproveTeam ? AppRoutes.approvals : null;
    }
    if (!hasEmployee) return null;
    if (tab == 'cuti') return AppRoutes.leaves;
    if (tab == 'lembur') return AppRoutes.overtimes;
    return AppRoutes.home;
  }

  if (path == '/reimbursement') {
    if (tab == 'persetujuan') {
      return canApproveTeam ? AppRoutes.approvals : null;
    }
    return hasEmployee ? AppRoutes.reimbursements : null;
  }

  if (path == '/payroll') {
    if (!hasEmployee) return null;
    if (tab == 'kasbon') return AppRoutes.loans;
    if (tab == 'bupot' || tab == 'bupot-1721a1') return AppRoutes.bupot;
    if (tab == 'kelola_kasbon') return null; // HR/Finance web panel
    return AppRoutes.payslips;
  }

  if (path.startsWith('/payroll/slip/')) {
    return hasEmployee ? AppRoutes.payslips : null;
  }

  if (path == '/perusahaan') {
    const allowedTabs = {
      'pengumuman',
      'dokumen',
      'polling',
      'tugas',
      'onboarding',
      'aset',
      'sp',
    };
    final targetTab = allowedTabs.contains(tab) ? tab : 'pengumuman';
    return '${AppRoutes.company}?tab=$targetTab';
  }

  if (path == '/beranda') return AppRoutes.home;
  // Setup TOTP 2FA saat ini hanya tersedia di portal web (/settings/security).
  if (path == '/settings/security' || path.startsWith('/settings/two-factor')) {
    return null;
  }
  if (path == '/pengaturan' || path.startsWith('/settings/')) {
    return AppRoutes.settings;
  }
  if (path == '/notifikasi') return AppRoutes.notifications;

  // Menu khusus admin tetap dibuka melalui versi web.
  return null;
}

/// Menandai apakah notifikasi mengarah ke pengaturan 2FA yang hanya tersedia di web.
bool isTwoFactorWebOnlyNotification(ServerNotificationItem item) {
  final rawPath = (item.linkUrl ?? '').trim().toLowerCase();
  if (rawPath == '/settings/security' ||
      rawPath.startsWith('/settings/two-factor')) {
    return true;
  }
  final text = '${item.title} ${item.body ?? ''}'.toLowerCase();
  return text.contains('2fa') || text.contains('dua faktor');
}

int _toInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}
