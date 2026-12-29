import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karyahr_mobile/app.dart';
import 'package:karyahr_mobile/core/network/api_client.dart';
import 'package:karyahr_mobile/core/storage/secure_token_storage.dart';
import 'package:karyahr_mobile/features/approvals/data/approval_repository.dart';
import 'package:karyahr_mobile/features/approvals/data/models/approval_models.dart';
import 'package:karyahr_mobile/features/attendance/data/attendance_repository.dart';
import 'package:karyahr_mobile/features/attendance/data/models/attendance_models.dart';
import 'package:karyahr_mobile/features/auth/data/auth_repository.dart';
import 'package:karyahr_mobile/features/auth/data/models/auth_models.dart';
import 'package:karyahr_mobile/features/auth/presentation/providers/auth_controller.dart';
import 'package:karyahr_mobile/features/loans/data/models/loan_models.dart';
import 'package:karyahr_mobile/features/payslips/data/models/payslip_models.dart';
import 'package:karyahr_mobile/features/payslips/data/payslip_repository.dart';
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

class _ManagerAuthRepo extends AuthRepository {
  _ManagerAuthRepo({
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
        id: 2,
        name: 'Rina Wijaya',
        email: 'admin.bdg@nusantaradigital.test',
        roles: [UserRole(slug: 'branch_admin', name: 'Branch Admin')],
        permissions: UserPermissions(approveTeam: true),
        employee: EmployeeInfo(
          publicId: 'emp_02',
          nip: 'ND-002',
          fullName: 'Rina Wijaya',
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

class _StubApprovalRepo extends ApprovalRepository {
  _StubApprovalRepo({
    required TokenStorage tokenStorage,
    required SessionInvalidationBus bus,
  }) : super(
          apiClient: ApiClient(
            tokenStorage: tokenStorage,
            invalidationBus: bus,
          ),
        );

  String? lastDecision;
  int? decidedLeaveId;

  @override
  Future<ApprovalsQueue> fetchQueue() async => ApprovalsQueue(
        leaves: decidedLeaveId == 12
            ? const []
            : const [
                LeaveApprovalItem(
                  id: 12,
                  employeeName: 'Dimas Pratama',
                  branchCode: 'BDG',
                  leaveType: 'Cuti Tahunan',
                  startDate: '2026-12-30',
                  endDate: '2026-12-31',
                  daysCount: 2,
                  reason: 'Mudik akhir tahun',
                  status: 'pending_manager',
                ),
              ],
        overtimes: const [],
        reimbursements: const [],
      );

  @override
  Future<String> decideLeave({
    required int id,
    required String decision,
    String? decisionNote,
  }) async {
    decidedLeaveId = id;
    lastDecision = decision;
    return 'Keputusan cuti/izin berhasil disimpan.';
  }
}

class _StubPayslipRepo extends PayslipRepository {
  _StubPayslipRepo({
    required TokenStorage tokenStorage,
    required SessionInvalidationBus bus,
  }) : super(
          apiClient: ApiClient(
            tokenStorage: tokenStorage,
            invalidationBus: bus,
          ),
        );

  @override
  Future<List<PayslipSummary>> fetchPayslips() async => const [
        PayslipSummary(
          publicId: 'pay_01',
          periodKey: '2026-12',
          runType: 'regular',
          label: 'Gaji Desember 2026',
          payDate: '2026-12-25',
          status: 'paid',
          totalEarnings: 10000000,
          totalDeductions: 1000000,
          takeHomePay: 9000000,
        ),
      ];

  @override
  Future<PayslipDetail> fetchPayslipDetail(String publicId) async =>
      const PayslipDetail(
        publicId: 'pay_01',
        periodKey: '2026-12',
        runType: 'regular',
        label: 'Gaji Desember 2026',
        payDate: '2026-12-25',
        status: 'paid',
        isTaxReconcile: false,
        ptkpSnapshot: 'TK/0',
        terCategory: 'A',
        terRate: 0.02,
        presentDays: 20,
        lateDays: 1,
        lateMinutes: 10,
        absentDays: 0,
        totalEarnings: 10000000,
        grossTaxable: 10000000,
        totalDeductions: 1000000,
        takeHomePay: 9000000,
        lines: [
          PayslipLine(
            lineType: 'earning',
            componentCode: 'basic',
            label: 'Gaji Pokok',
            amount: 10000000,
          ),
          PayslipLine(
            lineType: 'deduction',
            componentCode: 'pph21',
            label: 'PPh 21',
            amount: 1000000,
          ),
          PayslipLine(
            lineType: 'benefit',
            componentCode: 'bpjs_jkk',
            label: 'BPJS JKK',
            amount: 24000,
          ),
        ],
      );
}

void main() {
  test('Phase 4 models parse approvals, payslips, and loans accurately', () {
    final detail = PayslipDetail.fromJson({
      'public_id': 'pay_01',
      'period_key': '2026-12',
      'run_type': 'regular',
      'label': 'Gaji Desember 2026',
      'status': 'paid',
      'is_tax_reconcile': true,
      'ptkp_snapshot': 'K/1',
      'ter_category': 'B',
      'ter_rate': '0.025',
      'present_days': 21,
      'late_days': 0,
      'late_minutes': 0,
      'absent_days': 0,
      'total_earnings': 12000000,
      'gross_taxable': 12000000,
      'total_deductions': 1500000,
      'take_home_pay': 10500000,
      'lines': [
        {
          'line_type': 'earning',
          'component_code': 'basic',
          'label': 'Gaji Pokok',
          'amount': 12000000,
        },
        {
          'line_type': 'deduction',
          'component_code': 'pph21',
          'label': 'PPh 21',
          'amount': 1500000,
        },
        {
          'line_type': 'benefit',
          'component_code': 'bpjs_kes',
          'label': 'BPJS Kes (Perusahaan)',
          'amount': 480000,
        },
      ],
    });
    expect(detail.earnings.length, 1);
    expect(detail.deductions.length, 1);
    expect(detail.benefits.length, 1);
    expect(detail.terRate, closeTo(0.025, 0.0001));

    final loan = LoanItem.fromJson({
      'id': 3,
      'loan_type': 'kasbon',
      'principal_amount': 1000000,
      'tenor_months': 2,
      'installment_amount': 500000,
      'remaining_amount': 500000,
      'start_period': '2026-12',
      'reason': 'Kebutuhan mendadak',
      'status': 'active',
      'installments': [
        {
          'sequence_no': 1,
          'period_key': '2026-12',
          'amount': 500000,
          'status': 'deducted',
        },
        {
          'sequence_no': 2,
          'period_key': '2027-01',
          'amount': 500000,
          'status': 'scheduled',
        },
      ],
    });
    expect(loan.canCancel, isFalse);
    expect(loan.paidProgress, closeTo(0.5, 0.001));
    expect(loan.installments.length, 2);
  });

  testWidgets('Payslip masks amounts by default and toggles visibility',
      (tester) async {
    final storage = _MemStorage();
    final bus = SessionInvalidationBus();
    final authRepo = _ManagerAuthRepo(tokenStorage: storage, bus: bus);
    final attendanceRepo =
        _StubAttendanceRepo(tokenStorage: storage, bus: bus);
    final payslipRepo = _StubPayslipRepo(tokenStorage: storage, bus: bus);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          sessionInvalidationBusProvider.overrideWithValue(bus),
          authRepositoryProvider.overrideWithValue(authRepo),
          attendanceRepositoryProvider.overrideWithValue(attendanceRepo),
          payslipRepositoryProvider.overrideWithValue(payslipRepo),
          deviceNameProvider.overrideWithValue(() async => 'Test Device'),
        ],
        child: const KaryaHrApp(),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Pengajuan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    await tester.scrollUntilVisible(
      find.text('Slip Gaji'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Slip Gaji'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Gaji Desember 2026'), findsOneWidget);
    expect(find.text('Rp •••••••'), findsOneWidget);

    await tester.tap(find.byTooltip('Tampilkan nominal'));
    await tester.pump();
    expect(find.textContaining('9.000.000'), findsOneWidget);

    await tester.tap(find.text('Gaji Desember 2026'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Detail Slip Gaji'), findsOneWidget);
    expect(find.text('Gaji Pokok'), findsOneWidget);
    expect(find.text('Ditanggung Perusahaan (Benefit)'), findsOneWidget);
  });

  testWidgets('ApprovalsScreen approves pending leave request', (tester) async {
    final storage = _MemStorage();
    final bus = SessionInvalidationBus();
    final authRepo = _ManagerAuthRepo(tokenStorage: storage, bus: bus);
    final attendanceRepo =
        _StubAttendanceRepo(tokenStorage: storage, bus: bus);
    final approvalRepo = _StubApprovalRepo(tokenStorage: storage, bus: bus);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          sessionInvalidationBusProvider.overrideWithValue(bus),
          authRepositoryProvider.overrideWithValue(authRepo),
          attendanceRepositoryProvider.overrideWithValue(attendanceRepo),
          approvalRepositoryProvider.overrideWithValue(approvalRepo),
          deviceNameProvider.overrideWithValue(() async => 'Test Device'),
        ],
        child: const KaryaHrApp(),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Pengajuan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text('Persetujuan Tim (MSS)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Dimas Pratama (BDG)'), findsOneWidget);
    expect(find.text('Cuti (1)'), findsOneWidget);

    await tester.tap(find.text('Setujui'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya, Setujui'));
    await tester.pumpAndSettle();

    expect(approvalRepo.decidedLeaveId, 12);
    expect(approvalRepo.lastDecision, 'approve');
    expect(find.text('Cuti (0)'), findsOneWidget);
  });
}
