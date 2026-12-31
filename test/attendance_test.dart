import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karyahr_mobile/app.dart';
import 'package:karyahr_mobile/core/network/api_client.dart';
import 'package:karyahr_mobile/core/storage/secure_token_storage.dart';
import 'package:karyahr_mobile/core/utils/formatters.dart';
import 'package:karyahr_mobile/features/attendance/data/attendance_repository.dart';
import 'package:karyahr_mobile/features/attendance/data/device_sensors.dart';
import 'package:karyahr_mobile/features/attendance/data/models/attendance_models.dart';
import 'package:karyahr_mobile/features/attendance/presentation/screens/attendance_clock_screen.dart';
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
          department: 'Engineering',
          jobPosition: 'Mobile Engineer',
          branch: BranchInfo(
            id: 2,
            code: 'BDG',
            name: 'Bandung',
            timezone: 'Asia/Jakarta',
            latitude: -6.9175,
            longitude: 107.6191,
            geofenceRadiusM: 150,
            requireSelfieWfo: false,
            requireSelfieWfa: false,
          ),
        ),
      );
}

class _MockLocationService implements LocationService {
  _MockLocationService({required this.snapshot, required this.distance});

  final ClockLocationSnapshot snapshot;
  final int distance;

  @override
  Future<ClockLocationSnapshot> getCurrentLocation() async => snapshot;

  @override
  int distanceMeters({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) =>
      distance;

  @override
  Future<void> openAppSettings() async {}
}

class _MockSelfieService implements SelfieCaptureService {
  @override
  Future<String?> captureFrontSelfie() async => null;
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

  bool? lastIsMockLocation;
  String? lastWorkMode;

  @override
  Future<AttendanceTodayResponse> getToday() async => AttendanceTodayResponse(
        serverNowRaw: '2026-12-29T08:10:00+07:00',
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

  @override
  Future<ClockActionResult> clockIn({
    required String workMode,
    double? lat,
    double? lng,
    String? notes,
    required bool isMockLocation,
    String? selfiePath,
  }) async {
    lastWorkMode = workMode;
    lastIsMockLocation = isMockLocation;
    return ClockActionResult(
      message: isMockLocation
          ? 'Clock-In tercatat namun ditandai perlu tinjauan HR.'
          : 'Clock-In berhasil dicatat.',
      record: AttendanceRecord(
        id: 99,
        workDate: '2026-12-29',
        workMode: workMode,
        status: isMockLocation ? 'present' : 'present',
        clockInAt: '2026-12-29T08:10:00+07:00',
        clockInDistanceM: 420,
        needsReview: isMockLocation,
      ),
    );
  }

  @override
  Future<AttendanceHistoryResponse> getHistory({required String month}) async =>
      AttendanceHistoryResponse(
        month: month,
        records: const [
          AttendanceRecord(
            id: 1,
            workDate: '2026-12-28',
            workMode: 'wfo',
            status: 'late',
            clockInAt: '2026-12-28T08:25:00+07:00',
            clockOutAt: '2026-12-28T17:15:00+07:00',
            clockInDistanceM: 45,
            lateMinutes: 25,
            workMinutes: 470,
            needsReview: false,
            notes: 'Macet di jalan',
          ),
        ],
      );
}

void main() {
  test('AppFormatters formats ISO time, date, month, and duration accurately',
      () {
    expect(AppFormatters.isoClockTime('2026-12-29T08:15:30+07:00'), '08:15');
    expect(AppFormatters.timezoneAbbr('Asia/Jakarta'), 'WIB');
    expect(AppFormatters.timezoneAbbr('Asia/Makassar'), 'WITA');
    expect(AppFormatters.monthLabel('2026-12'), 'Desember 2026');
    expect(AppFormatters.durationMinutes(470), '7 j 50 mnt');
    expect(AppFormatters.distanceMeters(1250), '1.3 km');
    expect(
      AppFormatters.parseIsoOffset('2026-12-29T08:15:30+08:00'),
      const Duration(hours: 8),
    );
  });

  testWidgets('clock-in detects mock GPS, warns user, and sends flag to API',
      (tester) async {
    final storage = _MemStorage();
    final bus = SessionInvalidationBus();
    final authRepo = _StubAuthRepo(tokenStorage: storage, bus: bus);
    final attendanceRepo = _StubAttendanceRepo(tokenStorage: storage, bus: bus);
    final locationService = _MockLocationService(
      snapshot: const ClockLocationSnapshot(
        latitude: -6.9200,
        longitude: 107.6200,
        accuracyMeters: 12,
        isMocked: true,
      ),
      distance: 420,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          sessionInvalidationBusProvider.overrideWithValue(bus),
          authRepositoryProvider.overrideWithValue(authRepo),
          attendanceRepositoryProvider.overrideWithValue(attendanceRepo),
          locationServiceProvider.overrideWithValue(locationService),
          selfieCaptureServiceProvider.overrideWithValue(_MockSelfieService()),
          deviceNameProvider.overrideWithValue(() async => 'Test Device'),
        ],
        child: const KaryaHrApp(),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Geser untuk Clock-In'), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('attendance-slide-switch')),
      const Offset(680, 0),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(
      find.textContaining('mock/fake GPS'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Di luar radius'),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(
      find.text('Kirim Clock-In'),
      250,
      scrollable: find
          .descendant(
            of: find.byType(AttendanceClockScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Kirim Clock-In'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(attendanceRepo.lastIsMockLocation, isTrue);
    expect(attendanceRepo.lastWorkMode, 'wfo');
    expect(find.text('Geser untuk Clock-Out'), findsOneWidget);
    expect(find.text('Perlu Tinjauan'), findsOneWidget);
  });

  testWidgets('history tab renders records and opens detail sheet',
      (tester) async {
    final storage = _MemStorage();
    final bus = SessionInvalidationBus();
    final authRepo = _StubAuthRepo(tokenStorage: storage, bus: bus);
    final attendanceRepo = _StubAttendanceRepo(tokenStorage: storage, bus: bus);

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

    await tester.tap(find.text('Riwayat'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Terlambat'), findsWidgets);
    expect(find.text('08:25 WIB'), findsOneWidget);

    await tester.tap(find.text('08:25 WIB'));
    await tester.pumpAndSettle();

    expect(find.text('Macet di jalan'), findsOneWidget);
    expect(find.text('45 m'), findsOneWidget);
  });
}
