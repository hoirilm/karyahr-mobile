import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karyahr_mobile/core/theme/app_theme.dart';
import 'package:karyahr_mobile/features/attendance/presentation/widgets/selfie_guide_sheet.dart';
import 'package:karyahr_mobile/features/auth/data/models/auth_models.dart';
import 'package:karyahr_mobile/features/notifications/data/models/notification_models.dart';
import 'package:karyahr_mobile/features/notifications/presentation/providers/notification_controller.dart';
import 'package:karyahr_mobile/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:karyahr_mobile/features/payslips/data/models/payslip_models.dart';
import 'package:karyahr_mobile/features/payslips/utils/payslip_pdf_generator.dart';
import 'package:material_ui/material_ui.dart';

class _FakeEmptyServerNotificationsController
    extends ServerNotificationsController {
  @override
  Future<NotificationsPage> build() async => const NotificationsPage(
        unreadCount: 0,
        items: [],
        meta: NotificationsMeta(currentPage: 1, lastPage: 1, total: 0),
      );
}

void main() {
  test('buildPayslipPdfBytes produces valid in-memory PDF document', () async {
    const detail = PayslipDetail(
      publicId: 'pay_pdf_01',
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
      lateDays: 0,
      lateMinutes: 0,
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
      ],
    );

    const user = AuthUser(
      id: 4,
      name: 'Dimas Pratama',
      email: 'dimas@nusantaradigital.test',
      roles: [UserRole(slug: 'employee', name: 'Employee')],
      permissions: UserPermissions(),
      employee: EmployeeInfo(
        publicId: 'emp_04',
        nip: 'ND-004',
        fullName: 'Dimas Pratama',
        jobPosition: 'Mobile Engineer',
        department: 'Engineering',
        workMode: 'hybrid',
      ),
    );

    final bytes = await buildPayslipPdfBytes(detail: detail, user: user);
    expect(bytes, isNotEmpty);
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  testWidgets('SelfieGuideSheet displays tips and returns true on confirm',
      (tester) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await showSelfieGuideSheet(context);
              },
              child: const Text('Buka Panduan'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka Panduan'));
    await tester.pumpAndSettle();

    expect(find.text('Panduan Foto Selfie'), findsOneWidget);
    expect(find.text('Buka Kamera Depan'), findsOneWidget);

    await tester.tap(find.text('Buka Kamera Depan'));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('NotificationsScreen renders derived notifications',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          serverNotificationsProvider
              .overrideWith(_FakeEmptyServerNotificationsController.new),
          appNotificationsProvider.overrideWithValue(const [
            AppNotificationItem(
              id: 'att-clock-in',
              title: 'Pengingat Clock-In',
              message: 'Anda belum melakukan absensi masuk hari ini.',
              category: 'Absensi',
              route: '/attendance/clock?mode=in',
              icon: Icons.login_rounded,
              tone: AppNotificationTone.warning,
              isActionable: true,
            ),
          ]),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const NotificationsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Notifikasi'), findsOneWidget);
    expect(find.text('Pengingat Clock-In'), findsOneWidget);
    expect(find.text('PERLU PERHATIAN HARI INI'), findsOneWidget);
  });
}
