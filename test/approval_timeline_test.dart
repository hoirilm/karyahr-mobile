import 'package:flutter_test/flutter_test.dart';
import 'package:karyahr_mobile/core/theme/app_theme.dart';
import 'package:karyahr_mobile/core/widgets/approval_timeline.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: child)),
  );
}

void main() {
  testWidgets('pending_manager shows expected manager name', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const ApprovalTimeline(
          status: 'pending_manager',
          expectedManagerName: 'Rini Kusuma',
        ),
      ),
    );

    expect(
      find.text('Menunggu persetujuan Atasan (Rini Kusuma)'),
      findsOneWidget,
    );
  });

  testWidgets('pending_hr shows manager who approved and waiting HR', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const ApprovalTimeline(
          status: 'pending_hr',
          managerApproverName: 'Rini Kusuma',
        ),
      ),
    );

    expect(
      find.text('Disetujui Atasan: Rini Kusuma · Menunggu Tim HR'),
      findsOneWidget,
    );
  });

  testWidgets('approved shows full approval trail', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const ApprovalTimeline(
          status: 'approved',
          finalStageLabel: 'HR',
          managerApproverName: 'Rini Kusuma',
          finalApproverName: 'Sari HR',
        ),
      ),
    );

    expect(
      find.text('Disetujui oleh: Rini Kusuma (Atasan) → Sari HR (HR)'),
      findsOneWidget,
    );
  });

  testWidgets('reimbursement approved shows Siap Cair and waiting payout', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const ApprovalTimeline(
          status: 'approved',
          finalStageLabel: 'Finance',
          isReimbursement: true,
          managerApproverName: 'Rini Kusuma',
          finalApproverName: 'Dina Finance',
        ),
      ),
    );

    expect(find.text('Siap Cair'), findsOneWidget);
    expect(
      find.text(
        'Disetujui oleh: Rini Kusuma (Atasan) → Dina Finance (Finance) · Menunggu pencairan',
      ),
      findsOneWidget,
    );
  });

  testWidgets('rejected shows actor who rejected', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const ApprovalTimeline(
          status: 'rejected',
          finalStageLabel: 'Finance',
          isReimbursement: true,
          managerApproverName: 'Rini Kusuma',
          finalApproverName: 'Dina Finance',
        ),
      ),
    );

    expect(find.text('Ditolak Finance'), findsOneWidget);
    expect(find.text('Ditolak oleh: Dina Finance (Finance)'), findsOneWidget);
  });

  testWidgets('cancelled collapses to 2 nodes with no summary line', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const ApprovalTimeline(
          status: 'cancelled',
          expectedManagerName: 'Rini Kusuma',
        ),
      ),
    );

    expect(find.text('Diajukan'), findsOneWidget);
    expect(find.text('Dibatalkan'), findsOneWidget);
    expect(find.text('Atasan'), findsNothing);
    expect(find.textContaining('Menunggu'), findsNothing);
  });
}
