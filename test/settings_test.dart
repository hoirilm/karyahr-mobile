import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karyahr_mobile/app.dart';
import 'package:karyahr_mobile/core/network/api_client.dart';
import 'package:karyahr_mobile/core/storage/secure_token_storage.dart';
import 'package:karyahr_mobile/features/attendance/data/attendance_repository.dart';
import 'package:karyahr_mobile/features/attendance/data/models/attendance_models.dart';
import 'package:karyahr_mobile/features/auth/data/auth_repository.dart';
import 'package:karyahr_mobile/features/auth/data/models/auth_models.dart';
import 'package:karyahr_mobile/features/auth/presentation/providers/auth_controller.dart';
import 'package:material_ui/material_ui.dart';

class _MemStorage implements TokenStorage {
  String? token = 'valid_token';

  @override
  Future<void> deleteToken() async => token = null;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> writeToken(String value) async => token = value;
}

class _StubAuthRepo extends AuthRepository {
  _StubAuthRepo({
    required super.tokenStorage,
    required SessionInvalidationBus bus,
  }) : super(
          apiClient: ApiClient(
            tokenStorage: tokenStorage,
            invalidationBus: bus,
          ),
        );

  bool passwordChanged = false;
  bool? lastRevokeOthers;

  @override
  Future<AuthUser> me() async => const AuthUser(
        id: 4,
        name: 'Dimas Pratama',
        email: 'dimas@nusantaradigital.test',
        roles: [UserRole(slug: 'employee', name: 'Employee')],
        permissions: UserPermissions(),
        employee: EmployeeInfo(
          publicId: 'emp_01',
          nip: 'ND-004',
          fullName: 'Dimas Pratama',
          workMode: 'wfo',
          branch: BranchInfo(
            id: 2,
            code: 'BDG',
            name: 'Bandung',
            timezone: 'Asia/Jakarta',
            geofenceRadiusM: 150,
          ),
        ),
      );

  @override
  Future<String> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
    bool revokeOtherSessions = true,
  }) async {
    passwordChanged = true;
    lastRevokeOthers = revokeOtherSessions;
    return 'Kata sandi berhasil diperbarui.';
  }
}

class _StubAttendanceRepo extends AttendanceRepository {
  _StubAttendanceRepo({
    required TokenStorage tokenStorage,
    required SessionInvalidationBus bus,
  }) : super(
          apiClient: ApiClient(
            tokenStorage: tokenStorage,
            invalidationBus: bus,
          ),
        );

  @override
  Future<AttendanceTodayResponse> getToday() async => AttendanceTodayResponse(
        serverNowRaw: '2026-12-29T08:10:00+07:00',
        today: '2026-12-29',
        timezone: 'Asia/Jakarta',
        fetchedAtUtc: DateTime.now().toUtc(),
      );
}

void main() {
  testWidgets('Settings opens Change Password and updates password cleanly',
      (tester) async {
    final storage = _MemStorage();
    final bus = SessionInvalidationBus();
    final authRepo = _StubAuthRepo(tokenStorage: storage, bus: bus);
    final attendanceRepo =
        _StubAttendanceRepo(tokenStorage: storage, bus: bus);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          sessionInvalidationBusProvider.overrideWithValue(bus),
          authRepositoryProvider.overrideWithValue(authRepo),
          attendanceRepositoryProvider.overrideWithValue(attendanceRepo),
          deviceNameProvider.overrideWithValue(() async => 'Test Device'),
        ],
        child: const KaryaHrApp(),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Profil'));
    await tester.pump(const Duration(milliseconds: 200));

    // Pastikan menu Pengaturan di bagian bawah sudah dihilangkan (cukup ikon gerigi).
    expect(find.text('Pengaturan'), findsNothing);
    expect(find.byTooltip('Pengaturan'), findsOneWidget);

    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Tema Aplikasi'), findsOneWidget);
    expect(find.text('Foto Profil'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('Sembunyikan Nominal Gaji'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 300));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ganti Kata Sandi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'password123');
    await tester.enterText(fields.at(1), 'baru12345');
    await tester.enterText(fields.at(2), 'baru12345');

    await tester.scrollUntilVisible(
      find.text('Simpan Kata Sandi'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Simpan Kata Sandi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(authRepo.passwordChanged, isTrue);
    expect(authRepo.lastRevokeOthers, isTrue);
    expect(find.text('Kata sandi berhasil diperbarui.'), findsOneWidget);
  });
}
