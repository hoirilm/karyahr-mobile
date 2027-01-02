import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karyahr_mobile/core/network/api_client.dart';
import 'package:karyahr_mobile/core/router/app_router.dart';
import 'package:karyahr_mobile/core/storage/secure_token_storage.dart';
import 'package:karyahr_mobile/core/theme/app_theme.dart';
import 'package:karyahr_mobile/core/utils/formatters.dart';
import 'package:karyahr_mobile/features/auth/data/models/auth_models.dart';
import 'package:karyahr_mobile/features/auth/presentation/providers/auth_controller.dart';
import 'package:karyahr_mobile/features/notifications/data/models/notification_models.dart';
import 'package:karyahr_mobile/features/notifications/data/notification_repository.dart';
import 'package:karyahr_mobile/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:material_ui/material_ui.dart';

class _InMemoryTokenStorage implements TokenStorage {
  String? _token;

  @override
  Future<void> deleteToken() async => _token = null;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> writeToken(String token) async => _token = token;
}

class _FakeNotificationRepo extends NotificationRepository {
  _FakeNotificationRepo({required this.items})
      : super(
          ApiClient(
            tokenStorage: _InMemoryTokenStorage(),
            invalidationBus: SessionInvalidationBus(),
          ),
        );

  final List<ServerNotificationItem> items;
  final List<String> readCalls = [];
  final List<String> unreadCalls = [];
  bool markAllCalled = false;
  bool clearReadCalled = false;

  @override
  Future<NotificationsPage> fetchNotifications({
    String filter = 'all',
    String type = 'all',
    int page = 1,
  }) async {
    final filtered = items.where((n) {
      if (filter == 'unread' && !n.isUnread) return false;
      if (type != 'all' && n.type != type) return false;
      return true;
    }).toList();
    return NotificationsPage(
      unreadCount: items.where((n) => n.isUnread).length,
      items: filtered,
      meta: NotificationsMeta(
        currentPage: page,
        lastPage: 1,
        total: filtered.length,
      ),
    );
  }

  @override
  Future<String> markRead(String notificationId) async {
    readCalls.add(notificationId);
    final idx = items.indexWhere((e) => e.id == notificationId);
    if (idx != -1) {
      items[idx] = items[idx].copyWith(readAt: '2027-01-02T14:00:00Z');
    }
    return 'Notifikasi ditandai dibaca.';
  }

  @override
  Future<String> markUnread(String notificationId) async {
    unreadCalls.add(notificationId);
    final idx = items.indexWhere((e) => e.id == notificationId);
    if (idx != -1) {
      items[idx] = items[idx].copyWith(clearReadAt: true);
    }
    return 'Notifikasi ditandai belum dibaca.';
  }

  @override
  Future<int> markAllRead() async {
    markAllCalled = true;
    var count = 0;
    for (var i = 0; i < items.length; i++) {
      if (items[i].isUnread) {
        items[i] = items[i].copyWith(readAt: '2027-01-02T14:00:00Z');
        count++;
      }
    }
    return count;
  }

  @override
  Future<({String message, int deleted})> clearRead() async {
    clearReadCalled = true;
    final before = items.length;
    items.removeWhere((e) => !e.isUnread);
    final deleted = before - items.length;
    return (
      message: '$deleted notifikasi yang sudah dibaca dibersihkan.',
      deleted: deleted,
    );
  }
}

class _AuthedController extends AuthController {
  @override
  AuthState build() => const AuthState.authenticated(
        AuthUser(
          id: 4,
          name: 'Dimas Pratama',
          email: 'dimas@nusantaradigital.test',
          roles: [UserRole(slug: 'employee', name: 'Employee')],
          permissions: UserPermissions(approveTeam: true),
          employee: EmployeeInfo(
            publicId: 'emp_04',
            nip: 'ND-004',
            fullName: 'Dimas Pratama',
            jobPosition: 'Mobile Engineer',
            department: 'Engineering',
            workMode: 'hybrid',
          ),
        ),
      );
}

void main() {
  test('NotificationsPage.fromJson parses API v1 payload accurately', () {
    final page = NotificationsPage.fromJson({
      'unread_count': 2,
      'data': [
        {
          'id': 'ntf_1',
          'type': 'approval',
          'title': 'Cuti Disetujui',
          'body': 'Pengajuan cuti tahunan Anda disetujui.',
          'link_url': '/kehadiran?tab=cuti',
          'read_at': null,
          'created_at': '2027-01-02T12:00:00Z',
        },
        {
          'id': 'ntf_2',
          'type': 'announcement',
          'title': 'Pengumuman Libur',
          'body': null,
          'link_url': '/perusahaan',
          'read_at': '2027-01-02T13:00:00Z',
          'created_at': '2027-01-02T10:00:00Z',
        },
      ],
      'meta': {'current_page': 1, 'last_page': 2, 'total': 22},
    });

    expect(page.unreadCount, 2);
    expect(page.items.length, 2);
    expect(page.items.first.isUnread, isTrue);
    expect(page.items.last.isUnread, isFalse);
    expect(page.meta.hasMore, isTrue);
    expect(page.readCountInLoaded, 1);
  });

  test('resolveNotificationMobileRoute maps ESS/MSS safely & rejects external',
      () {
    expect(
      resolveNotificationMobileRoute(
        '/kehadiran?tab=cuti',
        canApproveTeam: false,
        hasEmployee: true,
      ),
      AppRoutes.leaves,
    );
    expect(
      resolveNotificationMobileRoute(
        '/reimbursement?tab=persetujuan',
        canApproveTeam: true,
        hasEmployee: true,
      ),
      AppRoutes.approvals,
    );
    expect(
      resolveNotificationMobileRoute(
        '/reimbursement?tab=persetujuan',
        canApproveTeam: false,
        hasEmployee: true,
      ),
      isNull,
    );
    expect(
      resolveNotificationMobileRoute(
        '/payroll?tab=kasbon',
        canApproveTeam: false,
        hasEmployee: true,
      ),
      AppRoutes.loans,
    );
    expect(
      resolveNotificationMobileRoute(
        '/payroll?tab=kelola_kasbon',
        canApproveTeam: true,
        hasEmployee: true,
      ),
      isNull,
    );
    expect(
      resolveNotificationMobileRoute(
        'https://evil.example/phishing',
        canApproveTeam: true,
        hasEmployee: true,
      ),
      isNull,
    );
    expect(
      resolveNotificationMobileRoute(
        '/settings/security',
        canApproveTeam: false,
        hasEmployee: true,
      ),
      isNull,
    );
    expect(
      isTwoFactorWebOnlyNotification(
        const ServerNotificationItem(
          id: 'ntf_2fa',
          type: 'system',
          title: 'Aktifkan 2FA',
          body: 'Amankan akun Anda.',
          linkUrl: '/settings/security',
          readAt: null,
          createdAt: null,
        ),
      ),
      isTrue,
    );
  });

  test('AppFormatters.dateTimeShort formats ISO timestamps cleanly', () {
    final formatted = AppFormatters.dateTimeShort('2027-01-02T14:13:00');
    expect(formatted, '2 Jan 2027, 14.13');
    expect(AppFormatters.dateTimeShort(null), '');
  });

  testWidgets('NotificationsScreen uses open/closed envelopes and syncs toggle',
      (tester) async {
    final repo = _FakeNotificationRepo(
      items: [
        const ServerNotificationItem(
          id: 'ntf_unread',
          type: 'approval',
          title: 'Klaim Reimbursement Baru',
          body: 'Dimas mengajukan klaim Rp 150.000.',
          linkUrl: '/reimbursement?tab=persetujuan',
          readAt: null,
          createdAt: '2027-01-02T12:00:00Z',
        ),
        const ServerNotificationItem(
          id: 'ntf_read',
          type: 'announcement',
          title: 'Pengumuman Kantor',
          body: 'Jadwal townhall Jumat.',
          linkUrl: '/perusahaan',
          readAt: '2027-01-02T11:00:00Z',
          createdAt: '2027-01-02T10:00:00Z',
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_AuthedController.new),
          notificationRepositoryProvider.overrideWithValue(repo),
          appNotificationsProvider.overrideWithValue(const []),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const NotificationsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Belum Dibaca (1)'), findsOneWidget);
    expect(find.text('Baru'), findsOneWidget);
    expect(find.byIcon(Icons.mark_email_read_outlined), findsOneWidget);
    expect(find.byIcon(Icons.mark_email_unread_outlined), findsOneWidget);

    // Toggle unread -> read
    await tester.tap(find.byIcon(Icons.mark_email_read_outlined));
    await tester.pumpAndSettle();
    expect(repo.readCalls, ['ntf_unread']);
    expect(find.text('Belum Dibaca'), findsOneWidget);
    expect(find.byIcon(Icons.mark_email_unread_outlined), findsNWidgets(2));

    // Switch filter to unread -> balanced empty state
    await tester.tap(find.text('Belum Dibaca'));
    await tester.pumpAndSettle();
    expect(find.text('Semua notifikasi sudah dibaca'), findsOneWidget);
  });
}
