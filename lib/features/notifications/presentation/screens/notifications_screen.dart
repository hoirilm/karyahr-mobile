import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_refresh_indicator.dart';
import '../../../approvals/presentation/providers/approval_controller.dart';
import '../../../attendance/presentation/providers/attendance_controller.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../leaves/presentation/providers/leave_controller.dart';
import '../../../loans/presentation/providers/loan_controller.dart';
import '../../../overtimes/presentation/providers/overtime_controller.dart';
import '../../../reimbursements/presentation/providers/reimbursement_controller.dart';

enum AppNotificationTone { info, warning, success, error }

class AppNotificationItem {
  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    required this.route,
    required this.icon,
    required this.tone,
    this.isActionable = false,
  });

  final String id;
  final String title;
  final String message;
  final String category;
  final String route;
  final IconData icon;
  final AppNotificationTone tone;
  final bool isActionable;
}

/// Menghimpun notifikasi aktif secara real-time dari data API v1 milik user
/// (pengingat absen, antrean approval MSS, dan pembaruan status pengajuan ESS).
final appNotificationsProvider = Provider<List<AppNotificationItem>>((ref) {
  final user = ref.watch(authControllerProvider).user;
  if (user == null) return const [];

  final items = <AppNotificationItem>[];
  final hasEmp = user.employee != null;

  // 1. Pengingat Absensi Hari Ini
  if (hasEmp) {
    final today = ref.watch(attendanceTodayProvider).value;
    final rec = today?.record;
    if (today != null) {
      if (rec == null || !rec.hasClockedIn) {
        items.add(
          const AppNotificationItem(
            id: 'att-clock-in',
            title: 'Pengingat Clock-In',
            message: 'Anda belum melakukan absensi masuk hari ini.',
            category: 'Absensi',
            route: '${AppRoutes.attendanceClock}?mode=in',
            icon: Icons.login_rounded,
            tone: AppNotificationTone.warning,
            isActionable: true,
          ),
        );
      } else if (!rec.hasClockedOut) {
        items.add(
          AppNotificationItem(
            id: 'att-clock-out',
            title: 'Shift Sedang Berjalan',
            message:
                'Clock-in tercatat pukul ${AppFormatters.isoClockTime(rec.clockInAt)}. Jangan lupa clock-out saat selesai bekerja.',
            category: 'Absensi',
            route: '${AppRoutes.attendanceClock}?mode=out',
            icon: Icons.logout_rounded,
            tone: AppNotificationTone.info,
          ),
        );
      }

      if (rec?.needsReview == true) {
        items.add(
          const AppNotificationItem(
            id: 'att-review',
            title: 'Absensi Ditandai Perlu Tinjauan',
            message:
                'Kehadiran hari ini ditandai untuk ditinjau oleh tim HR.',
            category: 'Absensi',
            route: AppRoutes.home,
            icon: Icons.flag_rounded,
            tone: AppNotificationTone.error,
            isActionable: true,
          ),
        );
      }
    }
  }

  // 2. Antrean Persetujuan Tim (MSS)
  if (user.permissions.approveTeam) {
    final queue = ref.watch(approvalsQueueProvider).value;
    if (queue != null && queue.totalCount > 0) {
      final parts = <String>[
        if (queue.leaves.isNotEmpty) '${queue.leaves.length} cuti',
        if (queue.overtimes.isNotEmpty) '${queue.overtimes.length} lembur',
        if (queue.reimbursements.isNotEmpty)
          '${queue.reimbursements.length} reimbursement',
      ];
      items.add(
        AppNotificationItem(
          id: 'mss-approvals',
          title: '${queue.totalCount} Pengajuan Menunggu Persetujuan',
          message: 'Perlu ditindaklanjuti: ${parts.join(', ')}.',
          category: 'Persetujuan',
          route: AppRoutes.approvals,
          icon: Icons.fact_check_outlined,
          tone: AppNotificationTone.warning,
          isActionable: true,
        ),
      );
    }
  }

  if (!hasEmp) return items;

  // 3. Pembaruan Status Cuti Terbaru
  final leaves = ref.watch(leavesOverviewProvider).value?.requests ?? const [];
  for (final lr in leaves.take(3)) {
    if (lr.status == 'cancelled') continue;
    final (String title, AppNotificationTone tone) = switch (lr.status) {
      'approved' => ('Cuti Disetujui', AppNotificationTone.success),
      'rejected' => ('Cuti Ditolak', AppNotificationTone.error),
      'pending_hr' => ('Cuti Diteruskan ke HR', AppNotificationTone.info),
      _ => ('Cuti Menunggu Persetujuan', AppNotificationTone.info),
    };
    items.add(
      AppNotificationItem(
        id: 'leave-${lr.id}',
        title: title,
        message:
            '${lr.leaveTypeName} (${AppFormatters.dateShortWithDay(lr.startDate)})'
            '${lr.managerApproverName != null ? ' • Atasan: ${lr.managerApproverName}' : ''}',
        category: 'Cuti',
        route: AppRoutes.leaves,
        icon: Icons.beach_access_outlined,
        tone: tone,
      ),
    );
  }

  // 4. Pembaruan Status Lembur Terbaru
  final overtimes = ref.watch(overtimesListProvider).value ?? const [];
  for (final ot in overtimes.take(2)) {
    if (ot.status == 'cancelled') continue;
    final (String title, AppNotificationTone tone) = switch (ot.status) {
      'approved' => ('Lembur Disetujui', AppNotificationTone.success),
      'rejected' => ('Lembur Ditolak', AppNotificationTone.error),
      'pending_hr' => ('Lembur Diteruskan ke HR', AppNotificationTone.info),
      _ => ('Lembur Menunggu Persetujuan', AppNotificationTone.info),
    };
    items.add(
      AppNotificationItem(
        id: 'ot-${ot.id}',
        title: title,
        message:
            '${AppFormatters.dateShortWithDay(ot.workDate)} • ${ot.startTime}–${ot.endTime}',
        category: 'Lembur',
        route: AppRoutes.overtimes,
        icon: Icons.more_time_rounded,
        tone: tone,
      ),
    );
  }

  // 5. Pembaruan Status Reimbursement Terbaru
  final claims =
      ref.watch(reimbursementsOverviewProvider).value?.claims ?? const [];
  for (final cl in claims.take(2)) {
    if (cl.status == 'cancelled') continue;
    final (String title, AppNotificationTone tone) = switch (cl.status) {
      'paid' => ('Reimbursement Dibayar', AppNotificationTone.success),
      'approved' => ('Reimbursement Siap Cair', AppNotificationTone.success),
      'rejected' => ('Reimbursement Ditolak', AppNotificationTone.error),
      'pending_finance' =>
        ('Reimbursement Diteruskan ke Finance', AppNotificationTone.info),
      _ => ('Reimbursement Menunggu Persetujuan', AppNotificationTone.info),
    };
    items.add(
      AppNotificationItem(
        id: 'reimb-${cl.publicId}',
        title: title,
        message: '${cl.merchant} • ${AppFormatters.rupiah(cl.amount)}',
        category: 'Reimbursement',
        route: AppRoutes.reimbursements,
        icon: Icons.receipt_long_outlined,
        tone: tone,
      ),
    );
  }

  // 6. Pembaruan Status Kasbon Terbaru
  final loans = ref.watch(loansListProvider).value ?? const [];
  for (final loan in loans.take(2)) {
    if (loan.status == 'cancelled') continue;
    final (String title, AppNotificationTone tone) = switch (loan.status) {
      'paid_off' => ('${loan.typeLabel} Lunas', AppNotificationTone.success),
      'active' => ('${loan.typeLabel} Disetujui', AppNotificationTone.success),
      'rejected' => ('${loan.typeLabel} Ditolak', AppNotificationTone.error),
      _ => ('${loan.typeLabel} Menunggu Finance', AppNotificationTone.info),
    };
    items.add(
      AppNotificationItem(
        id: 'loan-${loan.id}',
        title: title,
        message:
            '${AppFormatters.rupiah(loan.principalAmount)} • Tenor ${loan.tenorMonths} bln',
        category: 'Kasbon',
        route: AppRoutes.loans,
        icon: Icons.account_balance_wallet_outlined,
        tone: tone,
      ),
    );
  }

  return items;
});

final actionableNotificationCountProvider = Provider<int>((ref) {
  return ref
      .watch(appNotificationsProvider)
      .where((e) => e.isActionable)
      .length;
});

/// Pusat Notifikasi in-app untuk melihat pengingat absen, antrean approval,
/// dan perkembangan status seluruh pengajuan ESS karyawan.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(appNotificationsProvider);
    final theme = Theme.of(context);
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text('Notifikasi')),
      body: AppRefreshIndicator(
        onRefresh: () async {
          final user = ref.read(authControllerProvider).user;
          if (user?.employee != null) {
            await ref.read(attendanceTodayProvider.notifier).refresh();
            ref.invalidate(leavesOverviewProvider);
            ref.invalidate(overtimesListProvider);
            ref.invalidate(reimbursementsOverviewProvider);
            ref.invalidate(loansListProvider);
          }
          if (user?.permissions.approveTeam == true) {
            ref.invalidate(approvalsQueueProvider);
          }
        },
        child: items.isEmpty
            ? ListView(
                physics: appRefreshPhysics,
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 60),
                  Icon(
                    Icons.notifications_none_rounded,
                    size: 44,
                    color: colors.mutedForeground,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Belum ada notifikasi baru.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.mutedForeground,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              )
            : ListView.separated(
                physics: appRefreshPhysics,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, index) {
                  final item = items[index];
                  final (Color bg, Color fg) = switch (item.tone) {
                    AppNotificationTone.success =>
                      (colors.successBg, colors.successFg),
                    AppNotificationTone.warning =>
                      (colors.warningBg, colors.warningFg),
                    AppNotificationTone.error => (
                        theme.colorScheme.error.withValues(alpha: 0.14),
                        theme.brightness == Brightness.dark
                            ? const Color(0xFFFF9CA3)
                            : theme.colorScheme.error,
                      ),
                    AppNotificationTone.info => (colors.infoBg, colors.infoFg),
                  };

                  return Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: () {
                        if (item.route == AppRoutes.home) {
                          context.pop();
                        } else {
                          context.push(item.route);
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: bg,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(item.icon, size: 20, color: fg),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.title,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      if (item.isActionable)
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: fg,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    item.message,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colors.mutedForeground,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    item.category,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: fg,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
