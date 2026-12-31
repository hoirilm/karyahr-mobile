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
import 'package:karyahr_mobile/features/leaves/data/leave_repository.dart';
import 'package:karyahr_mobile/features/leaves/data/models/leave_models.dart';
import 'package:karyahr_mobile/features/overtimes/data/models/overtime_models.dart';
import 'package:karyahr_mobile/features/reimbursements/data/models/reimbursement_models.dart';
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
          branch: BranchInfo(
            id: 2,
            code: 'BDG',
            name: 'Bandung',
            timezone: 'Asia/Jakarta',
            geofenceRadiusM: 150,
          ),
        ),
      );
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

class _StubLeaveRepo extends LeaveRepository {
  _StubLeaveRepo({
    required TokenStorage tokenStorage,
    required SessionInvalidationBus bus,
  }) : super(
          apiClient: ApiClient(
            tokenStorage: tokenStorage,
            invalidationBus: bus,
          ),
        );

  int? cancelledId;

  @override
  Future<LeavesOverview> fetchOverview() async => LeavesOverview(
        balance: const LeaveBalance(
          leaveType: 'Cuti Tahunan',
          year: 2026,
          quotaDays: 12,
          carryOver: 2,
          usedDays: 4,
          remainingDays: 10,
        ),
        leaveTypes: const [
          LeaveTypeItem(
            id: 1,
            code: 'annual',
            name: 'Cuti Tahunan',
            defaultQuotaDays: 12,
            deductsAnnual: true,
            isPaid: true,
            requiresAttachment: false,
          ),
        ],
        delegates: const [],
        requests: [
          LeaveRequestItem(
            id: 77,
            leaveTypeName: 'Cuti Tahunan',
            startDate: '2026-12-30',
            endDate: '2026-12-31',
            daysCount: 2,
            reason: 'Liburan akhir tahun',
            status: cancelledId == 77 ? 'cancelled' : 'pending_manager',
          ),
        ],
      );

  @override
  Future<String> cancelLeave(int id) async {
    cancelledId = id;
    return 'Pengajuan cuti/izin dibatalkan.';
  }
}

void main() {
  test('ESS models parse balances, overtimes, and reimbursement limits', () {
    final leaves = LeavesOverview.fromJson({
      'balance': {
        'leave_type': 'Cuti Tahunan',
        'year': 2026,
        'quota_days': 12,
        'carry_over': 2,
        'used_days': 3.5,
        'remaining_days': 10.5,
      },
      'leave_types': [
        {
          'id': 1,
          'code': 'annual',
          'name': 'Cuti Tahunan',
          'default_quota_days': 12,
          'deducts_annual': true,
          'is_paid': true,
          'requires_attachment': false,
        },
      ],
      'delegates': [],
      'requests': [
        {
          'id': 10,
          'leave_type_name': 'Cuti Tahunan',
          'start_date': '2026-12-30',
          'end_date': '2026-12-31',
          'days_count': 2,
          'reason': 'Acara keluarga',
          'status': 'pending_manager',
        },
      ],
    });
    expect(leaves.balance?.remainingDays, 10.5);
    expect(leaves.requests.first.canCancel, isTrue);

    final ot = OvertimeRequestItem.fromJson({
      'id': 5,
      'work_date': '2026-12-28',
      'start_time': '17:00',
      'end_time': '19:30',
      'duration_minutes': 150,
      'reason': 'Rilis v2',
      'status': 'approved',
    });
    expect(ot.canCancel, isFalse);
    expect(ot.durationMinutes, 150);

    final reim = ReimbursementsOverview.fromJson({
      'categories': [
        {
          'id': 3,
          'code': 'medical',
          'name': 'Kesehatan',
          'requires_receipt': true,
          'is_taxable': false,
          'monthly_used': 200000,
          'monthly_limit': 500000,
          'annual_used': 600000,
          'annual_limit': 3000000,
        },
      ],
      'claims': [
        {
          'public_id': 'clm_01',
          'category_name': 'Kesehatan',
          'transaction_date': '2026-12-20',
          'merchant': 'Kimia Farma',
          'amount': 200000,
          'description': 'Vitamin & obat',
          'payout_method': 'separate',
          'status': 'pending_finance',
        },
      ],
    });
    expect(reim.categories.first.monthlyRemaining, 300000);
    expect(reim.categories.first.monthlyProgress, closeTo(0.4, 0.001));
    expect(reim.claims.first.canCancel, isTrue);
    expect(reim.claims.first.payoutMethodLabel, 'Transfer Terpisah');
  });

  testWidgets('Layanan tab opens LeavesScreen and cancels pending request',
      (tester) async {
    final storage = _MemStorage();
    final bus = SessionInvalidationBus();
    final authRepo = _StubAuthRepo(tokenStorage: storage, bus: bus);
    final attendanceRepo =
        _StubAttendanceRepo(tokenStorage: storage, bus: bus);
    final leaveRepo = _StubLeaveRepo(tokenStorage: storage, bus: bus);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          sessionInvalidationBusProvider.overrideWithValue(bus),
          authRepositoryProvider.overrideWithValue(authRepo),
          attendanceRepositoryProvider.overrideWithValue(attendanceRepo),
          leaveRepositoryProvider.overrideWithValue(leaveRepo),
          deviceNameProvider.overrideWithValue(() async => 'Test Device'),
        ],
        child: const KaryaHrApp(),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Layanan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text('Cuti & Izin'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Cuti Tahunan 2026'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(find.text('Menunggu Atasan'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Batalkan'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batalkan'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Batalkan'));
    await tester.pumpAndSettle();

    expect(leaveRepo.cancelledId, 77);
    expect(find.text('Dibatalkan'), findsNWidgets(2));
  });
}
