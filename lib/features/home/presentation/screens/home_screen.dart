import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../core/utils/formatters.dart';
import '../../../attendance/data/models/attendance_models.dart';
import '../../../attendance/presentation/providers/attendance_controller.dart';
import '../../../attendance/presentation/screens/attendance_history_tab.dart';
import '../../../attendance/presentation/widgets/attendance_status_badge.dart';
import '../../../attendance/presentation/widgets/server_clock_text.dart';
import '../../../auth/data/models/auth_models.dart';
import '../../../auth/presentation/providers/auth_controller.dart';

/// Shell utama Fase 2 dengan 3 tab: **Beranda** (status hari ini & Clock-In/Out),
/// **Riwayat** (bulanan), dan **Profil** (cabang, hak akses, tema, keamanan sesi).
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
    final isDark = theme.brightness == Brightness.dark;

    if (user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final titles = [
      AppConfig.appName,
      'Pengajuan',
      'Riwayat Absensi',
      'Profil',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_selectedIndex]),
        actions: [
          IconButton(
            onPressed: () =>
                ref.read(themeModeProvider.notifier).toggle(theme.brightness),
            tooltip: isDark ? 'Gunakan mode terang' : 'Gunakan mode gelap',
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _DashboardTab(
            user: user,
            onOpenHistory: () => setState(() => _selectedIndex = 2),
          ),
          _RequestsTab(
            hasEmployee: user.employee != null,
            canApproveTeam: user.permissions.approveTeam,
          ),
          const AttendanceHistoryTab(),
          _ProfileTab(user: user),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment_rounded),
            label: 'Pengajuan',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'Riwayat',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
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
    final todayAsync = emp != null ? ref.watch(attendanceTodayProvider) : null;

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(authControllerProvider.notifier).refreshMe();
        if (emp != null) {
          await ref.read(attendanceTodayProvider.notifier).refresh();
        }
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: colors.accent,
                foregroundColor: colors.accentForeground,
                child: Text(
                  AppFormatters.initials(user.displayName),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.accentForeground,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Halo, $firstName',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      emp != null
                          ? [
                              if (emp.jobPosition != null) emp.jobPosition!,
                              if (branch != null) branch.name,
                            ].join(' • ')
                          : user.primaryRoleName,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.mutedForeground,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (emp == null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(
                      Icons.badge_outlined,
                      size: 36,
                      color: colors.mutedForeground,
                    ),
                    const SizedBox(height: 10),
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
              loading: () => const Card(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
              error: (error, _) {
                final message = error is ApiException
                    ? error.message
                    : 'Gagal memuat status absensi hari ini.';
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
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
              data: (today) => _TodayAttendanceCard(
                today: today,
                onClockIn: () => context.push('${AppRoutes.attendanceClock}?mode=in'),
                onClockOut: () => context.push('${AppRoutes.attendanceClock}?mode=out'),
              ),
            ),
          if (emp != null) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _QuickActionTile(
                    icon: Icons.event_available_rounded,
                    label: 'Cuti & Izin',
                    onTap: () => context.push(AppRoutes.leaves),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickActionTile(
                    icon: Icons.more_time_rounded,
                    label: 'Lembur',
                    onTap: () => context.push(AppRoutes.overtimes),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickActionTile(
                    icon: Icons.receipt_long_rounded,
                    label: 'Reimburse',
                    onTap: () => context.push(AppRoutes.reimbursements),
                  ),
                ),
              ],
            ),
          ],
          if (branch != null) ...[
            const SizedBox(height: 14),
            _SectionCard(
              title: 'Aturan Absensi Cabang',
              icon: Icons.location_on_outlined,
              trailing: TextButton(
                onPressed: onOpenHistory,
                child: const Text('Lihat Riwayat'),
              ),
              child: Column(
                children: [
                  _InfoRow(
                    label: 'Cabang',
                    value: '${branch.code} — ${branch.name}',
                  ),
                  _InfoRow(
                    label: 'Radius Geofence',
                    value: '${branch.geofenceRadiusM} meter',
                  ),
                  _InfoRow(
                    label: 'Selfie WFO',
                    value: branch.requireSelfieWfo ? 'Wajib' : 'Opsional',
                  ),
                  _InfoRow(
                    label: 'Selfie WFA',
                    value: branch.requireSelfieWfa ? 'Wajib' : 'Opsional',
                  ),
                ],
              ),
            ),
          ],
          if (user.permissions.approveTeam) ...[
            const SizedBox(height: 14),
            Card(
              color: colors.accent,
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: Icon(
                  Icons.fact_check_outlined,
                  color: colors.accentForeground,
                ),
                title: Text(
                  'Persetujuan Tim',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.accentForeground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  'Tinjau antrean cuti, lembur, dan reimbursement.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.accentForeground,
                  ),
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: colors.accentForeground,
                ),
                onTap: () => context.push(AppRoutes.approvals),
              ),
            ),
          ],
          if (emp != null) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _QuickActionTile(
                    icon: Icons.payments_outlined,
                    label: 'Slip Gaji',
                    onTap: () => context.push(AppRoutes.payslips),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickActionTile(
                    icon: Icons.account_balance_wallet_outlined,
                    label: 'Kasbon',
                    onTap: () => context.push(AppRoutes.loans),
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

class _TodayAttendanceCard extends StatelessWidget {
  const _TodayAttendanceCard({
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
    final colors = context.colors;
    final record = today.record;
    final schedule = today.schedule;
    final tzAbbr = AppFormatters.timezoneAbbr(today.timezone);

    final hasIn = record?.hasClockedIn ?? false;
    final hasOut = record?.hasClockedOut ?? false;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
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
                  ),
                ),
                if (record != null)
                  AttendanceStatusBadge(status: record.status)
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.muted,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Belum Absen',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.mutedForeground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            if (schedule != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 15,
                    color: colors.mutedForeground,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${schedule.name} • ${schedule.startTime}–${schedule.endTime} $tzAbbr'
                      '${schedule.lateGraceMinutes > 0 ? ' (toleransi ${schedule.lateGraceMinutes} mnt)' : ''}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.mutedForeground,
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
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _TimeBox(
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
                    highlight: hasIn,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _TimeBox(
                    label: 'Clock-Out',
                    time: hasOut
                        ? '${AppFormatters.isoClockTime(record!.clockOutAt)} $tzAbbr'
                        : '--:--',
                    sublabel: hasOut
                        ? (record!.workMinutes > 0
                            ? 'Kerja ${AppFormatters.durationMinutes(record.workMinutes)}'
                            : 'Tercatat')
                        : 'Belum tercatat',
                    highlight: hasOut,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (!hasIn)
              FilledButton.icon(
                onPressed: onClockIn,
                icon: const Icon(Icons.login_rounded),
                label: const Text('Clock-In Sekarang'),
              )
            else if (!hasOut)
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: colors.accent,
                  foregroundColor: colors.accentForeground,
                ),
                onPressed: onClockOut,
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Clock-Out Sekarang'),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: colors.successBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: colors.successFg,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Absensi hari ini sudah lengkap',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.successFg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TimeBox extends StatelessWidget {
  const _TimeBox({
    required this.label,
    required this.time,
    required this.sublabel,
    required this.highlight,
  });

  final String label;
  final String time;
  final String sublabel;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highlight ? colors.accent.withValues(alpha: 0.45) : colors.muted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlight
              ? theme.colorScheme.primary.withValues(alpha: 0.35)
              : colors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.mutedForeground,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            time,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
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
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.accent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: colors.accentForeground,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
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

class _RequestsTab extends StatelessWidget {
  const _RequestsTab({
    required this.hasEmployee,
    required this.canApproveTeam,
  });

  final bool hasEmployee;
  final bool canApproveTeam;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    if (!hasEmployee && !canApproveTeam) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Akun ini belum terhubung ke profil karyawan sehingga pengajuan ESS belum tersedia.',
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
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        if (canApproveTeam) ...[
          Card(
            color: colors.accent,
            child: ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              leading: Icon(
                Icons.fact_check_outlined,
                color: colors.accentForeground,
              ),
              title: Text(
                'Persetujuan Tim (MSS)',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: colors.accentForeground,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                'Setujui atau tolak pengajuan cuti, lembur, dan reimbursement.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.accentForeground,
                ),
              ),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: colors.accentForeground,
              ),
              onTap: () => context.push(AppRoutes.approvals),
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (hasEmployee) ...[
          _EssMenuCard(
            icon: Icons.event_available_rounded,
            title: 'Cuti & Izin',
            subtitle:
                'Cek saldo cuti tahunan, ajukan cuti atau izin sakit dengan delegasi & lampiran.',
            onOpenList: () => context.push(AppRoutes.leaves),
            onCreateNew: () => context.push(AppRoutes.leaveNew),
          ),
          const SizedBox(height: 12),
          _EssMenuCard(
            icon: Icons.more_time_rounded,
            title: 'Lembur',
            subtitle:
                'Ajukan jam lembur kerja dan pantau status persetujuan atasan/HR.',
            onOpenList: () => context.push(AppRoutes.overtimes),
            onCreateNew: () => context.push(AppRoutes.overtimeNew),
          ),
          const SizedBox(height: 12),
          _EssMenuCard(
            icon: Icons.receipt_long_rounded,
            title: 'Reimbursement',
            subtitle:
                'Lihat plafon bulanan/tahunan, ajukan klaim biaya, dan unggah bukti struk.',
            onOpenList: () => context.push(AppRoutes.reimbursements),
            onCreateNew: () => context.push(AppRoutes.reimbursementNew),
          ),
          const SizedBox(height: 18),
          Text(
            'Finansial Pribadi',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.payments_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text(
                    'Slip Gaji',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Akses owner-only dengan sensor nominal'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppRoutes.payslips),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.account_balance_wallet_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text(
                    'Kasbon & Pinjaman',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Ajukan kasbon & pantau jadwal cicilan'),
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

class _EssMenuCard extends StatelessWidget {
  const _EssMenuCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onOpenList,
    required this.onCreateNew,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onOpenList;
  final VoidCallback onCreateNew;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onOpenList,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.accent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: colors.accentForeground),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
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
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                      onPressed: onOpenList,
                      child: const Text('Lihat Daftar'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                      onPressed: onCreateNew,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Ajukan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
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
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: colors.accent,
                    foregroundColor: colors.accentForeground,
                    child: Text(
                      AppFormatters.initials(user.displayName),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.accentForeground,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.displayName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user.email,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.mutedForeground,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colors.accent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            user.primaryRoleName,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.accentForeground,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: 'Informasi Karyawan',
            icon: Icons.apartment_rounded,
            child: emp == null
                ? Text(
                    'Akun ini belum terhubung ke data karyawan.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.mutedForeground,
                    ),
                  )
                : Column(
                    children: [
                      _InfoRow(
                        label: 'NIP',
                        value: emp.nip.isEmpty ? '-' : emp.nip,
                      ),
                      _InfoRow(
                        label: 'Jabatan',
                        value: emp.jobPosition ?? '-',
                      ),
                      _InfoRow(
                        label: 'Departemen',
                        value: emp.department ?? '-',
                      ),
                      _InfoRow(
                        label: 'Mode Kerja',
                        value: AppFormatters.workModeLabel(emp.workMode),
                      ),
                      if (branch != null) ...[
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Divider(),
                        ),
                        _InfoRow(
                          label: 'Cabang',
                          value: '${branch.code} — ${branch.name}',
                        ),
                        _InfoRow(
                          label: 'Zona Waktu',
                          value: branch.timezone,
                        ),
                      ],
                    ],
                  ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: 'Hak Akses Akun',
            icon: Icons.verified_user_outlined,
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
          const SizedBox(height: 14),
          _SectionCard(
            title: 'Tampilan',
            icon: Icons.palette_outlined,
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
          const SizedBox(height: 14),
          _SectionCard(
            title: 'Keamanan Sesi',
            icon: Icons.security_rounded,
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
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.mutedForeground,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
