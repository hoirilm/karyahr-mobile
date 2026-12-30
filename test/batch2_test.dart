import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karyahr_mobile/core/security/biometric_gate.dart';
import 'package:karyahr_mobile/core/theme/app_theme.dart';
import 'package:karyahr_mobile/core/utils/formatters.dart';
import 'package:karyahr_mobile/features/attendance/data/models/attendance_models.dart';
import 'package:karyahr_mobile/features/attendance/presentation/providers/attendance_controller.dart';
import 'package:karyahr_mobile/features/attendance/presentation/screens/attendance_history_tab.dart';
import 'package:karyahr_mobile/features/auth/data/models/auth_models.dart';
import 'package:karyahr_mobile/features/loans/data/models/loan_models.dart';
import 'package:karyahr_mobile/features/loans/presentation/providers/loan_controller.dart';
import 'package:karyahr_mobile/features/loans/presentation/screens/loans_screen.dart';
import 'package:karyahr_mobile/features/payslips/data/models/payslip_models.dart';
import 'package:karyahr_mobile/features/payslips/presentation/providers/payslip_controller.dart';
import 'package:karyahr_mobile/features/payslips/presentation/screens/payslips_screen.dart';
import 'package:karyahr_mobile/features/profile/presentation/widgets/digital_id_card_sheet.dart';
import 'package:material_ui/material_ui.dart';

class _CancelledBiometricGate extends BiometricGateService {
  @override
  Future<BiometricAuthStatus> authenticate({required String reason}) async =>
      BiometricAuthStatus.cancelled;
}

void main() {
  testWidgets('Digital ID Card renders employee name, NIP, and QR view',
      (tester) async {
    const user = AuthUser(
      id: 9,
      name: 'Dimas Pratama',
      email: 'dimas@nusantaradigital.test',
      roles: [UserRole(slug: 'employee', name: 'Employee')],
      permissions: UserPermissions(),
      employee: EmployeeInfo(
        publicId: 'emp_09',
        nip: 'ND-009',
        fullName: 'Dimas Pratama',
        jobPosition: 'Software Engineer',
        department: 'Engineering',
        workMode: 'hybrid',
        branch: BranchInfo(
          id: 2,
          code: 'BDG',
          name: 'Bandung',
          timezone: 'Asia/Jakarta',
          geofenceRadiusM: 150,
        ),
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showDigitalIdCardSheet(context, user: user),
              child: const Text('Buka ID'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka ID'));
    await tester.pumpAndSettle();

    expect(find.text('Kartu ID Digital'), findsOneWidget);
    expect(find.text('Dimas Pratama'), findsOneWidget);
    expect(find.text('NIP: ND-009'), findsOneWidget);
    expect(find.text('BDG'), findsOneWidget);
  });

  testWidgets('Payslip stays masked when biometric verification is cancelled',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          biometricGateProvider.overrideWithValue(_CancelledBiometricGate()),
          payslipsListProvider.overrideWith(
            (ref) async => const [
              PayslipSummary(
                publicId: 'pay_01',
                periodKey: '2026-12',
                runType: 'regular',
                label: 'Gaji Desember 2026',
                status: 'paid',
                totalEarnings: 10000000,
                totalDeductions: 1000000,
                takeHomePay: 9000000,
              ),
            ],
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const PayslipsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Rp •••••••'), findsOneWidget);

    await tester.tap(find.byTooltip('Tampilkan nominal'));
    await tester.pumpAndSettle();

    expect(find.text('Rp •••••••'), findsOneWidget);
    expect(find.text('Verifikasi dibatalkan.'), findsOneWidget);
  });

  testWidgets('AttendanceHistoryTab toggles between list and calendar grid',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          attendanceHistoryProvider.overrideWith(
            (ref, month) async => AttendanceHistoryResponse(
              month: month,
              records: [
                AttendanceRecord(
                  id: 1,
                  workDate: '$month-15',
                  workMode: 'wfo',
                  status: 'present',
                  workMinutes: 480,
                  lateMinutes: 0,
                  earlyLeaveMinutes: 0,
                  needsReview: false,
                ),
              ],
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: AttendanceHistoryTab()),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Kalender'), findsOneWidget);

    await tester.tap(find.text('Kalender'));
    await tester.pumpAndSettle();

    expect(find.text('Sen'), findsOneWidget);
    expect(find.text('Min'), findsOneWidget);
    expect(
      find.text('Ketuk tanggal berwarna untuk melihat detail absensi.'),
      findsOneWidget,
    );
  });

  test('RupiahInputFormatter formats and parses Indonesian Rupiah digits', () {
    final formatter = RupiahInputFormatter();
    final formatted = formatter.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(text: '1500000'),
    );
    expect(formatted.text, '1.500.000');
    expect(AppFormatters.parseRupiahDigits(formatted.text), 1500000);

    final cleared = formatter.formatEditUpdate(
      formatted,
      const TextEditingValue(text: ''),
    );
    expect(cleared.text, '');
    expect(AppFormatters.parseRupiahDigits(cleared.text), 0);
  });

  testWidgets('LoansScreen renders step timeline and approver info',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          loansListProvider.overrideWith(
            (ref) async => const [
              LoanItem(
                id: 10,
                loanType: 'kasbon',
                principalAmount: 1000000,
                tenorMonths: 2,
                installmentAmount: 500000,
                remainingAmount: 500000,
                startPeriod: '2026-12',
                reason: 'Kebutuhan mendesak',
                status: 'active',
                approverName: 'Sari Finance',
                installments: [],
              ),
            ],
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const LoansScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Diajukan'), findsOneWidget);
    expect(find.text('Finance'), findsOneWidget);
    expect(find.text('Cicilan'), findsWidgets);
    expect(
      find.text('Disetujui oleh: Sari Finance (Finance) · Cicilan berjalan'),
      findsOneWidget,
    );
  });
}
