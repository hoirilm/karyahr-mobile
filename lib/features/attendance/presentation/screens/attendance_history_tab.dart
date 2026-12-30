import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../data/models/attendance_models.dart';
import '../providers/attendance_controller.dart';
import '../widgets/attendance_status_badge.dart';

/// Tab Riwayat Absensi Bulanan dengan pemilih bulan, ringkasan, dan detail.
class AttendanceHistoryTab extends ConsumerWidget {
  const AttendanceHistoryTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedHistoryMonthProvider);
    final currentMonth = AppFormatters.toMonthParam(DateTime.now());
    final canGoNext = month.compareTo(currentMonth) < 0;
    final historyAsync = ref.watch(attendanceHistoryProvider(month));
    final tz = ref.watch(attendanceTodayProvider).value?.timezone ?? 'Asia/Jakarta';
    final tzAbbr = AppFormatters.timezoneAbbr(tz);
    final theme = Theme.of(context);
    final colors = context.colors;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(attendanceHistoryProvider(month));
        await ref.read(attendanceHistoryProvider(month).future);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 114),
        children: [
          Card(
            shape: const StadiumBorder(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => ref
                        .read(selectedHistoryMonthProvider.notifier)
                        .shiftMonth(-1),
                    tooltip: 'Bulan sebelumnya',
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Text(
                      AppFormatters.monthLabel(month),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  IconButton(
                    onPressed: canGoNext
                        ? () => ref
                            .read(selectedHistoryMonthProvider.notifier)
                            .shiftMonth(1)
                        : null,
                    tooltip: 'Bulan berikutnya',
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          historyAsync.when(
            loading: () => const SkeletonCardList(
              shrinkWrap: true,
              showSummaryCard: true,
              padding: EdgeInsets.zero,
              itemCount: 3,
            ),
            error: (error, _) {
              final message = error is ApiException
                  ? error.message
                  : 'Gagal memuat riwayat absensi.';
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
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
                        onPressed: () =>
                            ref.invalidate(attendanceHistoryProvider(month)),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              );
            },
            data: (history) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HistorySummaryCard(history: history),
                const SizedBox(height: 14),
                if (history.records.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 36,
                        horizontal: 20,
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.event_busy_rounded,
                            size: 36,
                            color: colors.mutedForeground,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Belum ada data absensi di bulan ini.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.mutedForeground,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...history.records.map(
                    (record) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _RecordCard(
                        record: record,
                        tzAbbr: tzAbbr,
                        onTap: () => _showRecordDetail(
                          context,
                          record: record,
                          tzAbbr: tzAbbr,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showRecordDetail(
    BuildContext context, {
    required AttendanceRecord record,
    required String tzAbbr,
  }) {
    final theme = Theme.of(context);
    final colors = context.colors;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                AppFormatters.dateShortWithDay(record.workDate),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  AttendanceStatusBadge(status: record.status),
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
                      AppFormatters.workModeLabel(record.workMode),
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (record.needsReview) const NeedsReviewBadge(),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 12),
              _DetailRow(
                label: 'Clock-In',
                value: record.hasClockedIn
                    ? '${AppFormatters.isoClockTime(record.clockInAt)} $tzAbbr'
                    : '-',
              ),
              if (record.clockInDistanceM != null)
                _DetailRow(
                  label: 'Jarak Clock-In',
                  value: AppFormatters.distanceMeters(record.clockInDistanceM!),
                ),
              _DetailRow(
                label: 'Clock-Out',
                value: record.hasClockedOut
                    ? '${AppFormatters.isoClockTime(record.clockOutAt)} $tzAbbr'
                    : '-',
              ),
              if (record.clockOutDistanceM != null)
                _DetailRow(
                  label: 'Jarak Clock-Out',
                  value:
                      AppFormatters.distanceMeters(record.clockOutDistanceM!),
              ),
              _DetailRow(
                label: 'Durasi Kerja',
                value: record.workMinutes > 0
                    ? AppFormatters.durationMinutes(record.workMinutes)
                    : '-',
              ),
              if (record.lateMinutes > 0)
                _DetailRow(
                  label: 'Terlambat',
                  value: AppFormatters.durationMinutes(record.lateMinutes),
                ),
              if (record.earlyLeaveMinutes > 0)
                _DetailRow(
                  label: 'Pulang Cepat',
                  value:
                      AppFormatters.durationMinutes(record.earlyLeaveMinutes),
                ),
              _DetailRow(
                label: 'Foto Selfie',
                value:
                    'Masuk: ${record.clockInSelfieUrl != null ? 'Ada' : '-'} • Pulang: ${record.clockOutSelfieUrl != null ? 'Ada' : '-'}',
              ),
              if (record.notes != null && record.notes!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colors.muted,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Catatan',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.mutedForeground,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        record.notes!,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HistorySummaryCard extends StatelessWidget {
  const _HistorySummaryCard({required this.history});

  final AttendanceHistoryResponse history;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _SummaryStat(
                    label: 'Hadir',
                    value: '${history.presentCount}',
                    color: colors.successFg,
                    bg: colors.successBg,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SummaryStat(
                    label: 'Terlambat',
                    value: '${history.lateCount}',
                    color: colors.warningFg,
                    bg: colors.warningBg,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SummaryStat(
                    label: 'WFA',
                    value: '${history.wfaCount}',
                    color: colors.infoFg,
                    bg: colors.infoBg,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SummaryStat(
                    label: 'Tinjauan',
                    value: '${history.reviewCount}',
                    color: colors.mutedForeground,
                    bg: colors.muted,
                  ),
                ),
              ],
            ),
            if (history.totalWorkMinutes > 0) ...[
              const SizedBox(height: 10),
              Text(
                'Total jam kerja bulan ini: ${AppFormatters.durationMinutes(history.totalWorkMinutes)}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.mutedForeground,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.label,
    required this.value,
    required this.color,
    required this.bg,
  });

  final String label;
  final String value;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({
    required this.record,
    required this.tzAbbr,
    required this.onTap,
  });

  final AttendanceRecord record;
  final String tzAbbr;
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
                  Expanded(
                    child: Text(
                      AppFormatters.dateShortWithDay(record.workDate),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  AttendanceStatusBadge(status: record.status),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.login_rounded,
                    size: 16,
                    color: colors.successFg,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${AppFormatters.isoClockTime(record.clockInAt)} $tzAbbr',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Icon(
                    Icons.logout_rounded,
                    size: 16,
                    color: colors.mutedForeground,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${AppFormatters.isoClockTime(record.clockOutAt)} $tzAbbr',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const Spacer(),
                  if (record.workMinutes > 0)
                    Text(
                      AppFormatters.durationMinutes(record.workMinutes),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.mutedForeground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
              if (record.needsReview || record.lateMinutes > 0) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (record.needsReview) const NeedsReviewBadge(),
                    if (record.lateMinutes > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: colors.muted,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Terlambat ${AppFormatters.durationMinutes(record.lateMinutes)}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.mutedForeground,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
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
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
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
      padding: const EdgeInsets.symmetric(vertical: 5),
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
