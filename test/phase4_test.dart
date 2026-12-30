import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karyahr_mobile/app.dart';
import 'package:karyahr_mobile/core/network/api_client.dart';
import 'package:karyahr_mobile/core/security/biometric_gate.dart';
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

class _FinanceAuthRepo extends AuthRepository {
  _FinanceAuthRepo({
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
        id: 3,
        name: 'Sari Finance',
        email: 'finance@nusantaradigital.test',
        roles: [
          UserRole(slug: 'finance', name: 'Finance'),
          UserRole(slug: 'employee', name: 'Employee'),
        ],
        permissions: UserPermissions(
          approveTeam: true,
          manageReimbursements: true,
        ),
      );
}

class _FinanceApprovalRepo extends ApprovalRepository {
  _FinanceApprovalRepo({
    required TokenStorage tokenStorage,
    required SessionInvalidationBus bus,
  }) : super(
          apiClient: ApiClient(
            tokenStorage: tokenStorage,
            invalidationBus: bus,
          ),
        );

  @override
  Future<ApprovalsQueue> fetchQueue() async => const ApprovalsQueue(
        leaves: [],
        overtimes: [],
        reimbursements: [
          ReimbursementApprovalItem(
            publicId: 'clm_99',
            employeeName: 'Dimas Pratama',
            branchCode: 'BDG',
            category: 'Transportasi',
            merchant: 'Bluebird',
            transactionDate: '2026-12-28',
            amount: 120000,
            description: 'Kunjungan klien',
            status: 'pending_finance',
            requiresReceipt: true,
            receiptId: 'att_receipt_01',
            receiptMime: 'image/jpeg',
            receiptName: 'struk.jpg',
            managerApproverName: 'Rina Wijaya',
            plafon: ReimbursementPlafonSnapshot(
              monthlyUsed: 620000,
              monthlyLimit: 500000,
              annualUsed: 1200000,
              annualLimit: 3000000,
              exceedsMonthlyLimit: true,
              exceedsAnnualLimit: false,
            ),
          ),
        ],
      );
}

class _AlwaysAllowBiometricGate extends BiometricGateService {
  @override
  Future<BiometricAuthStatus> authenticate({required String reason}) async =>
      BiometricAuthStatus.authenticated;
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
          biometricGateProvider.overrideWithValue(_AlwaysAllowBiometricGate()),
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

    await tester.drag(find.byType(Scrollable).first, const Offset(0, -320));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Slip Gaji'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Gaji Desember 2026'), findsOneWidget);
    expect(find.text('Rp •••••••'), findsOneWidget);

    await tester.tap(find.byTooltip('Tampilkan nominal'));
    await tester.pumpAndSettle();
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

    await tester.tap(find.text('Layanan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text('Persetujuan Tim').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Dimas Pratama (BDG)'), findsOneWidget);
    expect(find.text('Cuti (1)'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Setujui'), findsNothing);
    expect(find.widgetWithText(OutlinedButton, 'Tolak'), findsNothing);

    await tester.drag(find.byType(Dismissible).first, const Offset(400, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ya, Setujui'));
    await tester.pumpAndSettle();

    expect(approvalRepo.decidedLeaveId, 12);
    expect(approvalRepo.lastDecision, 'approve');
    expect(find.text('Cuti (0)'), findsOneWidget);
  });

  testWidgets('Finance role sees single Reimburse approval view and multi-role badges',
      (tester) async {
    final storage = _MemStorage();
    final bus = SessionInvalidationBus();
    final authRepo = _FinanceAuthRepo(tokenStorage: storage, bus: bus);
    final approvalRepo = _FinanceApprovalRepo(tokenStorage: storage, bus: bus);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          sessionInvalidationBusProvider.overrideWithValue(bus),
          authRepositoryProvider.overrideWithValue(authRepo),
          approvalRepositoryProvider.overrideWithValue(approvalRepo),
          deviceNameProvider.overrideWithValue(() async => 'Test Device'),
        ],
        child: const KaryaHrApp(),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Badge count 1 tampil di navigasi Layanan & banner Persetujuan Tim.
    expect(find.text('1'), findsWidgets);

    await tester.tap(find.text('Profil'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Finance'), findsOneWidget);
    expect(find.text('Employee'), findsOneWidget);

    await tester.tap(find.text('Layanan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Persetujuan Tim').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Persetujuan Reimbursement'), findsOneWidget);
    expect(find.textContaining('Bluebird'), findsOneWidget);
    expect(find.text('Melebihi plafon'), findsOneWidget);
    expect(find.text('Lihat Struk'), findsOneWidget);
    expect(find.text('Cuti (0)'), findsNothing);
    expect(find.text('Lembur (0)'), findsNothing);
  });

  test('OvertimeApprovalItem parses schedule and actual attendance verification',
      () {
    final ot = OvertimeApprovalItem.fromJson({
      'id': 88,
      'employee_name': 'Dimas Pratama',
      'employee_nip': 'ND-004',
      'branch_code': 'BDG',
      'timezone': 'Asia/Jakarta',
      'work_date': '2026-12-28',
      'start_time': '17:00',
      'end_time': '19:30',
      'duration_minutes': 150,
      'reason': 'Rilis akhir tahun',
      'manager_approver_name': 'Rina Wijaya',
      'status': 'pending_hr',
      'schedule': {
        'name': 'Reguler',
        'start_time': '08:00',
        'end_time': '17:00',
      },
      'attendance_record': {
        'status': 'present',
        'work_mode': 'wfo',
        'clock_in_at': '2026-12-28T08:01:00+07:00',
        'clock_out_at': '2026-12-28T19:40:00+07:00',
        'work_minutes': 639,
        'needs_review': false,
      },
    });
    expect(ot.employeeNip, 'ND-004');
    expect(ot.schedule?.name, 'Reguler');
    expect(ot.attendanceRecord?.hasClockIn, isTrue);
    expect(ot.attendanceRecord?.hasClockOut, isTrue);
    expect(ot.attendanceRecord?.workMinutes, 639);
  });
}
