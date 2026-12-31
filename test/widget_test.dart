import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karyahr_mobile/app.dart';
import 'package:karyahr_mobile/core/network/api_client.dart';
import 'package:karyahr_mobile/core/network/api_exception.dart';
import 'package:karyahr_mobile/core/storage/secure_token_storage.dart';
import 'package:karyahr_mobile/features/attendance/data/attendance_repository.dart';
import 'package:karyahr_mobile/features/attendance/data/models/attendance_models.dart';
import 'package:karyahr_mobile/features/auth/data/auth_repository.dart';
import 'package:karyahr_mobile/features/auth/data/models/auth_models.dart';
import 'package:karyahr_mobile/features/auth/presentation/providers/auth_controller.dart';
import 'package:material_ui/material_ui.dart';

class _InMemoryTokenStorage implements TokenStorage {
  String? token;

  @override
  Future<void> deleteToken() async => token = null;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> writeToken(String value) async => token = value;
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository({
    required _InMemoryTokenStorage tokenStorage,
    required SessionInvalidationBus bus,
  })  : _memory = tokenStorage,
        super(
          apiClient: ApiClient(
            tokenStorage: tokenStorage,
            invalidationBus: bus,
          ),
          tokenStorage: tokenStorage,
        );

  final _InMemoryTokenStorage _memory;
  AuthUser? userToReturn;
  ApiException? meError;
  ApiException? loginError;

  @override
  Future<LoginResponse> login({
    required String email,
    required String password,
    required String deviceName,
  }) async {
    if (loginError != null) throw loginError!;
    const user = AuthUser(
      id: 4,
      name: 'Dimas Pratama',
      email: 'dimas@nusantaradigital.test',
      roles: [UserRole(slug: 'employee', name: 'Employee')],
      permissions: UserPermissions(approveTeam: true),
      employee: EmployeeInfo(
        publicId: 'emp_01',
        nip: 'ND-004',
        fullName: 'Dimas Pratama',
        workMode: 'wfo',
        department: 'Engineering',
        jobPosition: 'Mobile Engineer',
        branch: BranchInfo(
          id: 2,
          code: 'BDG',
          name: 'Bandung',
          timezone: 'Asia/Jakarta',
          geofenceRadiusM: 150,
          requireSelfieWfo: true,
          requireSelfieWfa: true,
        ),
      ),
    );
    await _memory.writeToken('fake_sanctum_token');
    return const LoginResponse(
      token: 'fake_sanctum_token',
      tokenType: 'Bearer',
      user: user,
    );
  }

  @override
  Future<AuthUser> me() async {
    if (meError != null) throw meError!;
    return userToReturn!;
  }

  @override
  Future<void> logout() async {
    await _memory.deleteToken();
  }
}

class _FakeAttendanceRepository extends AttendanceRepository {
  _FakeAttendanceRepository({
    required TokenStorage tokenStorage,
    required SessionInvalidationBus bus,
  }) : super(
          apiClient: ApiClient(
            tokenStorage: tokenStorage,
            invalidationBus: bus,
          ),
        );

  @override
  Future<AttendanceTodayResponse> getToday() async {
    return AttendanceTodayResponse(
      serverNowRaw: '2026-12-29T08:05:10+07:00',
      today: '2026-12-29',
      timezone: 'Asia/Jakarta',
      schedule: const AttendanceSchedule(
        name: 'Reguler',
        startTime: '08:00',
        endTime: '17:00',
        lateGraceMinutes: 15,
        workDays: [1, 2, 3, 4, 5],
      ),
      fetchedAtUtc: DateTime.now().toUtc(),
    );
  }

  @override
  Future<AttendanceHistoryResponse> getHistory({required String month}) async {
    return AttendanceHistoryResponse(month: month, records: const []);
  }
}

Widget _buildTestApp({
  required _InMemoryTokenStorage storage,
  required _FakeAuthRepository repo,
  required _FakeAttendanceRepository attendanceRepo,
  required SessionInvalidationBus bus,
}) {
  return ProviderScope(
    overrides: [
      tokenStorageProvider.overrideWithValue(storage),
      sessionInvalidationBusProvider.overrideWithValue(bus),
      authRepositoryProvider.overrideWithValue(repo),
      attendanceRepositoryProvider.overrideWithValue(attendanceRepo),
      deviceNameProvider.overrideWithValue(() async => 'Test Device'),
    ],
    child: const KaryaHrApp(),
  );
}

void main() {
  testWidgets('redirects unauthenticated user to LoginScreen', (tester) async {
    final storage = _InMemoryTokenStorage();
    final bus = SessionInvalidationBus();
    final repo = _FakeAuthRepository(tokenStorage: storage, bus: bus);
    final attendanceRepo =
        _FakeAttendanceRepository(tokenStorage: storage, bus: bus);

    await tester.pumpWidget(_buildTestApp(
      storage: storage,
      repo: repo,
      attendanceRepo: attendanceRepo,
      bus: bus,
    ));
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke KaryaHR'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });

  testWidgets('shows validation messages on empty submit', (tester) async {
    final storage = _InMemoryTokenStorage();
    final bus = SessionInvalidationBus();
    final repo = _FakeAuthRepository(tokenStorage: storage, bus: bus);
    final attendanceRepo =
        _FakeAttendanceRepository(tokenStorage: storage, bus: bus);

    await tester.pumpWidget(_buildTestApp(
      storage: storage,
      repo: repo,
      attendanceRepo: attendanceRepo,
      bus: bus,
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);
  });

  testWidgets('login navigates to HomeScreen and logout returns to LoginScreen',
      (tester) async {
    final storage = _InMemoryTokenStorage();
    final bus = SessionInvalidationBus();
    final repo = _FakeAuthRepository(tokenStorage: storage, bus: bus);
    final attendanceRepo =
        _FakeAttendanceRepository(tokenStorage: storage, bus: bus);

    await tester.pumpWidget(_buildTestApp(
      storage: storage,
      repo: repo,
      attendanceRepo: attendanceRepo,
      bus: bus,
    ));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'dimas@nusantaradigital.test');
    await tester.enterText(fields.at(1), 'password123');
    await tester.tap(find.text('Masuk'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(storage.token, 'fake_sanctum_token');
    expect(find.textContaining('Dimas'), findsOneWidget);
    expect(find.text('Geser untuk Clock-In'), findsOneWidget);
    expect(find.text('Ajukan Cepat'), findsOneWidget);
    expect(find.text('Sisa Cuti'), findsNothing);
    expect(find.text('Bulan Ini'), findsNothing);

    await tester.tap(find.text('Profil'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('BDG — Bandung'), findsOneWidget);

    // Back dari tab selain Beranda kembali ke Beranda (ala Instagram)
    final popped = await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 200));
    expect(popped, isTrue);
    expect(find.text('Geser untuk Clock-In'), findsOneWidget);

    await tester.tap(find.text('Profil'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('BDG — Bandung'), findsOneWidget);

    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    await tester.scrollUntilVisible(
      find.text('Keluar'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
    await tester.pumpAndSettle();

    expect(storage.token, isNull);
    expect(find.text('Masuk ke KaryaHR'), findsOneWidget);
  });

  testWidgets('expired stored token clears token and shows notice on login',
      (tester) async {
    final storage = _InMemoryTokenStorage()..token = 'expired_token';
    final bus = SessionInvalidationBus();
    final repo = _FakeAuthRepository(tokenStorage: storage, bus: bus)
      ..meError = const ApiException(
        statusCode: 401,
        isUnauthorized: true,
        message: 'Sesi Anda telah berakhir. Silakan masuk kembali.',
      );
    final attendanceRepo =
        _FakeAttendanceRepository(tokenStorage: storage, bus: bus);

    await tester.pumpWidget(_buildTestApp(
      storage: storage,
      repo: repo,
      attendanceRepo: attendanceRepo,
      bus: bus,
    ));
    await tester.pumpAndSettle();

    expect(storage.token, isNull);
    expect(find.text('Masuk ke KaryaHR'), findsOneWidget);
    expect(
      find.text('Sesi Anda telah berakhir. Silakan masuk kembali.'),
      findsOneWidget,
    );
  });
}
