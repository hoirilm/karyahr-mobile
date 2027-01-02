import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:karyahr_mobile/core/network/api_client.dart';
import 'package:karyahr_mobile/core/router/app_router.dart';
import 'package:karyahr_mobile/core/storage/secure_token_storage.dart';
import 'package:karyahr_mobile/core/theme/app_theme.dart';
import 'package:karyahr_mobile/core/widgets/secure_attachment_preview.dart';
import 'package:karyahr_mobile/features/company/data/models/company_models.dart';
import 'package:karyahr_mobile/features/company/presentation/providers/company_controller.dart';
import 'package:karyahr_mobile/features/company/presentation/screens/company_hub_screen.dart';
import 'package:karyahr_mobile/features/company/presentation/screens/directory_screen.dart';
import 'package:karyahr_mobile/features/help/presentation/widgets/help_faq_sheet.dart';
import 'package:karyahr_mobile/features/notifications/data/models/notification_models.dart';
import 'package:material_ui/material_ui.dart';

class _MemoryTokenStorage implements TokenStorage {
  @override
  Future<void> deleteToken() async {}
  @override
  Future<String?> readToken() async => null;
  @override
  Future<void> writeToken(String token) async {}
}

class _FakePdfApiClient extends ApiClient {
  _FakePdfApiClient()
      : super(
          tokenStorage: _MemoryTokenStorage(),
          invalidationBus: SessionInvalidationBus(),
        );

  @override
  Future<Uint8List> getBytes(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    return Uint8List.fromList('%PDF-1.4\n%test'.codeUnits);
  }
}

void main() {
  test('Company models parse API v1 payloads cleanly', () {
    final overview = CompanyOverview.fromJson({
      'unread_announcements': 2,
      'active_polls': 1,
      'open_tasks': 3,
      'pending_onboarding': 1,
      'assigned_assets': 1,
      'active_reprimands': 0,
      'documents_count': 4,
      'directory_count': 12,
    });
    expect(overview.totalAttention, 7);

    final announcement = AnnouncementItem.fromJson({
      'id': 'ann_1',
      'title': 'Jadwal Libur',
      'body': 'Libur bersama minggu depan.',
      'category': 'holiday',
      'is_pinned': true,
      'is_read': false,
      'creator_name': 'HR Admin',
    });
    expect(announcement.categoryLabel, 'Hari Libur');

    final onboarding = OnboardingOverview.fromJson({
      'completed_count': 2,
      'total_count': 4,
      'items': [
        {
          'id': 1,
          'title': 'Upload KTP',
          'category': 'document',
          'verification_mode': 'require_proof',
          'status': 'submitted',
          'is_completed': false,
          'is_auto': false,
          'can_submit': false,
          'can_replace_proof': true,
        },
      ],
    });
    expect(onboarding.progress, 0.5);
    expect(onboarding.items.first.modeLabel, 'Upload Bukti');
    expect(onboarding.items.first.canReplaceProof, isTrue);

    expect(
      resolveNotificationMobileRoute(
        '/perusahaan?tab=onboarding',
        canApproveTeam: false,
        hasEmployee: true,
      ),
      '${AppRoutes.company}?tab=onboarding',
    );
  });

  testWidgets('HelpFaqSheet opens, searches, and expands answer',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showHelpFaqSheet(context),
              child: const Text('Bantuan'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Bantuan'));
    await tester.pumpAndSettle();

    expect(find.text('Bantuan & FAQ'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'geofence');
    await tester.pumpAndSettle();

    expect(
      find.text('Kenapa Clock-In WFO ditolak karena di luar radius?'),
      findsOneWidget,
    );
  });

  testWidgets('CompanyHubScreen displays overview and announcements',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          companyOverviewProvider.overrideWith(
            (_) async => const CompanyOverview(
              unreadAnnouncements: 1,
              activePolls: 1,
            ),
          ),
          announcementsProvider.overrideWith(
            (_) async => const [
              AnnouncementItem(
                id: 'ann_1',
                title: 'Townhall Kuartal 1',
                body: 'Acara berlangsung Jumat pukul 15.00.',
                category: 'info',
                isPinned: true,
                isRead: false,
                creatorName: 'HR',
              ),
            ],
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const CompanyHubScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('HUB PERUSAHAAN'), findsOneWidget);
    expect(find.text('Townhall Kuartal 1'), findsOneWidget);
    expect(find.text('Baru'), findsOneWidget);
  });

  testWidgets('DirectoryScreen renders colleagues and opens safe detail',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          directoryListProvider('').overrideWith(
            (_) async => const [
              ColleagueSummary(
                publicId: 'emp_01',
                fullName: 'Raka Pratama',
                nip: 'EMP-004',
                jobPosition: 'Tech Lead',
                department: 'Engineering',
                workMode: 'hybrid',
                isSelf: false,
              ),
            ],
          ),
          colleagueDetailProvider('emp_01').overrideWith(
            (_) async => const ColleagueDetail(
              publicId: 'emp_01',
              fullName: 'Raka Pratama',
              nip: 'EMP-004',
              jobPosition: 'Tech Lead',
              department: 'Engineering',
              branchName: 'Kantor Pusat Jakarta',
              workMode: 'hybrid',
              workEmail: 'raka@nusantaradigital.test',
              todayStatus: 'wfa',
              tenureLabel: '3 thn 11 bln',
              isSelf: false,
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const DirectoryScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Raka Pratama'), findsOneWidget);
    await tester.tap(find.text('Raka Pratama'));
    await tester.pumpAndSettle();

    expect(find.text('raka@nusantaradigital.test'), findsOneWidget);
    expect(find.text('WFA'), findsOneWidget);
    expect(find.text('3 thn 11 bln'), findsOneWidget);
  });

  testWidgets('showSecureAttachmentSheet enables open & download for PDFs',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(_FakePdfApiClient()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => ElevatedButton(
                onPressed: () => showSecureAttachmentSheet(
                  context,
                  ref,
                  title: 'Peraturan Perusahaan 2027',
                  subtitle: 'Buku Pegangan',
                  attachmentId: 'aa4f86eb-0e6a-4c89-9a90-f38925521cf7',
                  mimeType: 'application/pdf',
                  fileName: 'peraturan-perusahaan-2027.pdf',
                ),
                child: const Text('Buka Dokumen'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka Dokumen'));
    await tester.pumpAndSettle();

    expect(find.text('peraturan-perusahaan-2027.pdf'), findsOneWidget);
    expect(find.text('Buka PDF'), findsOneWidget);
    expect(find.text('Unduh / Bagikan'), findsOneWidget);
  });

  testWidgets('CompanyHubScreen tasks tab renders 4-stage progress & filters',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          companyOverviewProvider.overrideWith(
            (_) async => const CompanyOverview(openTasks: 2),
          ),
          companyTasksProvider.overrideWith(
            (_) async => const [
              CompanyTaskItem(
                id: 'tsk_1',
                title: 'Audit Akses Karyawan',
                description: 'Cek ulang role cabang Bandung.',
                assigneeName: 'Dimas Pratama',
                isMine: true,
                creatorName: 'Ratna Sari',
                dueDate: '2026-12-30',
                isOverdue: true,
                priority: 'high',
                status: 'in_review',
                canUpdateStatus: true,
                canComplete: true,
              ),
              CompanyTaskItem(
                id: 'tsk_2',
                title: 'Rapikan SOP Onboarding',
                assigneeName: 'Nadia Putri',
                isMine: false,
                creatorName: 'Ratna Sari',
                priority: 'medium',
                status: 'done',
                canUpdateStatus: false,
              ),
            ],
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const CompanyHubScreen(initialTab: 'tugas'),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Progres Tugas (1/2 selesai)'), findsOneWidget);
    expect(find.text('1 terlambat'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('Menunggu Review'), findsOneWidget);
    expect(find.text('Audit Akses Karyawan'), findsOneWidget);
    expect(find.text('Tandai Selesai'), findsOneWidget);

    // Filter "Tugas Saya (1)" hides other colleague's task and updates counter
    await tester.tap(find.text('Tugas Saya (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Menampilkan 1 dari 2 tugas'), findsOneWidget);
    expect(find.text('Rapikan SOP Onboarding'), findsNothing);

    // Reset restores full list
    await tester.tap(find.text('Reset filter'));
    await tester.pumpAndSettle();
    expect(find.text('Rapikan SOP Onboarding'), findsOneWidget);

    // Priority filter "Sedang" shows only medium priority task
    await tester.tap(find.widgetWithText(ChoiceChip, 'Sedang'));
    await tester.pumpAndSettle();
    expect(find.text('Menampilkan 1 dari 2 tugas'), findsOneWidget);
    expect(find.text('Audit Akses Karyawan'), findsNothing);
    expect(find.text('Rapikan SOP Onboarding'), findsOneWidget);
  });

  testWidgets(
      'Onboarding tab uses check icon for manual note and shows 2FA web notice',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          companyOverviewProvider.overrideWith(
            (_) async => const CompanyOverview(pendingOnboarding: 2),
          ),
          onboardingOverviewProvider.overrideWith(
            (_) async => const OnboardingOverview(
              completedCount: 0,
              totalCount: 2,
              items: [
                OnboardingItem(
                  id: 1,
                  title: 'Sesi Pengenalan Tim & Atasan Langsung',
                  category: 'culture',
                  verificationMode: 'manual_note',
                  status: 'pending',
                  isCompleted: false,
                  isAuto: false,
                  canSubmit: true,
                  canReplaceProof: false,
                ),
                OnboardingItem(
                  id: 2,
                  title: 'Aktifkan Keamanan 2FA',
                  category: 'it',
                  verificationMode: 'auto_2fa',
                  status: 'pending',
                  isCompleted: false,
                  isAuto: true,
                  summary: '2FA belum aktif pada akun',
                  canSubmit: false,
                  canReplaceProof: false,
                ),
              ],
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const CompanyHubScreen(initialTab: 'onboarding'),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);
    expect(find.byIcon(Icons.upload_rounded), findsNothing);
    expect(
      find.text(
        'Pengaturan 2FA hanya dapat diaktifkan melalui portal web KaryaHR (Pengaturan → Keamanan).',
      ),
      findsOneWidget,
    );

    // Open and close bottom sheet safely without disposed-controller crash
    await tester.tap(find.text('Tandai Selesai'));
    await tester.pumpAndSettle();
    expect(find.text('Kirim'), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Assets tab opens detail sheet with handovers and report issue sheet',
      (tester) async {
    final parsed = EmployeeAssetItem.fromJson({
      'id': 9,
      'asset_name': 'ThinkPad X1 Carbon',
      'asset_code': 'AST-900',
      'category': 'Laptop',
      'condition': 'good',
      'status': 'borrowed',
      'branch_name': 'Kantor Pusat Jakarta',
      'handovers': [
        {
          'id': 1,
          'event_type': 'assigned',
          'condition': 'good',
          'to_name': 'Dimas Pratama',
          'actor_name': 'HR Admin',
          'notes': 'Termasuk adaptor 65W.',
          'created_at': '2026-12-20T09:00:00+07:00',
        },
      ],
    });
    expect(parsed.name, 'ThinkPad X1 Carbon');
    expect(parsed.handovers.single.eventLabel, 'Diserahkan');
    expect(parsed.handovers.single.conditionLabel, 'Baik');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          companyOverviewProvider.overrideWith(
            (_) async => const CompanyOverview(assignedAssets: 1),
          ),
          companyAssetsProvider.overrideWith((_) async => [parsed]),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const CompanyHubScreen(initialTab: 'aset'),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('ThinkPad X1 Carbon'), findsOneWidget);
    expect(find.text('Detail & 1\u00A0riwayat'), findsOneWidget);

    await tester.tap(find.text('ThinkPad X1 Carbon'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Salin kode aset'), findsOneWidget);
    expect(find.text('Kantor Pusat Jakarta'), findsOneWidget);
    expect(find.text('RIWAYAT SERAH TERIMA'), findsOneWidget);
    expect(find.text('Termasuk adaptor 65W.'), findsOneWidget);
    expect(find.text('Laporkan Kendala'), findsOneWidget);

    await tester.tap(find.text('Laporkan Kendala'));
    await tester.pumpAndSettle();

    expect(find.text('Laporkan Kendala Aset'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Butuh Servis'));
    await tester.pumpAndSettle();

    // Validation check when description is too short
    await tester.tap(find.text('Kirim Laporan'));
    await tester.pumpAndSettle();
    expect(
      find.text('Keterangan kendala minimal 5 karakter.'),
      findsOneWidget,
    );

    // Close safely without disposed-controller crash
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
