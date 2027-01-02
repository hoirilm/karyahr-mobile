import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_refresh_indicator.dart';
import '../../../../core/widgets/floating_pill_nav_bar.dart';
import '../../../../core/widgets/request_status_badge.dart';
import '../../../../core/widgets/secure_attachment_preview.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../../approvals/data/models/approval_models.dart';
import '../../../approvals/presentation/providers/approval_controller.dart';
import '../../../attendance/data/models/attendance_models.dart';
import '../../../attendance/presentation/providers/attendance_controller.dart';
import '../../../attendance/presentation/screens/attendance_history_tab.dart';
import '../../../attendance/presentation/widgets/attendance_status_badge.dart';
import '../../../attendance/presentation/widgets/server_clock_text.dart';
import '../../../attendance/presentation/widgets/working_hours_counter.dart';
import '../../../auth/data/models/auth_models.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../auth/presentation/widgets/user_avatar.dart';
import '../../../help/presentation/widgets/help_faq_sheet.dart';
import '../../../leaves/presentation/providers/leave_controller.dart';
import '../../../loans/presentation/providers/loan_controller.dart';
import '../../../notifications/presentation/providers/notification_controller.dart';
import '../../../notifications/presentation/screens/notifications_screen.dart';
import '../../../overtimes/presentation/providers/overtime_controller.dart';
import '../../../profile/presentation/widgets/digital_id_card_sheet.dart';
import '../../../reimbursements/presentation/providers/reimbursement_controller.dart';

/// Shell utama KaryaHR dengan 4 tab berbeda peran (tanpa duplikasi):
/// **Beranda** (hari ini & KPI) • **Riwayat** (absensi bulanan) •
/// **Layanan** (pusat ESS/MSS/finansial) • **Profil** (akun & aturan cabang).
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final theme = Theme.of(context);
    final colors = context.colors;
    final isDark = theme.brightness == Brightness.dark;

    if (user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final pendingApprovals = user.permissions.approveTeam
        ? (ref.watch(approvalsQueueProvider).value?.totalCount ?? 0)
        : 0;
    final actionableNotifs = ref.watch(actionableNotificationCountProvider);
    final serverUnreadAsync = ref.watch(serverUnreadNotificationCountProvider);
    final bellUnreadCount = serverUnreadAsync.value ?? actionableNotifs;

    final navItems = [
      FloatingNavItem(
        label: 'Beranda',
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
        badgeCount: pendingApprovals,
      ),
      const FloatingNavItem(
        label: 'Riwayat',
        icon: Icons.history_outlined,
        selectedIcon: Icons.history_rounded,
      ),
      const FloatingNavItem(
        label: 'Layanan',
        icon: Icons.grid_view_outlined,
        selectedIcon: Icons.grid_view_rounded,
      ),
      const FloatingNavItem(
        label: 'Profil',
        icon: Icons.person_outline_rounded,
        selectedIcon: Icons.person_rounded,
      ),
    ];

    final titles = [
      AppConfig.appName,
      'Riwayat Absensi',
      'Layanan',
      'Profil',
    ];

    return PopScope(
      canPop: _selectedIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_selectedIndex != 0) {
          setState(() => _selectedIndex = 0);
        }
      },
      child: Scaffold(
        extendBody: true,
      appBar: AppBar(
        title: Text(titles[_selectedIndex]),
        actions: [
          if (_selectedIndex == 3) ...[
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: IconButton.filledTonal(
                style: IconButton.styleFrom(
                  backgroundColor: colors.muted,
                  foregroundColor: theme.colorScheme.onSurface,
                  minimumSize: const Size(44, 44),
                ),
                onPressed: () => showDigitalIdCardSheet(context, user: user),
                tooltip: 'Kartu ID Digital',
                icon: const Icon(Icons.qr_code_2_rounded, size: 20),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: IconButton.filledTonal(
                style: IconButton.styleFrom(
                  backgroundColor: colors.muted,
                  foregroundColor: theme.colorScheme.onSurface,
                  minimumSize: const Size(44, 44),
                ),
                onPressed: () => context.push(AppRoutes.settings),
                tooltip: 'Pengaturan',
                icon: const Icon(Icons.settings_outlined, size: 20),
              ),
            ),
          ] else ...[
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: IconButton.filledTonal(
                style: IconButton.styleFrom(
                  backgroundColor: colors.muted,
                  foregroundColor: theme.colorScheme.onSurface,
                  minimumSize: const Size(44, 44),
                ),
                onPressed: () async {
                  await context.push(AppRoutes.notifications);
                  if (!mounted) return;
                  ref.invalidate(serverUnreadNotificationCountProvider);
                  ref.invalidate(serverNotificationsProvider);
                },
                tooltip: bellUnreadCount > 0
                    ? 'Notifikasi ($bellUnreadCount belum dibaca)'
                    : 'Notifikasi',
                icon: Badge(
                  isLabelVisible: bellUnreadCount > 0,
                  label: bellUnreadCount > 0
                      ? Text(
                          bellUnreadCount > 99 ? '99+' : '$bellUnreadCount',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        )
                      : null,
                  backgroundColor: theme.colorScheme.error,
                  child: const Icon(Icons.notifications_outlined, size: 20),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: IconButton.filledTonal(
                style: IconButton.styleFrom(
                  backgroundColor: colors.muted,
                  foregroundColor: theme.colorScheme.onSurface,
                  minimumSize: const Size(44, 44),
                ),
                onPressed: () => ref
                    .read(themeModeProvider.notifier)
                    .toggle(theme.brightness),
                tooltip: isDark ? 'Gunakan mode terang' : 'Gunakan mode gelap',
                icon: Icon(
                  isDark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                  size: 20,
                ),
              ),
            ),
          ],
        ],
      ),
      body: _FadeIndexedStack(
        index: _selectedIndex,
        children: [
          _DashboardTab(user: user),
          const AttendanceHistoryTab(),
          _ServicesTab(hasEmployee: user.employee != null),
          _ProfileTab(user: user),
        ],
      ),
      bottomNavigationBar: FloatingPillNavBar(
        selectedIndex: _selectedIndex,
        onSelected: (index) => setState(() => _selectedIndex = index),
        items: navItems,
      ),
      ),
    );
  }
}

class _FadeIndexedStack extends StatefulWidget {
  const _FadeIndexedStack({
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  State<_FadeIndexedStack> createState() => _FadeIndexedStackState();
}

class _FadeIndexedStackState extends State<_FadeIndexedStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 190),
      value: 1.0,
    );
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ).drive(Tween<double>(begin: 0.72, end: 1.0));
  }

  @override
  void didUpdateWidget(covariant _FadeIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: IndexedStack(
        index: widget.index,
        children: widget.children,
      ),
    );
  }
}

class _DashboardTab extends ConsumerWidget {
  const _DashboardTab({required this.user});

  final AuthUser user;

  String _greeting(AttendanceTodayResponse? today) {
    final hour = today != null
        ? (int.tryParse(AppFormatters.isoClockTime(today.serverNowRaw).split(':').first) ??
            DateTime.now().hour)
        : DateTime.now().hour;
    if (hour >= 4 && hour < 11) return 'Selamat pagi';
    if (hour >= 11 && hour < 15) return 'Selamat siang';
    if (hour >= 15 && hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  void _showTodayDetail(
    BuildContext context,
    WidgetRef ref,
    AttendanceTodayResponse today,
  ) {
    final record = today.record;
    if (record == null) return;
    final theme = Theme.of(context);
    final colors = context.colors;
    final tzAbbr = AppFormatters.timezoneAbbr(today.timezone);

    final rootContext = context;
    showModalBottomSheet<void>(
      context: rootContext,
      showDragHandle: true,
      backgroundColor: colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Ringkasan Absensi Hari Ini',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  AttendanceStatusBadge(status: record.status),
                ],
              ),
              const SizedBox(height: 12),
              _CleanInfoRow(
                icon: Icons.work_outline_rounded,
                label: 'Mode Kerja',
                value: AppFormatters.workModeLabel(record.workMode),
              ),
              const SizedBox(height: 8),
              _CleanInfoRow(
                icon: Icons.login_rounded,
                label: 'Clock-In',
                value: record.hasClockedIn
                    ? '${AppFormatters.isoClockTime(record.clockInAt)} $tzAbbr'
                        '${record.clockInDistanceM != null ? ' (${AppFormatters.distanceMeters(record.clockInDistanceM!)})' : ''}'
                    : '-',
              ),
              const SizedBox(height: 8),
              _CleanInfoRow(
                icon: Icons.logout_rounded,
                label: 'Clock-Out',
                value: record.hasClockedOut
                    ? '${AppFormatters.isoClockTime(record.clockOutAt)} $tzAbbr'
                    : 'Belum tercatat',
              ),
              if (record.workMinutes > 0) ...[
                const SizedBox(height: 8),
                _CleanInfoRow(
                  icon: Icons.timer_outlined,
                  label: 'Durasi Kerja',
                  value: AppFormatters.durationMinutes(record.workMinutes),
                ),
              ],
              if (record.notes != null && record.notes!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.muted,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    record.notes!,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
              if (record.clockInSelfieId != null ||
                  record.clockOutSelfieId != null) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (record.clockInSelfieId != null)
                      ActionChip(
                        avatar: const Icon(Icons.camera_front_rounded, size: 16),
                        label: const Text('Selfie Masuk'),
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          showSecureAttachmentSheet(
                            rootContext,
                            ref,
                            title: 'Selfie Clock-In',
                            subtitle:
                                '${AppFormatters.dateShortWithDay(record.workDate)} • ${AppFormatters.isoClockTime(record.clockInAt)} $tzAbbr',
                            attachmentId: record.clockInSelfieId,
                            mimeType: 'image/jpeg',
                          );
                        },
                      ),
                    if (record.clockOutSelfieId != null)
                      ActionChip(
                        avatar: const Icon(Icons.camera_front_rounded, size: 16),
                        label: const Text('Selfie Pulang'),
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          showSecureAttachmentSheet(
                            rootContext,
                            ref,
                            title: 'Selfie Clock-Out',
                            subtitle:
                                '${AppFormatters.dateShortWithDay(record.workDate)} • ${AppFormatters.isoClockTime(record.clockOutAt)} $tzAbbr',
                            attachmentId: record.clockOutSelfieId,
                            mimeType: 'image/jpeg',
                          );
                        },
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final emp = user.employee;
    final branch = emp?.branch;
    final firstName = user.displayName.split(' ').first;

    final todayAsync = emp != null ? ref.watch(attendanceTodayProvider) : null;
    final leavesAsync = emp != null ? ref.watch(leavesOverviewProvider) : null;
    final overtimesAsync =
        emp != null ? ref.watch(overtimesListProvider) : null;
    final reimbursementsAsync =
        emp != null ? ref.watch(reimbursementsOverviewProvider) : null;
    final loansAsync = emp != null ? ref.watch(loansListProvider) : null;
    final approvalsAsync =
        user.permissions.approveTeam ? ref.watch(approvalsQueueProvider) : null;

    final greeting = _greeting(todayAsync?.value);

    // Build compact recent activity list (max 4 items) from already-fetched ESS data
    final recentActivities = <_RecentActivityItem>[];
    if (emp != null) {
      final leaves = leavesAsync?.value?.requests ?? const [];
      for (final lr in leaves.take(1)) {
        recentActivities.add(
          _RecentActivityItem(
            icon: Icons.beach_access_outlined,
            tintBg: colors.accent,
            tintFg: colors.accentForeground,
            title: lr.leaveTypeName,
            subtitle:
                '${AppFormatters.dateShortWithDay(lr.startDate)} • ${AppFormatters.daysLabel(lr.daysCount)}',
            status: lr.status,
            route: AppRoutes.leaves,
          ),
        );
      }
      final overtimes = overtimesAsync?.value ?? const [];
      for (final ot in overtimes.take(1)) {
        recentActivities.add(
          _RecentActivityItem(
            icon: Icons.more_time_rounded,
            tintBg: colors.infoBg,
            tintFg: colors.infoFg,
            title: 'Lembur ${AppFormatters.dateShortWithDay(ot.workDate)}',
            subtitle:
                '${ot.startTime}–${ot.endTime} • ${AppFormatters.durationMinutes(ot.durationMinutes)}',
            status: ot.status,
            route: AppRoutes.overtimes,
          ),
        );
      }
      final claims = reimbursementsAsync?.value?.claims ?? const [];
      for (final cl in claims.take(1)) {
        recentActivities.add(
          _RecentActivityItem(
            icon: Icons.receipt_long_outlined,
            tintBg: colors.warningBg,
            tintFg: colors.warningFg,
            title: cl.merchant,
            subtitle:
                '${cl.categoryName} • ${AppFormatters.rupiah(cl.effectiveAmount)}',
            status: cl.status,
            route: AppRoutes.reimbursements,
          ),
        );
      }
      final loans = loansAsync?.value ?? const [];
      for (final loan in loans.take(1)) {
        recentActivities.add(
          _RecentActivityItem(
            icon: Icons.account_balance_wallet_outlined,
            tintBg: colors.successBg,
            tintFg: colors.successFg,
            title: '${loan.typeLabel} ${loan.tenorMonths} bln',
            subtitle: AppFormatters.rupiah(loan.principalAmount),
            status: loan.status,
            route: AppRoutes.loans,
          ),
        );
      }
    }

    return AppRefreshIndicator(
      onRefresh: () async {
        await ref.read(authControllerProvider.notifier).refreshMe();
        ref.invalidate(serverUnreadNotificationCountProvider);
        ref.invalidate(serverNotificationsProvider);
        if (emp != null) {
          ref.invalidate(leavesOverviewProvider);
          ref.invalidate(overtimesListProvider);
          ref.invalidate(reimbursementsOverviewProvider);
          ref.invalidate(loansListProvider);
          await ref.read(attendanceTodayProvider.notifier).refresh();
        }
        if (user.permissions.approveTeam) {
          ref.invalidate(approvalsQueueProvider);
        }
      },
      child: ListView(
        physics: appRefreshPhysics,
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 114),
        children: [
          Row(
            children: [
              UserAvatar(
                user: user,
                radius: 21,
                heroTag: 'user-avatar-home-${user.id}',
                onTap: () => showAvatarPreviewDialog(
                  context,
                  ref,
                  user,
                  heroTag: 'user-avatar-home-${user.id}',
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$greeting, $firstName',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        fontSize: 18.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      emp != null
                          ? [
                              if (emp.jobPosition != null) emp.jobPosition!,
                              if (branch != null) branch.name,
                            ].join(' • ')
                          : user.primaryRoleName,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.mutedForeground,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (emp == null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colors.muted,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.badge_outlined,
                        size: 30,
                        color: colors.mutedForeground,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Fitur Absensi Belum Tersedia',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Akun ini belum terhubung ke profil karyawan. Hubungi HR jika ini merupakan kesalahan.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.mutedForeground,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else
            todayAsync!.when(
              loading: () => const _HeroLoadingCard(),
              error: (error, _) {
                final message = error is ApiException
                    ? error.message
                    : 'Gagal memuat status absensi hari ini.';
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(
                          Icons.cloud_off_rounded,
                          size: 32,
                          color: theme.colorScheme.error,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          message,
                          style: theme.textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: () => ref
                              .read(attendanceTodayProvider.notifier)
                              .refresh(),
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                );
              },
              data: (today) => _TodayHeroCard(
                today: today,
                onTapCard: today.record != null
                    ? () => _showTodayDetail(context, ref, today)
                    : null,
                onClockIn: () =>
                    context.push('${AppRoutes.attendanceClock}?mode=in'),
                onClockOut: () =>
                    context.push('${AppRoutes.attendanceClock}?mode=out'),
              ),
            ),
          if (user.permissions.approveTeam) ...[
            const SizedBox(height: 18),
            _ApprovalBannerCard(
              pendingCount: approvalsAsync?.value?.totalCount,
              isLoading: approvalsAsync?.isLoading ?? false,
              detailText: _approvalBreakdown(approvalsAsync?.value),
              onTap: () => context.push(AppRoutes.approvals),
            ),
          ],
          if (emp != null) ...[
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                'Ajukan Cepat',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _QuickSubmitTile(
                    label: 'Cuti',
                    icon: Icons.beach_access_outlined,
                    tintBg: colors.accent,
                    tintFg: colors.accentForeground,
                    onTap: () => context.push(AppRoutes.leaveNew),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickSubmitTile(
                    label: 'Lembur',
                    icon: Icons.more_time_rounded,
                    tintBg: colors.infoBg,
                    tintFg: colors.infoFg,
                    onTap: () => context.push(AppRoutes.overtimeNew),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickSubmitTile(
                    label: 'Klaim',
                    icon: Icons.receipt_long_outlined,
                    tintBg: colors.warningBg,
                    tintFg: colors.warningFg,
                    onTap: () => context.push(AppRoutes.reimbursementNew),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickSubmitTile(
                    label: 'Kasbon',
                    icon: Icons.account_balance_wallet_outlined,
                    tintBg: colors.successBg,
                    tintFg: colors.successFg,
                    onTap: () => context.push(AppRoutes.loanNew),
                  ),
                ),
              ],
            ),
            if (recentActivities.isNotEmpty) ...[
              const SizedBox(height: 22),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Aktivitas Terbaru',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(44, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: () => context.push(AppRoutes.notifications),
                      child: const Text('Lihat semua'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Card(
                child: Column(
                  children: List.generate(recentActivities.length * 2 - 1, (i) {
                    if (i.isOdd) {
                      return Divider(
                        height: 1,
                        indent: 62,
                        endIndent: 16,
                        color: colors.border.withValues(alpha: 0.5),
                      );
                    }
                    final item = recentActivities[i ~/ 2];
                    return InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => context.push(item.route),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: item.tintBg,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                item.icon,
                                size: 18,
                                color: item.tintFg,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    item.subtitle,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: colors.mutedForeground,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            RequestStatusBadge(status: item.status),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _HeroLoadingCard extends StatelessWidget {
  const _HeroLoadingCard();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF174445), Color(0xFF122C34)]
              : const [Color(0xFF008476), Color(0xFF005C52)],
        ),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 120, height: 26, borderRadius: 8),
                  SizedBox(height: 6),
                  SkeletonBox(width: 150, height: 12, borderRadius: 6),
                ],
              ),
              Spacer(),
              SkeletonBox(width: 84, height: 24, borderRadius: 999),
            ],
          ),
          SizedBox(height: 16),
          SkeletonBox(width: 210, height: 12, borderRadius: 6),
          SizedBox(height: 18),
          Row(
            children: [
              Expanded(child: SkeletonBox(height: 52, borderRadius: 16)),
            ],
          ),
          SizedBox(height: 14),
          SkeletonBox(height: 56, borderRadius: 18),
        ],
      ),
    );
  }
}

double? _shiftProgress(AttendanceTodayResponse today) {
  final schedule = today.schedule;
  if (schedule == null) return null;
  int? toMinutes(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  final start = toMinutes(schedule.startTime);
  var end = toMinutes(schedule.endTime);
  var now = toMinutes(AppFormatters.isoClockTime(today.serverNowRaw));
  if (start == null || end == null || now == null) return null;
  if (end <= start) {
    end += 24 * 60;
    if (now < start) now += 24 * 60;
  }
  if (end == start) return null;
  return ((now - start) / (end - start)).clamp(0.0, 1.0);
}

class _TodayHeroCard extends StatelessWidget {
  const _TodayHeroCard({
    required this.today,
    this.onTapCard,
    required this.onClockIn,
    required this.onClockOut,
  });

  final AttendanceTodayResponse today;
  final VoidCallback? onTapCard;
  final VoidCallback onClockIn;
  final VoidCallback onClockOut;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final record = today.record;
    final schedule = today.schedule;
    final tzAbbr = AppFormatters.timezoneAbbr(today.timezone);
    final shiftProgress = _shiftProgress(today);

    final hasIn = record?.hasClockedIn ?? false;
    final hasOut = record?.hasClockedOut ?? false;

    final heroFg = Colors.white;
    final heroSubtle = Colors.white.withValues(alpha: 0.80);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [
                  Color(0xFF1A5A56),
                  Color(0xFF143C42),
                  Color(0xFF0E2530),
                ]
              : const [
                  Color(0xFF009688),
                  Color(0xFF00776A),
                  Color(0xFF005148),
                ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: isDark ? 0.14 : 0.20),
          width: 0.85,
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? const Color(0xFF071B20) : const Color(0xFF005D52))
                .withValues(alpha: isDark ? 0.44 : 0.30),
            blurRadius: 28,
            spreadRadius: -4,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(27.2),
        child: Stack(
          children: [
            Positioned(
              right: -36,
              top: -42,
              child: IgnorePointer(
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: isDark ? 0.06 : 0.10),
                  ),
                ),
              ),
            ),
            Positioned(
              left: -48,
              bottom: -58,
              child: IgnorePointer(
                child: Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF4FD1C5)
                        .withValues(alpha: isDark ? 0.08 : 0.12),
                  ),
                ),
              ),
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(28),
                onTap: onTapCard,
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: ServerClockText(
                              serverNowRaw: today.serverNowRaw,
                              fetchedAtUtc: today.fetchedAtUtc,
                              timezone: today.timezone,
                              timeStyle: theme.textTheme.headlineMedium?.copyWith(
                                color: heroFg,
                                fontWeight: FontWeight.w800,
                                fontSize: 28,
                                letterSpacing: -0.7,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                              dateStyle: theme.textTheme.bodySmall?.copyWith(
                                color: heroSubtle,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (record != null)
                                AttendanceStatusBadge(status: record.status)
                              else
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.22),
                                      width: 0.7,
                                    ),
                                  ),
                                  child: Text(
                                    'Belum Absen',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: heroFg,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              if (onTapCard != null) ...[
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Lihat detail',
                                      style: TextStyle(
                                        color: heroSubtle,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: 14,
                                      color: heroSubtle,
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                      if (schedule != null) ...[
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 14,
                              color: heroSubtle,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${schedule.name} • ${schedule.startTime}–${schedule.endTime} $tzAbbr'
                                '${schedule.lateGraceMinutes > 0 ? ' (toleransi ${schedule.lateGraceMinutes} mnt)' : ''}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: heroSubtle,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (shiftProgress != null) ...[
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: shiftProgress,
                              minHeight: 3.5,
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.16),
                              color: const Color(0xFF9FE8DB),
                            ),
                          ),
                        ],
                      ],
                      if (hasIn && !hasOut && record?.clockInAt != null) ...[
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: WorkingHoursCounter(
                            clockInAtRaw: record!.clockInAt!,
                            serverNowRaw: today.serverNowRaw,
                            fetchedAtUtc: today.fetchedAtUtc,
                          ),
                        ),
                      ],
                      if (record?.needsReview == true) ...[
                        const SizedBox(height: 10),
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: NeedsReviewBadge(),
                        ),
                      ],
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white
                              .withValues(alpha: isDark ? 0.08 : 0.12),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.14),
                            width: 0.75,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _CompactTimestampItem(
                                label: 'Masuk',
                                time: hasIn
                                    ? '${AppFormatters.isoClockTime(record!.clockInAt)} $tzAbbr'
                                    : '--:--',
                                isRecorded: hasIn,
                                meta: hasIn
                                    ? [
                                        AppFormatters.workModeLabel(
                                          record!.workMode,
                                        ),
                                        if (record.clockInDistanceM != null)
                                          AppFormatters.distanceMeters(
                                            record.clockInDistanceM!,
                                          ),
                                      ].join(' • ')
                                    : null,
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 30,
                              margin:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              color: Colors.white.withValues(alpha: 0.18),
                            ),
                            Expanded(
                              child: _CompactTimestampItem(
                                label: 'Pulang',
                                time: hasOut
                                    ? '${AppFormatters.isoClockTime(record!.clockOutAt)} $tzAbbr'
                                    : '--:--',
                                isRecorded: hasOut,
                                meta: hasOut && record!.workMinutes > 0
                                    ? AppFormatters.durationMinutes(
                                        record.workMinutes,
                                      )
                                    : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      _AttendanceActionButton(
                        hasIn: hasIn,
                        hasOut: hasOut,
                        onClockIn: onClockIn,
                        onClockOut: onClockOut,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactTimestampItem extends StatelessWidget {
  const _CompactTimestampItem({
    required this.label,
    required this.time,
    required this.isRecorded,
    this.meta,
  });

  final String label;
  final String time;
  final bool isRecorded;
  final String? meta;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isRecorded
                ? const Color(0xFF7BE0B8)
                : Colors.white.withValues(alpha: 0.30),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                meta != null ? '$label • $meta' : label,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.74),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                time,
                style: TextStyle(
                  color: isRecorded
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.62),
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tombol aksi utama **Clock-In / Clock-Out** di kartu hero Beranda dengan
/// sentuhan micro-interaktif halus: press scale (`0.968`), sapuan *sheen*
/// sekali jalan saat ditekan, dorongan panah arah kanan, haptic ringan, serta
/// transisi status halus saat berubah dari Clock-In → Clock-Out → Selesai.
class _AttendanceActionButton extends StatefulWidget {
  const _AttendanceActionButton({
    required this.hasIn,
    required this.hasOut,
    required this.onClockIn,
    required this.onClockOut,
  });

  final bool hasIn;
  final bool hasOut;
  final VoidCallback onClockIn;
  final VoidCallback onClockOut;

  @override
  State<_AttendanceActionButton> createState() =>
      _AttendanceActionButtonState();
}

class _AttendanceActionButtonState extends State<_AttendanceActionButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _tapFx;
  late final Animation<double> _sheen;
  late final Animation<double> _arrowShift;

  bool _isPressed = false;
  bool _navigating = false;

  bool get _isActive => widget.hasIn && !widget.hasOut;
  bool get _isDone => widget.hasIn && widget.hasOut;

  @override
  void initState() {
    super.initState();
    _tapFx = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    _sheen = CurvedAnimation(parent: _tapFx, curve: Curves.easeOutCubic);
    _arrowShift = Tween<double>(begin: 0, end: 5).animate(
      CurvedAnimation(
        parent: _tapFx,
        curve: const Interval(0.0, 0.7, curve: Curves.easeOutCubic),
      ),
    );
  }

  @override
  void didUpdateWidget(covariant _AttendanceActionButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hasIn != widget.hasIn || oldWidget.hasOut != widget.hasOut) {
      _navigating = false;
      _isPressed = false;
      _tapFx.value = 0;
    }
  }

  @override
  void dispose() {
    _tapFx.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    if (_isDone || _navigating) return;
    _navigating = true;
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    HapticFeedback.lightImpact();

    if (!disableAnim && mounted) {
      _tapFx.forward(from: 0);
      await Future<void>.delayed(const Duration(milliseconds: 110));
    }
    if (!mounted) return;
    if (_isActive) {
      widget.onClockOut();
    } else {
      widget.onClockIn();
    }

    // Reset efek visual setelah navigasi selesai / dibatalkan.
    Future<void>.delayed(const Duration(milliseconds: 260), () {
      if (mounted) {
        _tapFx.value = 0;
        setState(() {
          _isPressed = false;
          _navigating = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isActive = _isActive;
    final isDone = _isDone;
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final label = isDone
        ? 'Absensi Selesai'
        : isActive
            ? 'Clock-Out'
            : 'Clock-In';

    final leadingIcon = isDone
        ? Icons.check_circle_outline_rounded
        : isActive
            ? Icons.logout_rounded
            : Icons.login_rounded;

    final bgColor = isDone
        ? Colors.white.withValues(alpha: 0.14)
        : isActive
            ? const Color(0xFFDDF5EF)
            : Colors.white;

    final fgColor = isDone
        ? Colors.white.withValues(alpha: 0.90)
        : isActive
            ? const Color(0xFF003B34)
            : isDark
                ? const Color(0xFF0A3633)
                : const Color(0xFF005148);

    final borderColor = isDone
        ? Colors.white.withValues(alpha: 0.22)
        : isActive
            ? const Color(0xFF9FE8DB).withValues(alpha: 0.85)
            : Colors.white.withValues(alpha: 0.90);

    final stateKey = isDone
        ? 'done'
        : isActive
            ? 'out'
            : 'in';

    final radius = BorderRadius.circular(18);

    return Semantics(
      key: const ValueKey('attendance-action-button'),
      button: !isDone,
      enabled: !isDone,
      label: label,
      child: AnimatedScale(
        scale: !isDone && _isPressed ? 0.968 : 1.0,
        duration:
            disableAnim ? Duration.zero : const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration:
              disableAnim ? Duration.zero : const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          height: 56,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: radius,
            border: Border.all(color: borderColor, width: 1.0),
            boxShadow: isDone
                ? const []
                : [
                    BoxShadow(
                      color: Colors.black
                          .withValues(alpha: _isPressed ? 0.10 : 0.18),
                      blurRadius: _isPressed ? 6 : 16,
                      offset: Offset(0, _isPressed ? 2 : 6),
                    ),
                  ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(17),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (!isDone)
                  IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _sheen,
                      builder: (context, _) {
                        if (_sheen.value <= 0.0 || _sheen.value >= 1.0) {
                          return const SizedBox.shrink();
                        }
                        final alignX = -1.8 + (_sheen.value * 3.6);
                        return FractionallySizedBox(
                          widthFactor: 0.42,
                          alignment: Alignment(alignX, 0),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  const Color(0xFF0D7C72).withValues(alpha: 0),
                                  const Color(0xFF0D7C72)
                                      .withValues(alpha: 0.16),
                                  const Color(0xFF0D7C72).withValues(alpha: 0),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: radius,
                    splashColor: const Color(0xFF0D7C72).withValues(alpha: 0.12),
                    highlightColor:
                        const Color(0xFF0D7C72).withValues(alpha: 0.06),
                    onTapDown: isDone
                        ? null
                        : (_) => setState(() => _isPressed = true),
                    onTapUp: isDone
                        ? null
                        : (_) => setState(() => _isPressed = false),
                    onTapCancel: isDone
                        ? null
                        : () => setState(() => _isPressed = false),
                    onTap: isDone ? null : _handleTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: AnimatedSwitcher(
                        duration: disableAnim
                            ? Duration.zero
                            : const Duration(milliseconds: 200),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeOutCubic,
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: ScaleTransition(
                            scale: Tween<double>(begin: 0.94, end: 1.0)
                                .animate(anim),
                            child: child,
                          ),
                        ),
                        child: Row(
                          key: ValueKey(stateKey),
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(leadingIcon, size: 20, color: fgColor),
                            const SizedBox(width: 9),
                            Text(
                              label,
                              style: TextStyle(
                                color: fgColor,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (!isDone) ...[
                              const SizedBox(width: 6),
                              AnimatedBuilder(
                                animation: _arrowShift,
                                builder: (context, child) =>
                                    Transform.translate(
                                  offset: Offset(_arrowShift.value, 0),
                                  child: child,
                                ),
                                child: Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 18,
                                  color: fgColor.withValues(alpha: 0.80),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RecentActivityItem {
  const _RecentActivityItem({
    required this.icon,
    required this.tintBg,
    required this.tintFg,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.route,
  });

  final IconData icon;
  final Color tintBg;
  final Color tintFg;
  final String title;
  final String subtitle;
  final String status;
  final String route;
}

class _QuickSubmitTile extends StatelessWidget {
  const _QuickSubmitTile({
    required this.label,
    required this.icon,
    required this.tintBg,
    required this.tintFg,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color tintBg;
  final Color tintFg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: tintBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: tintFg),
              ),
              const SizedBox(height: 7),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String? _approvalBreakdown(ApprovalsQueue? queue) {
  if (queue == null || queue.totalCount == 0) return null;
  final parts = <String>[
    if (queue.leaves.isNotEmpty) '${queue.leaves.length} cuti',
    if (queue.overtimes.isNotEmpty) '${queue.overtimes.length} lembur',
    if (queue.reimbursements.isNotEmpty) '${queue.reimbursements.length} klaim',
  ];
  return '${parts.join(' • ')} menunggu keputusan Anda.';
}

class _ApprovalBannerCard extends StatelessWidget {
  const _ApprovalBannerCard({
    required this.pendingCount,
    this.isLoading = false,
    this.detailText,
    required this.onTap,
  });

  final int? pendingCount;
  final bool isLoading;
  final String? detailText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final hasPending = pendingCount != null && pendingCount! > 0;
    final isAllClear = pendingCount != null && pendingCount == 0;

    if (isAllClear) {
      return Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(
                  Icons.task_alt_rounded,
                  color: colors.successFg,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Persetujuan Tim • Semua sudah ditinjau',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.mutedForeground,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: colors.mutedForeground,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Card(
      color: colors.accent,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.accentForeground.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.fact_check_outlined,
                  color: colors.accentForeground,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Persetujuan Tim',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colors.accentForeground,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      pendingCount == null
                          ? (isLoading
                              ? 'Memuat antrean...'
                              : 'Tinjau antrean cuti, lembur & klaim tim.')
                          : hasPending
                              ? (detailText ??
                                  '$pendingCount pengajuan menunggu keputusan Anda.')
                              : 'Semua pengajuan tim sudah ditinjau.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.accentForeground.withValues(alpha: 0.85),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (hasPending) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$pendingCount',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 15,
                color: colors.accentForeground,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tab **Layanan** — hub modul, riwayat & status layanan ESS, MSS, serta
/// finansial pribadi. Aksi buat baru 1-tap tersedia di `Ajukan Cepat` Beranda
/// dan di masing-masing halaman daftar.
class _ServicesTab extends ConsumerWidget {
  const _ServicesTab({required this.hasEmployee});

  final bool hasEmployee;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final leavesAsync =
        hasEmployee ? ref.watch(leavesOverviewProvider) : null;
    final overtimesAsync =
        hasEmployee ? ref.watch(overtimesListProvider) : null;
    final reimbursementsAsync =
        hasEmployee ? ref.watch(reimbursementsOverviewProvider) : null;
    final loansAsync = hasEmployee ? ref.watch(loansListProvider) : null;

    if (!hasEmployee) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Akun ini belum terhubung ke profil karyawan sehingga layanan ESS belum tersedia. Persetujuan tim dapat diakses langsung dari tab Beranda.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.mutedForeground,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
    }

    final leavesData = leavesAsync?.value;
    final pendingLeaves =
        leavesData?.requests.where((r) => r.canCancel).length ?? 0;
    final leaveBalance = leavesData?.balance;
    final leaveProgress =
        (leaveBalance != null && leaveBalance.totalAvailable > 0)
            ? (leaveBalance.remainingDays / leaveBalance.totalAvailable)
                .clamp(0.0, 1.0)
            : null;

    final overtimes = overtimesAsync?.value ?? const [];
    final pendingOvertimes = overtimes.where((r) => r.canCancel).length;
    final approvedOvertimeMinutes = overtimes
        .where((r) => r.status == 'approved')
        .fold<int>(
          0,
          (sum, r) => sum + (r.approvedMinutes ?? r.durationMinutes),
        );

    final reimData = reimbursementsAsync?.value;
    final pendingClaims =
        reimData?.claims.where((c) => c.canCancel).length ?? 0;
    final reimCategoryCount = reimData?.categories.length ?? 0;

    final loans = loansAsync?.value ?? const [];
    final pendingLoans = loans.where((l) => l.canCancel).length;
    final activeLoanItems =
        loans.where((l) => l.status == 'active' || l.status == 'approved');
    final activeLoans = activeLoanItems.length;
    final activeRemaining = activeLoanItems.fold<int>(
      0,
      (sum, l) => sum + l.remainingAmount,
    );
    final activePrincipal = activeLoanItems.fold<int>(
      0,
      (sum, l) => sum + l.principalAmount,
    );
    final loanPaidProgress = activePrincipal > 0
        ? ((activePrincipal - activeRemaining) / activePrincipal)
            .clamp(0.0, 1.0)
        : null;

    final totalPending =
        pendingLeaves + pendingOvertimes + pendingClaims + pendingLoans;

    return AppRefreshIndicator(
      onRefresh: () async {
        ref.invalidate(leavesOverviewProvider);
        ref.invalidate(overtimesListProvider);
        ref.invalidate(reimbursementsOverviewProvider);
        ref.invalidate(loansListProvider);
        await Future.wait([
          ref
              .read(leavesOverviewProvider.future)
              .then<Object?>((_) => null)
              .catchError((_) => null),
          ref
              .read(overtimesListProvider.future)
              .then<Object?>((_) => null)
              .catchError((_) => null),
          ref
              .read(reimbursementsOverviewProvider.future)
              .then<Object?>((_) => null)
              .catchError((_) => null),
          ref
              .read(loansListProvider.future)
              .then<Object?>((_) => null)
              .catchError((_) => null),
        ]);
      },
      child: ListView(
        physics: appRefreshPhysics,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 114),
        children: [
          if (hasEmployee) ...[
            // Live status strip for quick glance
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: totalPending > 0 ? colors.warningBg : colors.accent,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: (totalPending > 0
                          ? colors.warningFg
                          : colors.accentForeground)
                      .withValues(alpha: 0.14),
                  width: 0.8,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: (totalPending > 0
                              ? colors.warningFg
                              : colors.accentForeground)
                          .withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      totalPending > 0
                          ? Icons.hourglass_top_rounded
                          : Icons.verified_outlined,
                      size: 15,
                      color: totalPending > 0
                          ? colors.warningFg
                          : colors.accentForeground,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      totalPending > 0
                          ? '$totalPending pengajuan Anda sedang menunggu proses'
                          : 'Tidak ada pengajuan tertunda saat ini',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: totalPending > 0
                            ? colors.warningFg
                            : colors.accentForeground,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 10),
              child: Row(
                children: [
                  Text(
                    'Semua Layanan',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colors.mutedForeground,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '6 modul',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.mutedForeground.withValues(alpha: 0.8),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _ServiceBentoCard(
                      index: 0,
                      icon: Icons.event_available_rounded,
                      watermarkIcon: Icons.beach_access_rounded,
                      tintBg: colors.accent,
                      tintFg: colors.accentForeground,
                      title: 'Cuti & Izin',
                      highlightValue: leaveBalance != null
                          ? AppFormatters.daysLabel(leaveBalance.remainingDays)
                          : null,
                      metric: leaveBalance != null
                          ? 'Sisa kuota tahun ini'
                          : 'Saldo & delegasi',
                      badgeText:
                          pendingLeaves > 0 ? '$pendingLeaves menunggu' : null,
                      badgeBg: colors.warningBg,
                      badgeFg: colors.warningFg,
                      progress: leaveProgress,
                      progressColor: theme.colorScheme.primary,
                      reserveProgressSlot: leaveProgress != null,
                      onTap: () => context.push(AppRoutes.leaves),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ServiceBentoCard(
                      index: 1,
                      icon: Icons.more_time_rounded,
                      watermarkIcon: Icons.schedule_rounded,
                      tintBg: colors.infoBg,
                      tintFg: colors.infoFg,
                      title: 'Lembur',
                      highlightValue: approvedOvertimeMinutes > 0
                          ? AppFormatters.durationMinutes(
                              approvedOvertimeMinutes,
                            )
                          : null,
                      metric: approvedOvertimeMinutes > 0
                          ? 'Total disetujui'
                          : 'Catat jam & status',
                      badgeText: pendingOvertimes > 0
                          ? '$pendingOvertimes menunggu'
                          : null,
                      badgeBg: colors.warningBg,
                      badgeFg: colors.warningFg,
                      reserveProgressSlot: leaveProgress != null,
                      onTap: () => context.push(AppRoutes.overtimes),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _ServiceBentoCard(
                      index: 2,
                      icon: Icons.receipt_long_rounded,
                      watermarkIcon: Icons.receipt_rounded,
                      tintBg: colors.warningBg,
                      tintFg: colors.warningFg,
                      title: 'Reimbursement',
                      highlightValue: reimCategoryCount > 0
                          ? '$reimCategoryCount Kategori'
                          : null,
                      metric: reimCategoryCount > 0
                          ? 'Plafon aktif tersedia'
                          : 'Plafon & bukti struk',
                      badgeText:
                          pendingClaims > 0 ? '$pendingClaims menunggu' : null,
                      badgeBg: colors.warningBg,
                      badgeFg: colors.warningFg,
                      reserveProgressSlot: loanPaidProgress != null,
                      onTap: () => context.push(AppRoutes.reimbursements),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ServiceBentoCard(
                      index: 3,
                      icon: Icons.account_balance_wallet_outlined,
                      watermarkIcon: Icons.account_balance_rounded,
                      tintBg: colors.muted,
                      tintFg: theme.colorScheme.primary,
                      title: 'Kasbon',
                      highlightValue: activeRemaining > 0
                          ? AppFormatters.rupiah(activeRemaining)
                          : null,
                      metric: activeRemaining > 0
                          ? 'Sisa cicilan aktif'
                          : 'Tanpa cicilan aktif',
                      badgeText: pendingLoans > 0
                          ? '$pendingLoans menunggu'
                          : activeLoans > 0
                              ? 'Aktif'
                              : null,
                      badgeBg: pendingLoans > 0
                          ? colors.warningBg
                          : colors.successBg,
                      badgeFg: pendingLoans > 0
                          ? colors.warningFg
                          : colors.successFg,
                      progress: loanPaidProgress,
                      progressColor: colors.successFg,
                      reserveProgressSlot: loanPaidProgress != null,
                      onTap: () => context.push(AppRoutes.loans),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _ServiceBentoCard(
                      index: 4,
                      icon: Icons.payments_outlined,
                      watermarkIcon: Icons.savings_outlined,
                      tintBg: colors.successBg,
                      tintFg: colors.successFg,
                      title: 'Slip Gaji',
                      highlightValue: 'Rp •••••••',
                      metric: 'Terlindungi biometrik',
                      metricIcon: Icons.lock_outline_rounded,
                      onTap: () => context.push(AppRoutes.payslips),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ServiceBentoCard(
                      index: 5,
                      icon: Icons.description_outlined,
                      watermarkIcon: Icons.verified_user_outlined,
                      tintBg: colors.infoBg,
                      tintFg: colors.infoFg,
                      title: '1721-A1',
                      highlightValue: 'PPh 21',
                      metric: 'Bukti potong tahunan',
                      onTap: () => context.push(AppRoutes.bupot),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'Perusahaan & Rekan',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.mutedForeground,
              ),
            ),
          ),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.apartment_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  title: Text(
                    'Hub Perusahaan',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    'Pengumuman, dokumen, polling, tugas, onboarding & aset',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: colors.mutedForeground,
                  ),
                  onTap: () => context.push(AppRoutes.company),
                ),
                Divider(height: 1, color: colors.border),
                ListTile(
                  leading: Icon(
                    Icons.people_outline_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  title: Text(
                    'Direktori Rekan Kerja',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    'Daftar tim, jabatan, email kerja & status hadir hari ini',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: colors.mutedForeground,
                  ),
                  onTap: () => context.push(AppRoutes.directory),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceBentoCard extends StatefulWidget {
  const _ServiceBentoCard({
    required this.index,
    required this.icon,
    required this.watermarkIcon,
    required this.tintBg,
    required this.tintFg,
    required this.title,
    this.highlightValue,
    required this.metric,
    this.metricIcon,
    this.badgeText,
    this.badgeBg,
    this.badgeFg,
    this.progress,
    this.progressColor,
    this.reserveProgressSlot = false,
    required this.onTap,
  });

  final int index;
  final IconData icon;
  final IconData watermarkIcon;
  final Color tintBg;
  final Color tintFg;
  final String title;
  final String? highlightValue;
  final String metric;
  final IconData? metricIcon;
  final String? badgeText;
  final Color? badgeBg;
  final Color? badgeFg;
  final double? progress;
  final Color? progressColor;
  final bool reserveProgressSlot;
  final VoidCallback onTap;

  @override
  State<_ServiceBentoCard> createState() => _ServiceBentoCardState();
}

class _ServiceBentoCardState extends State<_ServiceBentoCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final isDark = theme.brightness == Brightness.dark;
    final delayMs = (widget.index * 55).clamp(0, 320);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 360 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (context, anim, child) {
        return Opacity(
          opacity: anim.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1.0 - anim) * 14.0),
            child: child,
          ),
        );
      },
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.alphaBlend(
                  widget.tintBg.withValues(alpha: isDark ? 0.22 : 0.34),
                  colors.card,
                ),
                colors.card,
              ],
            ),
            border: Border.all(
              color: _pressed
                  ? widget.tintFg.withValues(alpha: 0.38)
                  : colors.border.withValues(alpha: isDark ? 0.45 : 0.28),
              width: _pressed ? 1.1 : 0.75,
            ),
            boxShadow: isDark
                ? const []
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.045),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(23.2),
            child: Stack(
              children: [
                // Subtle decorative watermark icon in bottom-right
                Positioned(
                  right: -12,
                  bottom: -14,
                  child: IgnorePointer(
                    child: Transform.rotate(
                      angle: -0.22,
                      child: Icon(
                        widget.watermarkIcon,
                        size: 74,
                        color: widget.tintFg
                            .withValues(alpha: isDark ? 0.07 : 0.06),
                      ),
                    ),
                  ),
                ),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      widget.onTap();
                    },
                    onHighlightChanged: _setPressed,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 148),
                      child: Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: widget.tintBg,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color:
                                          widget.tintFg.withValues(alpha: 0.10),
                                      width: 0.7,
                                    ),
                                  ),
                                  child: Icon(
                                    widget.icon,
                                    color: widget.tintFg,
                                    size: 21,
                                  ),
                                ),
                                const Spacer(),
                                if (widget.badgeText != null)
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: widget.badgeBg ?? colors.muted,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        border: Border.all(
                                          color: (widget.badgeFg ??
                                                  colors.mutedForeground)
                                              .withValues(alpha: 0.22),
                                          width: 0.7,
                                        ),
                                      ),
                                      child: Text(
                                        widget.badgeText!,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: widget.badgeFg ??
                                              colors.mutedForeground,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 9.5,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  )
                                else
                                  Container(
                                    width: 26,
                                    height: 26,
                                    decoration: BoxDecoration(
                                      color: colors.muted
                                          .withValues(alpha: isDark ? 0.55 : 0.75),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 13,
                                      color: colors.mutedForeground,
                                    ),
                                  ),
                              ],
                            ),
                            const Spacer(),
                            const SizedBox(height: 14),
                            Text(
                              widget.title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (widget.highlightValue != null) ...[
                              const SizedBox(height: 3),
                              Text(
                                widget.highlightValue!,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                  color: widget.tintFg,
                                  letterSpacing: -0.2,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                if (widget.metricIcon != null) ...[
                                  Icon(
                                    widget.metricIcon,
                                    size: 11.5,
                                    color: colors.mutedForeground,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Expanded(
                                  child: Text(
                                    widget.metric,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: colors.mutedForeground,
                                      fontSize: 10.5,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            if (widget.progress != null ||
                                widget.reserveProgressSlot) ...[
                              const SizedBox(height: 8),
                              TweenAnimationBuilder<double>(
                                tween: Tween<double>(
                                  begin: 0.0,
                                  end: widget.progress ?? 0.0,
                                ),
                                duration: const Duration(milliseconds: 650),
                                curve: Curves.easeOutCubic,
                                builder: (context, value, _) {
                                  return ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      value: value,
                                      minHeight: 4.5,
                                      backgroundColor: widget.progress != null
                                          ? colors.muted
                                          : Colors.transparent,
                                      color: widget.progressColor ??
                                          theme.colorScheme.primary,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileTab extends ConsumerWidget {
  const _ProfileTab({required this.user});

  final AuthUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final emp = user.employee;
    final branch = emp?.branch;
    final theme = Theme.of(context);
    final colors = context.colors;

    return AppRefreshIndicator(
      onRefresh: () => ref.read(authControllerProvider.notifier).refreshMe(),
      child: ListView(
        physics: appRefreshPhysics,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 114),
        children: [
          Column(
            children: [
              UserAvatar(
                user: user,
                radius: 38,
                heroTag: 'user-avatar-profile-${user.id}',
                showEditBadge: true,
                onTap: () => showAvatarPreviewDialog(
                  context,
                  ref,
                  user,
                  heroTag: 'user-avatar-profile-${user.id}',
                ),
                onEditTap: () => showAvatarPickerSheet(context, ref),
              ),
              const SizedBox(height: 12),
              Text(
                user.displayName,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 2),
              Text(
                user.email,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.mutedForeground,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: (user.roles.isEmpty
                        ? [user.primaryRoleName]
                        : user.roles.map((r) => r.name).toList())
                    .map(
                      (roleName) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: colors.accent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          roleName,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.accentForeground,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'Informasi Karyawan',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.mutedForeground,
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: emp == null
                  ? Text(
                      'Akun ini belum terhubung ke data karyawan.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.mutedForeground,
                      ),
                    )
                  : Column(
                      children: [
                        _CleanInfoRow(
                          icon: Icons.badge_outlined,
                          label: 'NIP',
                          value: emp.nip.isEmpty ? '-' : emp.nip,
                        ),
                        if (emp.employmentStatusLabel != null) ...[
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Divider(),
                          ),
                          _CleanInfoRow(
                            icon: Icons.verified_user_outlined,
                            label: 'Status',
                            value: emp.employmentStatusLabel!,
                          ),
                        ],
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Divider(),
                        ),
                        _CleanInfoRow(
                          icon: Icons.work_outline_rounded,
                          label: 'Jabatan',
                          value: emp.jobPosition ?? '-',
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Divider(),
                        ),
                        _CleanInfoRow(
                          icon: Icons.groups_outlined,
                          label: 'Departemen',
                          value: emp.department ?? '-',
                        ),
                        if (emp.managerName != null) ...[
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Divider(),
                          ),
                          _CleanInfoRow(
                            icon: Icons.supervisor_account_outlined,
                            label: 'Atasan',
                            value: emp.managerName!,
                          ),
                        ],
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Divider(),
                        ),
                        _CleanInfoRow(
                          icon: Icons.laptop_mac_rounded,
                          label: 'Mode Kerja',
                          value: AppFormatters.workModeLabel(emp.workMode),
                        ),
                        if (emp.joinDate != null) ...[
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Divider(),
                          ),
                          _CleanInfoRow(
                            icon: Icons.calendar_today_outlined,
                            label: 'Bergabung',
                            value:
                                '${AppFormatters.dateShortWithDay(emp.joinDate!)}'
                                '${emp.tenureLabel != null ? ' • ${emp.tenureLabel}' : ''}',
                          ),
                        ],
                        if (emp.contractEndDate != null) ...[
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Divider(),
                          ),
                          _CleanInfoRow(
                            icon: Icons.event_outlined,
                            label: 'Akhir Kontrak',
                            value: AppFormatters.dateShortWithDay(
                              emp.contractEndDate!,
                            ),
                          ),
                        ],
                        if (branch != null) ...[
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Divider(),
                          ),
                          _CleanInfoRow(
                            icon: Icons.apartment_rounded,
                            label: 'Cabang',
                            value: '${branch.code} — ${branch.name}',
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Divider(),
                          ),
                          _CleanInfoRow(
                            icon: Icons.public_rounded,
                            label: 'Zona Waktu',
                            value:
                                '${AppFormatters.timezoneAbbr(branch.timezone)} (${branch.timezone})',
                          ),
                        ],
                      ],
                    ),
            ),
          ),
          if (emp != null && emp.hasPrivateDetails) ...[
            const SizedBox(height: 18),
            _EmployeePrivateDetailsCard(employee: emp),
          ],
          if (branch != null) ...[
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                'Aturan Absensi Cabang',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.mutedForeground,
                ),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                child: Column(
                  children: [
                    if (emp?.workSchedule != null) ...[
                      _CleanInfoRow(
                        icon: Icons.schedule_rounded,
                        label: 'Jadwal Shift',
                        value:
                            '${emp!.workSchedule!.name} • ${emp.workSchedule!.startTime}–${emp.workSchedule!.endTime}',
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Divider(),
                      ),
                    ],
                    _CleanInfoRow(
                      icon: Icons.radar_rounded,
                      label: 'Radius Geofence',
                      value: '${branch.geofenceRadiusM} meter',
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Divider(),
                    ),
                    _CleanInfoRow(
                      icon: Icons.camera_front_outlined,
                      label: 'Selfie',
                      value:
                          'WFO ${branch.requireSelfieWfo ? 'Wajib' : 'Opsional'} • WFA ${branch.requireSelfieWfa ? 'Wajib' : 'Opsional'}',
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'Hak Akses Akun',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.mutedForeground,
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _PermissionChip(
                    label: 'Persetujuan Tim',
                    enabled: user.permissions.approveTeam,
                  ),
                  _PermissionChip(
                    label: 'Kelola Absensi',
                    enabled: user.permissions.manageAttendance,
                  ),
                  _PermissionChip(
                    label: 'Kelola Reimbursement',
                    enabled: user.permissions.manageReimbursements,
                  ),
                  _PermissionChip(
                    label: 'Lihat Kompensasi',
                    enabled: user.permissions.viewCompensation,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: Icon(
                Icons.help_outline_rounded,
                color: theme.colorScheme.primary,
              ),
              title: Text(
                'Bantuan & FAQ',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                'Panduan absensi, cuti, slip gaji & privasi',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.mutedForeground,
                ),
              ),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: colors.mutedForeground,
              ),
              onTap: () => showHelpFaqSheet(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmployeePrivateDetailsCard extends StatefulWidget {
  const _EmployeePrivateDetailsCard({required this.employee});

  final EmployeeInfo employee;

  @override
  State<_EmployeePrivateDetailsCard> createState() =>
      _EmployeePrivateDetailsCardState();
}

class _EmployeePrivateDetailsCardState
    extends State<_EmployeePrivateDetailsCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final emp = widget.employee;
    final theme = Theme.of(context);
    final colors = context.colors;
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final rows = <Widget>[
      if (emp.workEmail != null)
        _CleanInfoRow(
          icon: Icons.mail_outline_rounded,
          label: 'Email Kerja',
          value: emp.workEmail!,
        ),
      if (emp.phone != null)
        _CleanInfoRow(
          icon: Icons.phone_outlined,
          label: 'No. Telepon',
          value: emp.phone!,
        ),
      if (emp.address != null)
        _CleanInfoRow(
          icon: Icons.home_outlined,
          label: 'Alamat',
          value: emp.address!,
        ),
      if (emp.ptkpStatus != null)
        _CleanInfoRow(
          icon: Icons.receipt_long_outlined,
          label: 'PTKP / Pajak',
          value:
              '${emp.ptkpStatus}${emp.taxMethodLabel != null ? ' • ${emp.taxMethodLabel}' : ''}',
        ),
      if (emp.nikMasked != null)
        _CleanInfoRow(
          icon: Icons.credit_card_outlined,
          label: 'NIK',
          value: emp.nikMasked!,
        ),
      if (emp.npwpMasked != null)
        _CleanInfoRow(
          icon: Icons.description_outlined,
          label: 'NPWP',
          value: emp.npwpMasked!,
        ),
      if (emp.bankName != null || emp.bankAccountMasked != null)
        _CleanInfoRow(
          icon: Icons.account_balance_outlined,
          label: 'Rekening Payroll',
          value: [
            if (emp.bankName != null) emp.bankName!,
            if (emp.bankAccountMasked != null) emp.bankAccountMasked!,
          ].join(' • '),
        ),
      if (emp.bankBranch != null)
        _CleanInfoRow(
          icon: Icons.location_city_outlined,
          label: 'Cabang Bank',
          value: emp.bankBranch!,
        ),
      if (emp.bpjsKesActive != null)
        _CleanInfoRow(
          icon: Icons.health_and_safety_outlined,
          label: 'BPJS Kesehatan',
          value: emp.bpjsKesActive!
              ? 'Aktif${emp.bpjsKesFaskes != null ? ' • ${emp.bpjsKesFaskes}' : ''}'
              : 'Nonaktif',
        ),
      if (emp.bpjsTkActive != null)
        _CleanInfoRow(
          icon: Icons.shield_outlined,
          label: 'BPJS TK',
          value: emp.bpjsTkActive! ? 'Aktif' : 'Nonaktif',
        ),
    ];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Semantics(
            button: true,
            expanded: _expanded,
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _expanded = !_expanded);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lock_person_outlined,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Data Pribadi, Pajak & BPJS',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            _expanded
                                ? 'Ketuk untuk menyembunyikan'
                                : 'Kontak, PTKP, rekening & BPJS (tersensor)',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.mutedForeground,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: disableAnim
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: colors.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: disableAnim
                ? Duration.zero
                : const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: _expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Divider(),
                        const SizedBox(height: 8),
                        for (var i = 0; i < rows.length; i++) ...[
                          if (i > 0)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Divider(),
                            ),
                          rows[i],
                        ],
                        const SizedBox(height: 12),
                        Text(
                          'Data sensitif ditampilkan tersensor. Untuk perubahan data pribadi atau rekening, hubungi tim HR.',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _CleanInfoRow extends StatelessWidget {
  const _CleanInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Row(
      children: [
        Icon(icon, size: 18, color: colors.mutedForeground),
        const SizedBox(width: 10),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.mutedForeground,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}

class _PermissionChip extends StatelessWidget {
  const _PermissionChip({
    required this.label,
    required this.enabled,
  });

  final String label;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bg = enabled ? colors.successBg : colors.muted;
    final fg = enabled ? colors.successFg : colors.mutedForeground;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            enabled ? Icons.check_circle_rounded : Icons.remove_circle_outline,
            size: 14,
            color: fg,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
