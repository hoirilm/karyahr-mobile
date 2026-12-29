import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/request_status_badge.dart';
import '../../data/approval_repository.dart';
import '../../data/models/approval_models.dart';
import '../providers/approval_controller.dart';

/// Layar Persetujuan Tim (MSS) untuk Cuti, Lembur, dan Reimbursement.
class ApprovalsScreen extends ConsumerWidget {
  const ApprovalsScreen({super.key});

  Future<void> _openDecisionSheet(
    BuildContext context,
    WidgetRef ref, {
    required String title,
    required String subtitle,
    required String decision,
    required bool showPayoutOption,
    required Future<String> Function(String? note, String? payoutMethod) onSubmit,
  }) async {
    final noteController = TextEditingController();
    String payoutMethod = 'separate';
    final isApprove = decision == 'approve';

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final theme = Theme.of(context);
          final bottomInset = MediaQuery.of(context).viewInsets.bottom;

          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + bottomInset),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isApprove ? 'Setujui $title' : 'Tolak $title',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: context.colors.mutedForeground,
                    ),
                  ),
                  if (showPayoutOption && isApprove) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Metode Pencairan',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'separate',
                          label: Text('Transfer Terpisah'),
                        ),
                        ButtonSegment(
                          value: 'payroll',
                          label: Text('Gabung Gaji'),
                        ),
                      ],
                      selected: {payoutMethod},
                      onSelectionChanged: (selection) => setModalState(
                        () => payoutMethod = selection.first,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    'Catatan Keputusan (Opsional)',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: noteController,
                    maxLines: 2,
                    maxLength: 500,
                    decoration: InputDecoration(
                      hintText: isApprove
                          ? 'Contoh: Disetujui, silakan koordinasi delegasi.'
                          : 'Contoh: Mohon lengkapi bukti atau ubah tanggal.',
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    style: isApprove
                        ? null
                        : FilledButton.styleFrom(
                            backgroundColor: theme.colorScheme.error,
                            foregroundColor: theme.colorScheme.onError,
                          ),
                    onPressed: () => Navigator.of(context).pop(true),
                    child: Text(isApprove ? 'Ya, Setujui' : 'Ya, Tolak'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    final noteText = noteController.text.trim();
    noteController.dispose();

    if (confirmed != true || !context.mounted) return;

    try {
      final msg = await onSubmit(
        noteText.isEmpty ? null : noteText,
        (showPayoutOption && isApprove) ? payoutMethod : null,
      );
      ref.invalidate(approvalsQueueProvider);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queueAsync = ref.watch(approvalsQueueProvider);
    final theme = Theme.of(context);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Persetujuan Tim'),
          bottom: queueAsync.maybeWhen(
            data: (q) => TabBar(
              tabs: [
                Tab(text: 'Cuti (${q.leaves.length})'),
                Tab(text: 'Lembur (${q.overtimes.length})'),
                Tab(text: 'Reimburse (${q.reimbursements.length})'),
              ],
            ),
            orElse: () => const TabBar(
              tabs: [
                Tab(text: 'Cuti'),
                Tab(text: 'Lembur'),
                Tab(text: 'Reimburse'),
              ],
            ),
          ),
        ),
        body: queueAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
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
                        : 'Gagal memuat antrean persetujuan.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () => ref.invalidate(approvalsQueueProvider),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          ),
          data: (queue) {
            final repo = ref.read(approvalRepositoryProvider);
            return TabBarView(
              children: [
                _QueueList<LeaveApprovalItem>(
                  items: queue.leaves,
                  emptyLabel: 'Tidak ada pengajuan cuti yang menunggu.',
                  onRefresh: () async {
                    ref.invalidate(approvalsQueueProvider);
                    await ref.read(approvalsQueueProvider.future);
                  },
                  itemBuilder: (item) => _ApprovalCard(
                    employeeName: item.employeeName,
                    branchCode: item.branchCode,
                    title: item.leaveType,
                    subtitle:
                        '${AppFormatters.dateShortWithDay(item.startDate)} – ${AppFormatters.dateShortWithDay(item.endDate)} (${AppFormatters.daysLabel(item.daysCount)})',
                    reason: item.reason,
                    status: item.status,
                    hasAttachment: item.attachmentUrl != null,
                    onApprove: () => _openDecisionSheet(
                      context,
                      ref,
                      title: 'Cuti',
                      subtitle: '${item.employeeName} • ${item.leaveType}',
                      decision: 'approve',
                      showPayoutOption: false,
                      onSubmit: (note, _) => repo.decideLeave(
                        id: item.id,
                        decision: 'approve',
                        decisionNote: note,
                      ),
                    ),
                    onReject: () => _openDecisionSheet(
                      context,
                      ref,
                      title: 'Cuti',
                      subtitle: '${item.employeeName} • ${item.leaveType}',
                      decision: 'reject',
                      showPayoutOption: false,
                      onSubmit: (note, _) => repo.decideLeave(
                        id: item.id,
                        decision: 'reject',
                        decisionNote: note,
                      ),
                    ),
                  ),
                ),
                _QueueList<OvertimeApprovalItem>(
                  items: queue.overtimes,
                  emptyLabel: 'Tidak ada pengajuan lembur yang menunggu.',
                  onRefresh: () async {
                    ref.invalidate(approvalsQueueProvider);
                    await ref.read(approvalsQueueProvider.future);
                  },
                  itemBuilder: (item) => _ApprovalCard(
                    employeeName: item.employeeName,
                    branchCode: item.branchCode,
                    title: AppFormatters.dateShortWithDay(item.workDate),
                    subtitle:
                        '${item.startTime} – ${item.endTime} (${AppFormatters.durationMinutes(item.durationMinutes)})',
                    reason: item.reason,
                    status: item.status,
                    hasAttachment: false,
                    onApprove: () => _openDecisionSheet(
                      context,
                      ref,
                      title: 'Lembur',
                      subtitle: '${item.employeeName} • ${item.workDate}',
                      decision: 'approve',
                      showPayoutOption: false,
                      onSubmit: (note, _) => repo.decideOvertime(
                        id: item.id,
                        decision: 'approve',
                        decisionNote: note,
                      ),
                    ),
                    onReject: () => _openDecisionSheet(
                      context,
                      ref,
                      title: 'Lembur',
                      subtitle: '${item.employeeName} • ${item.workDate}',
                      decision: 'reject',
                      showPayoutOption: false,
                      onSubmit: (note, _) => repo.decideOvertime(
                        id: item.id,
                        decision: 'reject',
                        decisionNote: note,
                      ),
                    ),
                  ),
                ),
                _QueueList<ReimbursementApprovalItem>(
                  items: queue.reimbursements,
                  emptyLabel: 'Tidak ada klaim reimbursement yang menunggu.',
                  onRefresh: () async {
                    ref.invalidate(approvalsQueueProvider);
                    await ref.read(approvalsQueueProvider.future);
                  },
                  itemBuilder: (item) => _ApprovalCard(
                    employeeName: item.employeeName,
                    branchCode: item.branchCode,
                    title: '${item.merchant} • ${AppFormatters.rupiah(item.amount)}',
                    subtitle:
                        '${item.category} • ${AppFormatters.dateShortWithDay(item.transactionDate)}',
                    reason: item.description,
                    status: item.status,
                    hasAttachment: item.receiptUrl != null,
                    onApprove: () => _openDecisionSheet(
                      context,
                      ref,
                      title: 'Reimbursement',
                      subtitle:
                          '${item.employeeName} • ${AppFormatters.rupiah(item.amount)}',
                      decision: 'approve',
                      showPayoutOption: item.status == 'pending_finance',
                      onSubmit: (note, payout) => repo.decideReimbursement(
                        publicId: item.publicId,
                        decision: 'approve',
                        decisionNote: note,
                        payoutMethod: payout,
                      ),
                    ),
                    onReject: () => _openDecisionSheet(
                      context,
                      ref,
                      title: 'Reimbursement',
                      subtitle:
                          '${item.employeeName} • ${AppFormatters.rupiah(item.amount)}',
                      decision: 'reject',
                      showPayoutOption: false,
                      onSubmit: (note, _) => repo.decideReimbursement(
                        publicId: item.publicId,
                        decision: 'reject',
                        decisionNote: note,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _QueueList<T> extends StatelessWidget {
  const _QueueList({
    required this.items,
    required this.emptyLabel,
    required this.onRefresh,
    required this.itemBuilder,
  });

  final List<T> items;
  final String emptyLabel;
  final Future<void> Function() onRefresh;
  final Widget Function(T item) itemBuilder;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: items.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 48),
                Icon(
                  Icons.task_alt_rounded,
                  size: 40,
                  color: colors.mutedForeground,
                ),
                const SizedBox(height: 10),
                Text(
                  emptyLabel,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.mutedForeground,
                      ),
                  textAlign: TextAlign.center,
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, index) => itemBuilder(items[index]),
            ),
    );
  }
}

class _ApprovalCard extends StatelessWidget {
  const _ApprovalCard({
    required this.employeeName,
    this.branchCode,
    required this.title,
    required this.subtitle,
    required this.reason,
    required this.status,
    required this.hasAttachment,
    required this.onApprove,
    required this.onReject,
  });

  final String employeeName;
  final String? branchCode;
  final String title;
  final String subtitle;
  final String reason;
  final String status;
  final bool hasAttachment;
  final VoidCallback onApprove;
  final VoidCallback onReject;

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
                  child: Text(
                    branchCode != null
                        ? '$employeeName ($branchCode)'
                        : employeeName,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                RequestStatusBadge(status: status),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.mutedForeground,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              reason,
              style: theme.textTheme.bodySmall,
            ),
            if (hasAttachment) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    Icons.attach_file_rounded,
                    size: 14,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Lampiran tersedia di web',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                      foregroundColor: theme.colorScheme.error,
                      side: BorderSide(
                        color: theme.colorScheme.error.withValues(alpha: 0.4),
                      ),
                    ),
                    onPressed: onReject,
                    child: const Text('Tolak'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                    ),
                    onPressed: onApprove,
                    child: const Text('Setujui'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
