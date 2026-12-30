import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/floating_pill_nav_bar.dart';
import '../../../approvals/presentation/providers/approval_controller.dart';
import '../../../attendance/data/models/attendance_models.dart';
import '../../../attendance/presentation/providers/attendance_controller.dart';
import '../../../attendance/presentation/screens/attendance_history_tab.dart';
import '../../../attendance/presentation/widgets/attendance_status_badge.dart';
import '../../../attendance/presentation/widgets/server_clock_text.dart';
import '../../../auth/data/models/auth_models.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../leaves/presentation/providers/leave_controller.dart';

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

  static const _navItems = [
    FloatingNavItem(
      label: 'Beranda',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
    ),
    FloatingNavItem(
      label: 'Riwayat',
      icon: Icons.history_outlined,
      selectedIcon: Icons.history_rounded,
    ),
    FloatingNavItem(
      label: 'Layanan',
      icon: Icons.grid_view_outlined,
      selectedIcon: Icons.grid_view_rounded,
    ),
    FloatingNavItem(
      label: 'Profil',
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
    ),
  ];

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

    final titles = [
      AppConfig.appName,
      'Riwayat Absensi',
      'Layanan',
      'Profil',
    ];

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: Text(titles[_selectedIndex]),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton.filledTonal(
              style: IconButton.styleFrom(
                backgroundColor: colors.muted,
                foregroundColor: theme.colorScheme.onSurface,
                minimumSize: const Size(40, 40),
              ),
              onPressed: () =>
                  ref.read(themeModeProvider.notifier).toggle(theme.brightness),
              tooltip: isDark ? 'Gunakan mode terang' : 'Gunakan mode gelap',
              icon: Icon(
                isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                size: 20,
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _DashboardTab(
            user: user,
            onOpenHistory: () => setState(() => _selectedIndex = 1),
          ),
          const AttendanceHistoryTab(),
          _ServicesTab(
            hasEmployee: user.employee != null,
            canApproveTeam: user.permissions.approveTeam,
          ),
          _ProfileTab(user: user),
        ],
      ),
      bottomNavigationBar: FloatingPillNavBar(
        selectedIndex: _selectedIndex,
        onSelected: (index) => setState(() => _selectedIndex = index),
        items: _navItems,
      ),
    );
  }
}

class _DashboardTab extends ConsumerWidget {
  const _DashboardTab({
    required this.user,
    required this.onOpenHistory,
  });

  final AuthUser user;
  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final emp = user.employee;
    final branch = emp?.branch;
    final firstName = user.displayName.split(' ').first;
    final currentMonth = AppFormatters.toMonthParam(DateTime.now());

    final todayAsync = emp != null ? ref.watch(attendanceTodayProvider) : null;
    final leavesAsync = emp != null ? ref.watch(leavesOverviewProvider) : null;
    final historyAsync =
        emp != null ? ref.watch(attendanceHistoryProvider(currentMonth)) : null;
    final approvalsAsync =
        user.permissions.approveTeam ? ref.watch(approvalsQueueProvider) : null;

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(authControllerProvider.notifier).refreshMe();
        if (emp != null) {
          ref.invalidate(leavesOverviewProvider);
          ref.invalidate(attendanceHistoryProvider(currentMonth));
          await ref.read(attendanceTodayProvider.notifier).refresh();
        }
        if (user.permissions.approveTeam) {
          ref.invalidate(approvalsQueueProvider);
        }
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 114),
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [theme.colorScheme.primary, colors.ring],
                  ),
                ),
                child: CircleAvatar(
                  radius: 23,
                  backgroundColor: colors.card,
                  child: CircleAvatar(
                    radius: 21,
                    backgroundColor: colors.accent,
                    foregroundColor: colors.accentForeground,
                    child: Text(
                      AppFormatters.initials(user.displayName),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: colors.accentForeground,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Halo, $firstName',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        fontSize: 22,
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
              onTap: () => context.push(AppRoutes.approvals),
            ),
          ],
          if (emp != null) ...[
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                'Ringkasan Saya',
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
                  child: _KpiSummaryCard(
                    icon: Icons.beach_access_outlined,
                    tintBg: colors.accent,
                    tintFg: colors.accentForeground,
                    label: 'Sisa Cuti',
                    value: leavesAsync?.whenOrNull(
                          data: (data) => data.balance != null
                              ? AppFormatters.daysLabel(
                                  data.balance!.remainingDays,
                                )
                              : '—',
                        ) ??
                        '—',
                    sublabel: leavesAsync?.whenOrNull(
                          data: (data) => data.balance != null
                              ? 'Terpakai ${AppFormatters.daysLabel(data.balance!.usedDays)}'
                              : 'Tahun ini',
                        ) ??
                        'Ketuk untuk lihat',
                    onTap: () => context.push(AppRoutes.leaves),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _KpiSummaryCard(
                    icon: Icons.calendar_month_outlined,
                    tintBg: colors.infoBg,
                    tintFg: colors.infoFg,
                    label: 'Bulan Ini',
                    value: historyAsync?.whenOrNull(
                          data: (h) => '${h.presentCount + h.wfaCount + h.lateCount} hr',
                        ) ??
                        '—',
                    sublabel: historyAsync?.whenOrNull(
                          data: (h) => h.lateCount > 0
                              ? '${h.lateCount} terlambat'
                              : h.wfaCount > 0
                                  ? '${h.wfaCount} WFA'
                                  : 'Tepat waktu',
                        ) ??
                        AppFormatters.monthLabel(currentMonth),
                    onTap: onOpenHistory,
                  ),
                ),
              ],
            ),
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
                  child: _QuickSubmitPill(
                    label: 'Cuti',
                    icon: Icons.add_rounded,
                    onTap: () => context.push(AppRoutes.leaveNew),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickSubmitPill(
                    label: 'Lembur',
                    icon: Icons.add_rounded,
                    onTap: () => context.push(AppRoutes.overtimeNew),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickSubmitPill(
                    label: 'Klaim',
                    icon: Icons.add_rounded,
                    onTap: () => context.push(AppRoutes.reimbursementNew),
                  ),
                ),
              ],
            ),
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
      height: 240,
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
      alignment: Alignment.center,
      child: const CircularProgressIndicator(color: Colors.white),
    );
  }
}

class _TodayHeroCard extends StatelessWidget {
  const _TodayHeroCard({
    required this.today,
    required this.onClockIn,
    required this.onClockOut,
  });

  final AttendanceTodayResponse today;
  final VoidCallback onClockIn;
  final VoidCallback onClockOut;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final record = today.record;
    final schedule = today.schedule;
    final tzAbbr = AppFormatters.timezoneAbbr(today.timezone);

    final hasIn = record?.hasClockedIn ?? false;
    final hasOut = record?.hasClockedOut ?? false;

    final heroFg = Colors.white;
    final heroSubtle = Colors.white.withValues(alpha: 0.78);
    final glassTileBg = Colors.white.withValues(alpha: isDark ? 0.10 : 0.15);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF164D4B), Color(0xFF112E36)]
              : const [Color(0xFF008778), Color(0xFF005A50)],
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? const Color(0xFF0B2327) : const Color(0xFF00695C))
                .withValues(alpha: 0.30),
            blurRadius: 24,
            spreadRadius: -4,
            offset: const Offset(0, 12),
          ),
        ],
      ),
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
                    fontSize: 30,
                    letterSpacing: -0.8,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  dateStyle: theme.textTheme.bodySmall?.copyWith(
                    color: heroSubtle,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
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
                  ),
                  child: Text(
                    'Belum Absen',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: heroFg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          if (schedule != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.schedule_rounded, size: 14, color: heroSubtle),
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
          ],
          if (record?.needsReview == true) ...[
            const SizedBox(height: 10),
            const Align(
              alignment: Alignment.centerLeft,
              child: NeedsReviewBadge(),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _GlassTimeTile(
                  bg: glassTileBg,
                  label: 'Clock-In',
                  time: hasIn
                      ? '${AppFormatters.isoClockTime(record!.clockInAt)} $tzAbbr'
                      : '--:--',
                  sublabel: hasIn
                      ? [
                          AppFormatters.workModeLabel(record!.workMode),
                          if (record.clockInDistanceM != null)
                            AppFormatters.distanceMeters(
                              record.clockInDistanceM!,
                            ),
                        ].join(' • ')
                      : 'Belum tercatat',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _GlassTimeTile(
                  bg: glassTileBg,
                  label: 'Clock-Out',
                  time: hasOut
                      ? '${AppFormatters.isoClockTime(record!.clockOutAt)} $tzAbbr'
                      : '--:--',
                  sublabel: hasOut
                      ? (record!.workMinutes > 0
                          ? 'Kerja ${AppFormatters.durationMinutes(record.workMinutes)}'
                          : 'Tercatat')
                      : 'Belum tercatat',
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (!hasIn)
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF005A50),
                minimumSize: const Size.fromHeight(52),
                shape: const StadiumBorder(),
              ),
              onPressed: onClockIn,
              icon: const Icon(Icons.login_rounded, size: 20),
              label: const Text('Clock-In Sekarang'),
            )
          else if (!hasOut)
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFD3F1EC),
                foregroundColor: const Color(0xFF003B34),
                minimumSize: const Size.fromHeight(52),
                shape: const StadiumBorder(),
              ),
              onPressed: onClockOut,
              icon: const Icon(Icons.logout_rounded, size: 20),
              label: const Text('Clock-Out Sekarang'),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_rounded, size: 18, color: Colors.white),
                  SizedBox(width: 8),
                  Text(
                    'Absensi hari ini sudah lengkap',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _GlassTimeTile extends StatelessWidget {
  const _GlassTimeTile({
    required this.bg,
    required this.label,
    required this.time,
    required this.sublabel,
  });

  final Color bg;
  final String label;
  final String time;
  final String sublabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.78),
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            time,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sublabel,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.74),
              fontSize: 11,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _KpiSummaryCard extends StatelessWidget {
  const _KpiSummaryCard({
    required this.icon,
    required this.tintBg,
    required this.tintFg,
    required this.label,
    required this.value,
    required this.sublabel,
    required this.onTap,
  });

  final IconData icon;
  final Color tintBg;
  final Color tintFg;
  final String label;
  final String value;
  final String sublabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: tintBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, size: 18, color: tintFg),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: colors.mutedForeground,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.mutedForeground,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                sublabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.mutedForeground,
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

class _QuickSubmitPill extends StatelessWidget {
  const _QuickSubmitPill({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Material(
      color: colors.card,
      borderRadius: BorderRadius.circular(999),
      elevation: theme.brightness == Brightness.dark ? 0 : 1,
      shadowColor: Colors.black.withValues(alpha: 0.08),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: theme.colorScheme.primary),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ApprovalBannerCard extends StatelessWidget {
  const _ApprovalBannerCard({
    required this.pendingCount,
    required this.onTap,
  });

  final int? pendingCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final hasPending = pendingCount != null && pendingCount! > 0;

    return Card(
      color: colors.accent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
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
                          ? 'Tinjau antrean cuti, lembur & klaim tim.'
                          : hasPending
                              ? '$pendingCount pengajuan menunggu keputusan Anda.'
                              : 'Semua pengajuan tim sudah ditinjau.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.accentForeground.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              if (hasPending) ...[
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

/// Tab **Layanan** — satu-satunya hub lengkap untuk seluruh fitur ESS, MSS,
/// dan finansial pribadi. Tidak menduplikasi menu di Beranda.
class _ServicesTab extends ConsumerWidget {
  const _ServicesTab({
    required this.hasEmployee,
    required this.canApproveTeam,
  });

  final bool hasEmployee;
  final bool canApproveTeam;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final approvalsAsync =
        canApproveTeam ? ref.watch(approvalsQueueProvider) : null;

    if (!hasEmployee && !canApproveTeam) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Akun ini belum terhubung ke profil karyawan sehingga layanan ESS belum tersedia.',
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 114),
      children: [
        if (canApproveTeam) ...[
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              'Manajemen Tim',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.mutedForeground,
              ),
            ),
          ),
          _ApprovalBannerCard(
            pendingCount: approvalsAsync?.value?.totalCount,
            onTap: () => context.push(AppRoutes.approvals),
          ),
          const SizedBox(height: 22),
        ],
        if (hasEmployee) ...[
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              'Pengajuan & Waktu',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.mutedForeground,
              ),
            ),
          ),
          Card(
            child: Column(
              children: [
                _ServiceListRow(
                  icon: Icons.event_available_rounded,
                  tintBg: colors.accent,
                  tintFg: colors.accentForeground,
                  title: 'Cuti & Izin',
                  subtitle: 'Saldo cuti, delegasi & lampiran',
                  onOpenList: () => context.push(AppRoutes.leaves),
                  onCreateNew: () => context.push(AppRoutes.leaveNew),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18),
                  child: Divider(),
                ),
                _ServiceListRow(
                  icon: Icons.more_time_rounded,
                  tintBg: colors.infoBg,
                  tintFg: colors.infoFg,
                  title: 'Lembur',
                  subtitle: 'Ajukan jam lembur & status persetujuan',
                  onOpenList: () => context.push(AppRoutes.overtimes),
                  onCreateNew: () => context.push(AppRoutes.overtimeNew),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18),
                  child: Divider(),
                ),
                _ServiceListRow(
                  icon: Icons.receipt_long_rounded,
                  tintBg: colors.warningBg,
                  tintFg: colors.warningFg,
                  title: 'Reimbursement',
                  subtitle: 'Plafon kategori & bukti struk',
                  onOpenList: () => context.push(AppRoutes.reimbursements),
                  onCreateNew: () => context.push(AppRoutes.reimbursementNew),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              'Finansial Pribadi',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.mutedForeground,
              ),
            ),
          ),
          Card(
            child: Column(
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 6,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.successBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.payments_outlined,
                      color: colors.successFg,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'Slip Gaji',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle:
                      const Text('Akses owner-only dengan sensor nominal'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppRoutes.payslips),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18),
                  child: Divider(),
                ),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 6,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.vertical(bottom: Radius.circular(24)),
                  ),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.muted,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_outlined,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'Kasbon & Pinjaman',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle:
                      const Text('Ajukan kasbon & pantau jadwal cicilan'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppRoutes.loans),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ServiceListRow extends StatelessWidget {
  const _ServiceListRow({
    required this.icon,
    required this.tintBg,
    required this.tintFg,
    required this.title,
    required this.subtitle,
    required this.onOpenList,
    required this.onCreateNew,
  });

  final IconData icon;
  final Color tintBg;
  final Color tintFg;
  final String title;
  final String subtitle;
  final VoidCallback onOpenList;
  final VoidCallback onCreateNew;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return InkWell(
      onTap: onOpenList,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: tintBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: tintFg, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              style: FilledButton.styleFrom(
                minimumSize: const Size(44, 36),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                backgroundColor: colors.muted,
                foregroundColor: theme.colorScheme.primary,
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: onCreateNew,
              child: const Text('+ Ajukan'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileTab extends ConsumerStatefulWidget {
  const _ProfileTab({required this.user});

  final AuthUser user;

  @override
  ConsumerState<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends ConsumerState<_ProfileTab> {
  bool _isLoggingOut = false;

  Future<void> _confirmLogout({required bool allDevices}) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          allDevices ? 'Keluar dari Semua Perangkat?' : 'Keluar dari KaryaHR?',
        ),
        content: Text(
          allDevices
              ? 'Semua sesi aktif Anda di perangkat lain akan langsung dicabut dan perlu login ulang.'
              : 'Sesi Anda pada perangkat ini akan diakhiri.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(96, 44),
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(allDevices ? 'Cabut Semua' : 'Keluar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isLoggingOut = true);
    try {
      if (allDevices) {
        await ref.read(authControllerProvider.notifier).logoutAll();
      } else {
        await ref.read(authControllerProvider.notifier).logout();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final emp = user.employee;
    final branch = emp?.branch;
    final theme = Theme.of(context);
    final colors = context.colors;
    final themeMode = ref.watch(themeModeProvider);

    return RefreshIndicator(
      onRefresh: () => ref.read(authControllerProvider.notifier).refreshMe(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 114),
        children: [
          Column(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [theme.colorScheme.primary, colors.ring],
                  ),
                ),
                child: CircleAvatar(
                  radius: 38,
                  backgroundColor: colors.card,
                  child: CircleAvatar(
                    radius: 34,
                    backgroundColor: colors.accent,
                    foregroundColor: colors.accentForeground,
                    child: Text(
                      AppFormatters.initials(user.displayName),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: colors.accentForeground,
                      ),
                    ),
                  ),
                ),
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
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: colors.accent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  user.primaryRoleName,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.accentForeground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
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
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Divider(),
                        ),
                        _CleanInfoRow(
                          icon: Icons.laptop_mac_rounded,
                          label: 'Mode Kerja',
                          value: AppFormatters.workModeLabel(emp.workMode),
                        ),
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
                            value: branch.timezone,
                          ),
                        ],
                      ],
                    ),
            ),
          ),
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
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'Tampilan',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.mutedForeground,
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text('Sistem'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text('Terang'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text('Gelap'),
                    ),
                  ],
                  selected: {themeMode},
                  onSelectionChanged: (selection) => ref
                      .read(themeModeProvider.notifier)
                      .setMode(selection.first),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'Keamanan Sesi',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.mutedForeground,
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Token Sanctum disimpan terenkripsi pada perangkat ini (Keystore/Keychain).',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: _isLoggingOut
                        ? null
                        : () => _confirmLogout(allDevices: false),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Keluar dari Perangkat Ini'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                      side: BorderSide(
                        color: theme.colorScheme.error.withValues(alpha: 0.4),
                      ),
                    ),
                    onPressed: _isLoggingOut
                        ? null
                        : () => _confirmLogout(allDevices: true),
                    icon: const Icon(Icons.phonelink_erase_rounded),
                    label: const Text('Keluar dari Semua Perangkat'),
                  ),
                ],
              ),
            ),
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
