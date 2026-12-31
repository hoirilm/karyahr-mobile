import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_refresh_indicator.dart';
import '../../../../core/widgets/approval_timeline.dart';
import '../../../../core/widgets/confirm_bottom_sheet.dart';
import '../../../../core/widgets/request_status_badge.dart';
import '../../../../core/widgets/secure_attachment_preview.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../../../core/widgets/status_filter_bar.dart';
import '../../data/leave_repository.dart';
import '../../data/models/leave_models.dart';
import '../providers/leave_controller.dart';

class LeavesScreen extends ConsumerStatefulWidget {
  const LeavesScreen({super.key});

  @override
  ConsumerState<LeavesScreen> createState() => _LeavesScreenState();
}

class _LeavesScreenState extends ConsumerState<LeavesScreen> {
  String _statusFilter = 'all';

  bool _matchesFilter(String status) {
    return switch (_statusFilter) {
      'pending' => status == 'pending_manager' || status == 'pending_hr',
      'approved' => status == 'approved',
      'rejected' => status == 'rejected',
      'cancelled' => status == 'cancelled',
      _ => true,
    };
  }

  Future<void> _confirmCancel(
    BuildContext context,
    LeaveRequestItem item,
  ) async {
    final confirmed = await showConfirmBottomSheet(
      context,
      title: 'Batalkan Pengajuan?',
      message:
          'Pengajuan ${item.leaveTypeName} (${AppFormatters.dateShortWithDay(item.startDate)}) akan dibatalkan.',
      confirmLabel: 'Batalkan',
      cancelLabel: 'Kembali',
    );
    if (!confirmed || !context.mounted) return;

    try {
      final msg = await ref.read(leaveRepositoryProvider).cancelLeave(item.id);
      ref.invalidate(leavesOverviewProvider);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final overviewAsync = ref.watch(leavesOverviewProvider);
    final theme = Theme.of(context);
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text('Cuti & Izin')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.leaveNew),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Ajukan'),
      ),
      body: overviewAsync.when(
        loading: () => const SkeletonCardList(showSummaryCard: true),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 36,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: 10),
                Text(
                  error is ApiException
                      ? error.message
                      : 'Gagal memuat data cuti & izin.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () => ref.invalidate(leavesOverviewProvider),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (overview) => AppRefreshIndicator(
          onRefresh: () async {
            ref.invalidate(leavesOverviewProvider);
            await ref.read(leavesOverviewProvider.future);
          },
          child: ListView(
            physics: appRefreshPhysics,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              if (overview.balance != null) ...[
                _BalanceCard(balance: overview.balance!),
                const SizedBox(height: 16),
              ],
              Text(
                'Riwayat Pengajuan',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              if (overview.requests.isNotEmpty) ...[
                StatusFilterBar(
                  selected: _statusFilter,
                  onSelected: (v) => setState(() => _statusFilter = v),
                  options: [
                    (
                      value: 'all',
                      label: 'Semua',
                      count: overview.requests.length,
                    ),
                    (
                      value: 'pending',
                      label: 'Menunggu',
                      count: overview.requests
                          .where(
                            (e) =>
                                e.status == 'pending_manager' ||
                                e.status == 'pending_hr',
                          )
                          .length,
                    ),
                    (
                      value: 'approved',
                      label: 'Disetujui',
                      count: overview.requests
                          .where((e) => e.status == 'approved')
                          .length,
                    ),
                    (
                      value: 'rejected',
                      label: 'Ditolak',
                      count: overview.requests
                          .where((e) => e.status == 'rejected')
                          .length,
                    ),
                    (
                      value: 'cancelled',
                      label: 'Batal',
                      count: overview.requests
                          .where((e) => e.status == 'cancelled')
                          .length,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              Builder(
                builder: (_) {
                  final filtered = overview.requests
                      .where((e) => _matchesFilter(e.status))
                      .toList();
                  if (filtered.isEmpty) {
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 32,
                          horizontal: 20,
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.event_note_outlined,
                              size: 36,
                              color: colors.mutedForeground,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              overview.requests.isEmpty
                                  ? 'Belum ada pengajuan cuti atau izin.'
                                  : 'Tidak ada pengajuan dengan status ini.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.mutedForeground,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return Column(
                    children: filtered
                        .map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _LeaveRequestCard(
                              item: item,
                              onViewAttachment: item.hasAttachment
                                  ? () => showSecureAttachmentSheet(
                                        context,
                                        ref,
                                        title: 'Lampiran Cuti / Izin',
                                        subtitle:
                                            '${item.leaveTypeName} • ${AppFormatters.dateShortWithDay(item.startDate)}',
                                        attachmentId: item.attachmentId,
                                        mimeType: item.attachmentMime,
                                        fileName: item.attachmentName,
                                      )
                                  : null,
                              onCancel: item.canCancel
                                  ? () => _confirmCancel(context, item)
                                  : null,
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance});

  final LeaveBalance balance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final total = balance.totalAvailable;
    final ratio = total > 0 ? (balance.remainingDays / total).clamp(0.0, 1.0) : 0.0;

    return Card(
      color: colors.accent,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${balance.leaveType} ${balance.year}',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.accentForeground,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  balance.remainingDays == balance.remainingDays.roundToDouble()
                      ? balance.remainingDays.round().toString()
                      : balance.remainingDays.toStringAsFixed(1),
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: colors.accentForeground,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    'hari tersisa',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.accentForeground,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 8,
                backgroundColor: colors.accentForeground.withValues(alpha: 0.16),
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Kuota ${AppFormatters.daysLabel(balance.quotaDays)}'
              '${balance.carryOver > 0 ? ' + carry-over ${AppFormatters.daysLabel(balance.carryOver)}' : ''}'
              ' • Terpakai ${AppFormatters.daysLabel(balance.usedDays)}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.accentForeground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeaveRequestCard extends StatelessWidget {
  const _LeaveRequestCard({
    required this.item,
    this.onViewAttachment,
    this.onCancel,
  });

  final LeaveRequestItem item;
  final VoidCallback? onViewAttachment;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    final dateRange = item.startDate == item.endDate
        ? AppFormatters.dateShortWithDay(item.startDate)
        : '${AppFormatters.dateShortWithDay(item.startDate)} – ${AppFormatters.dateShortWithDay(item.endDate)}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.leaveTypeName,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                RequestStatusBadge(status: item.status),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '$dateRange • ${AppFormatters.daysLabel(item.daysCount)}',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              item.reason,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.mutedForeground,
              ),
            ),
            if (item.delegateName != null) ...[
              const SizedBox(height: 6),
              Text(
                'Delegasi: ${item.delegateName}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.mutedForeground,
                ),
              ),
            ],
            if (item.hasAttachment) ...[
              const SizedBox(height: 8),
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: onViewAttachment,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: colors.accent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item.isImageAttachment
                            ? Icons.attach_file_rounded
                            : Icons.picture_as_pdf_outlined,
                        size: 14,
                        color: colors.accentForeground,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        item.isImageAttachment
                            ? 'Lihat lampiran'
                            : 'Lampiran PDF',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.accentForeground,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 14,
                        color: colors.accentForeground,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (item.decisionNote != null) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.muted,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Catatan: ${item.decisionNote}',
                  style: theme.textTheme.labelSmall,
                ),
              ),
            ],
            const SizedBox(height: 12),
            ApprovalTimeline(
              status: item.status,
              finalStageLabel: 'HR',
              expectedManagerName: item.expectedManagerName,
              managerApproverName: item.managerApproverName,
              finalApproverName: item.hrApproverName,
            ),
            if (onCancel != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                  ),
                  onPressed: onCancel,
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: const Text('Batalkan'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
