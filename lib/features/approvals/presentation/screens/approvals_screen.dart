import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_refresh_indicator.dart';
import '../../../../core/widgets/approval_timeline.dart';
import '../../../../core/widgets/request_status_badge.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../leaves/presentation/providers/leave_controller.dart';
import '../../../overtimes/presentation/providers/overtime_controller.dart';
import '../../../reimbursements/presentation/providers/reimbursement_controller.dart';
import '../../data/approval_repository.dart';
import '../../data/models/approval_models.dart';
import '../providers/approval_controller.dart';

enum _ApprovalTabKind { leaves, overtimes, reimbursements }

/// Layar Persetujuan Tim (MSS) dengan verifikasi data aktual (absensi untuk
/// lembur, plafon & pratinjau struk in-app untuk reimbursement, lampiran cuti)
/// dan tab yang menyesuaikan permission peran aktif.
class ApprovalsScreen extends ConsumerWidget {
  const ApprovalsScreen({super.key});

  Future<void> _openDecisionSheet(
    BuildContext context,
    WidgetRef ref, {
    required String title,
    required String subtitle,
    required String decision,
    required bool showPayoutOption,
    int? initialApprovedMinutes,
    int? maxApprovedMinutes,
    int? initialApprovedAmount,
    int? maxApprovedAmount,
    required Future<String> Function(_DecisionSheetResult result) onSubmit,
  }) async {
    final result = await showModalBottomSheet<_DecisionSheetResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => _DecisionBottomSheet(
        title: title,
        subtitle: subtitle,
        isApprove: decision == 'approve',
        showPayoutOption: showPayoutOption,
        initialApprovedMinutes: initialApprovedMinutes,
        maxApprovedMinutes: maxApprovedMinutes,
        initialApprovedAmount: initialApprovedAmount,
        maxApprovedAmount: maxApprovedAmount,
      ),
    );

    if (result == null || !context.mounted) return;

    try {
      final msg = await onSubmit(result);
      ref.invalidate(approvalsQueueProvider);
      ref.invalidate(leavesOverviewProvider);
      ref.invalidate(overtimesListProvider);
      ref.invalidate(reimbursementsOverviewProvider);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _openVerificationSheet(
    BuildContext context,
    WidgetRef ref, {
    required String sheetTitle,
    required Widget content,
    required String decisionTitle,
    required String decisionSubtitle,
    required bool showPayoutOption,
    int? initialApprovedMinutes,
    int? maxApprovedMinutes,
    int? initialApprovedAmount,
    int? maxApprovedAmount,
    required Future<String> Function(_DecisionSheetResult result) onApprove,
    required Future<String> Function(_DecisionSheetResult result) onReject,
  }) async {
    final chosenDecision = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.94,
        builder: (context, scrollController) => SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        sheetTitle,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  children: [content],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                decoration: BoxDecoration(
                  color: context.colors.card,
                  border: Border(
                    top: BorderSide(
                      color: context.colors.border.withValues(alpha: 0.6),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Theme.of(context).colorScheme.error,
                          side: BorderSide(
                            color: Theme.of(context)
                                .colorScheme
                                .error
                                .withValues(alpha: 0.45),
                          ),
                        ),
                        onPressed: () => Navigator.of(context).pop('reject'),
                        child: const Text('Tolak'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.of(context).pop('approve'),
                        child: const Text('Setujui'),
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

    if (chosenDecision == null || !context.mounted) return;
    await _openDecisionSheet(
      context,
      ref,
      title: decisionTitle,
      subtitle: decisionSubtitle,
      decision: chosenDecision,
      showPayoutOption: showPayoutOption,
      initialApprovedMinutes: initialApprovedMinutes,
      maxApprovedMinutes: maxApprovedMinutes,
      initialApprovedAmount: initialApprovedAmount,
      maxApprovedAmount: maxApprovedAmount,
      onSubmit: chosenDecision == 'approve' ? onApprove : onReject,
    );
  }

  List<_ApprovalTabKind> _visibleTabs({
    required bool manageAttendance,
    required bool manageReimbursements,
    required ApprovalsQueue? queue,
  }) {
    if ((!manageAttendance && !manageReimbursements) ||
        queue == null ||
        queue.isEmpty) {
      return _ApprovalTabKind.values;
    }

    final tabs = <_ApprovalTabKind>[];
    if (manageAttendance || queue.leaves.isNotEmpty) {
      tabs.add(_ApprovalTabKind.leaves);
    }
    if (manageAttendance || queue.overtimes.isNotEmpty) {
      tabs.add(_ApprovalTabKind.overtimes);
    }
    if (manageReimbursements || queue.reimbursements.isNotEmpty) {
      tabs.add(_ApprovalTabKind.reimbursements);
    }
    return tabs.isEmpty ? _ApprovalTabKind.values : tabs;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queueAsync = ref.watch(approvalsQueueProvider);
    final perms = ref.watch(authControllerProvider).user?.permissions;
    final manageAttendance = perms?.manageAttendance ?? false;
    final manageReimbursements = perms?.manageReimbursements ?? false;
    final theme = Theme.of(context);
    final colors = context.colors;

    final tabs = _visibleTabs(
      manageAttendance: manageAttendance,
      manageReimbursements: manageReimbursements,
      queue: queueAsync.value,
    );

    String tabLabel(_ApprovalTabKind kind, ApprovalsQueue? q) {
      return switch (kind) {
        _ApprovalTabKind.leaves =>
          q == null ? 'Cuti' : 'Cuti (${q.leaves.length})',
        _ApprovalTabKind.overtimes =>
          q == null ? 'Lembur' : 'Lembur (${q.overtimes.length})',
        _ApprovalTabKind.reimbursements =>
          q == null ? 'Reimburse' : 'Reimburse (${q.reimbursements.length})',
      };
    }

    Widget buildTabContent(
      _ApprovalTabKind kind,
      ApprovalsQueue queue,
      ApprovalRepository repo,
    ) {
      Future<void> refresh() async {
        ref.invalidate(approvalsQueueProvider);
        await ref.read(approvalsQueueProvider.future);
      }

      return switch (kind) {
        _ApprovalTabKind.leaves => _QueueList<LeaveApprovalItem>(
            items: queue.leaves,
            emptyLabel: 'Tidak ada pengajuan cuti yang menunggu.',
            onRefresh: refresh,
            itemBuilder: (item) => _ApprovalCard(
              dismissKey: ValueKey('leave-${item.id}'),
              employeeName: item.employeeName,
              employeeNip: item.employeeNip,
              branchCode: item.branchCode,
              title: item.leaveType,
              subtitle:
                  '${AppFormatters.dateShortWithDay(item.startDate)} – ${AppFormatters.dateShortWithDay(item.endDate)} (${AppFormatters.daysLabel(item.daysCount)})',
              reason: item.reason,
              status: item.status,
              verificationChips: [
                if (item.managerApproverName != null)
                  _VerifChip(
                    icon: Icons.verified_outlined,
                    label: 'Atasan: ${item.managerApproverName}',
                    bg: colors.infoBg,
                    fg: colors.infoFg,
                  ),
                if (item.hasAttachment)
                  _VerifChip(
                    icon: Icons.attach_file_rounded,
                    label: 'Ada Lampiran',
                    bg: colors.accent,
                    fg: colors.accentForeground,
                  ),
              ],
              onInspect: () => _openVerificationSheet(
                context,
                ref,
                sheetTitle: 'Verifikasi Cuti / Izin',
                decisionTitle: 'Cuti',
                decisionSubtitle: '${item.employeeName} • ${item.leaveType}',
                showPayoutOption: false,
                content: _LeaveVerificationBody(item: item),
                onApprove: (res) => repo.decideLeave(
                  id: item.id,
                  decision: 'approve',
                  decisionNote: res.note,
                ),
                onReject: (res) => repo.decideLeave(
                  id: item.id,
                  decision: 'reject',
                  decisionNote: res.note,
                ),
              ),
              onApprove: () => _openDecisionSheet(
                context,
                ref,
                title: 'Cuti',
                subtitle: '${item.employeeName} • ${item.leaveType}',
                decision: 'approve',
                showPayoutOption: false,
                onSubmit: (res) => repo.decideLeave(
                  id: item.id,
                  decision: 'approve',
                  decisionNote: res.note,
                ),
              ),
              onReject: () => _openDecisionSheet(
                context,
                ref,
                title: 'Cuti',
                subtitle: '${item.employeeName} • ${item.leaveType}',
                decision: 'reject',
                showPayoutOption: false,
                onSubmit: (res) => repo.decideLeave(
                  id: item.id,
                  decision: 'reject',
                  decisionNote: res.note,
                ),
              ),
            ),
          ),
        _ApprovalTabKind.overtimes => _QueueList<OvertimeApprovalItem>(
            items: queue.overtimes,
            emptyLabel: 'Tidak ada pengajuan lembur yang menunggu.',
            onRefresh: refresh,
            itemBuilder: (item) => _ApprovalCard(
              dismissKey: ValueKey('ot-${item.id}'),
              employeeName: item.employeeName,
              employeeNip: item.employeeNip,
              branchCode: item.branchCode,
              title: AppFormatters.dateShortWithDay(item.workDate),
              subtitle:
                  '${item.startTime} – ${item.endTime} (${AppFormatters.durationMinutes(item.durationMinutes)})',
              reason: item.reason,
              status: item.status,
              verificationChips: _buildOvertimeChips(context, item),
              onInspect: () => _openVerificationSheet(
                context,
                ref,
                sheetTitle: 'Verifikasi Data Lembur',
                decisionTitle: 'Lembur',
                decisionSubtitle: '${item.employeeName} • ${item.workDate}',
                showPayoutOption: false,
                initialApprovedMinutes: manageAttendance && item.status == 'pending_hr'
                    ? (item.approvedMinutes ?? item.durationMinutes)
                    : null,
                maxApprovedMinutes: manageAttendance && item.status == 'pending_hr'
                    ? item.durationMinutes
                    : null,
                content: _OvertimeVerificationBody(item: item),
                onApprove: (res) => repo.decideOvertime(
                  id: item.id,
                  decision: 'approve',
                  decisionNote: res.note,
                  approvedMinutes: res.approvedMinutes,
                ),
                onReject: (res) => repo.decideOvertime(
                  id: item.id,
                  decision: 'reject',
                  decisionNote: res.note,
                ),
              ),
              onApprove: () => _openDecisionSheet(
                context,
                ref,
                title: 'Lembur',
                subtitle: '${item.employeeName} • ${item.workDate}',
                decision: 'approve',
                showPayoutOption: false,
                initialApprovedMinutes: manageAttendance && item.status == 'pending_hr'
                    ? (item.approvedMinutes ?? item.durationMinutes)
                    : null,
                maxApprovedMinutes: manageAttendance && item.status == 'pending_hr'
                    ? item.durationMinutes
                    : null,
                onSubmit: (res) => repo.decideOvertime(
                  id: item.id,
                  decision: 'approve',
                  decisionNote: res.note,
                  approvedMinutes: res.approvedMinutes,
                ),
              ),
              onReject: () => _openDecisionSheet(
                context,
                ref,
                title: 'Lembur',
                subtitle: '${item.employeeName} • ${item.workDate}',
                decision: 'reject',
                showPayoutOption: false,
                onSubmit: (res) => repo.decideOvertime(
                  id: item.id,
                  decision: 'reject',
                  decisionNote: res.note,
                ),
              ),
            ),
          ),
        _ApprovalTabKind.reimbursements =>
          _QueueList<ReimbursementApprovalItem>(
            items: queue.reimbursements,
            emptyLabel: 'Tidak ada klaim reimbursement yang menunggu.',
            onRefresh: refresh,
            itemBuilder: (item) => _ApprovalCard(
              dismissKey: ValueKey('reimb-${item.publicId}'),
              employeeName: item.employeeName,
              employeeNip: item.employeeNip,
              branchCode: item.branchCode,
              title: '${item.merchant} • ${AppFormatters.rupiah(item.amount)}',
              subtitle:
                  '${item.category} • ${AppFormatters.dateShortWithDay(item.transactionDate)}',
              reason: item.description,
              status: item.status,
              verificationChips: _buildReimbursementChips(context, item),
              onInspect: () => _openVerificationSheet(
                context,
                ref,
                sheetTitle: 'Verifikasi Reimbursement',
                decisionTitle: 'Reimbursement',
                decisionSubtitle:
                    '${item.employeeName} • ${AppFormatters.rupiah(item.amount)}',
                showPayoutOption:
                    manageReimbursements && item.status == 'pending_finance',
                initialApprovedAmount:
                    manageReimbursements && item.status == 'pending_finance'
                        ? item.amount
                        : null,
                maxApprovedAmount:
                    manageReimbursements && item.status == 'pending_finance'
                        ? item.amount
                        : null,
                content: _ReimbursementVerificationBody(item: item),
                onApprove: (res) => repo.decideReimbursement(
                  publicId: item.publicId,
                  decision: 'approve',
                  decisionNote: res.note,
                  payoutMethod: res.payoutMethod,
                  approvedAmount: res.approvedAmount,
                ),
                onReject: (res) => repo.decideReimbursement(
                  publicId: item.publicId,
                  decision: 'reject',
                  decisionNote: res.note,
                ),
              ),
              onApprove: () => _openDecisionSheet(
                context,
                ref,
                title: 'Reimbursement',
                subtitle:
                    '${item.employeeName} • ${AppFormatters.rupiah(item.amount)}',
                decision: 'approve',
                showPayoutOption:
                    manageReimbursements && item.status == 'pending_finance',
                initialApprovedAmount:
                    manageReimbursements && item.status == 'pending_finance'
                        ? item.amount
                        : null,
                maxApprovedAmount:
                    manageReimbursements && item.status == 'pending_finance'
                        ? item.amount
                        : null,
                onSubmit: (res) => repo.decideReimbursement(
                  publicId: item.publicId,
                  decision: 'approve',
                  decisionNote: res.note,
                  payoutMethod: res.payoutMethod,
                  approvedAmount: res.approvedAmount,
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
                onSubmit: (res) => repo.decideReimbursement(
                  publicId: item.publicId,
                  decision: 'reject',
                  decisionNote: res.note,
                ),
              ),
            ),
          ),
      };
    }

    final singleTab = tabs.length == 1;
    final appBarTitle =
        singleTab && tabs.first == _ApprovalTabKind.reimbursements
            ? 'Persetujuan Reimbursement'
            : 'Persetujuan Tim';

    final body = queueAsync.when(
      loading: () => const SkeletonCardList(itemCount: 3),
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
        if (singleTab) {
          return buildTabContent(tabs.first, queue, repo);
        }
        return TabBarView(
          children: [
            for (final kind in tabs) buildTabContent(kind, queue, repo),
          ],
        );
      },
    );

    if (singleTab) {
      return Scaffold(
        appBar: AppBar(title: Text(appBarTitle)),
        body: body,
      );
    }

    return DefaultTabController(
      key: ValueKey(tabs.map((e) => e.name).join(',')),
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: Text(appBarTitle),
          bottom: TabBar(
            tabs: [
              for (final kind in tabs)
                Tab(text: tabLabel(kind, queueAsync.value)),
            ],
          ),
        ),
        body: body,
      ),
    );
  }

  List<Widget> _buildOvertimeChips(
    BuildContext context,
    OvertimeApprovalItem item,
  ) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final isDark = theme.brightness == Brightness.dark;
    final errorFg = isDark ? const Color(0xFFFF9CA3) : theme.colorScheme.error;
    final errorBg = theme.colorScheme.error.withValues(alpha: 0.14);
    final tzAbbr = AppFormatters.timezoneAbbr(item.timezone);
    final att = item.attendanceRecord;

    return [
      if (att == null)
        _VerifChip(
          icon: Icons.warning_amber_rounded,
          label: 'Tanpa absensi',
          bg: errorBg,
          fg: errorFg,
        )
      else if (att.hasClockIn && att.hasClockOut)
        _VerifChip(
          icon: Icons.check_circle_outline_rounded,
          label:
              'Absensi ${AppFormatters.isoClockTime(att.clockInAt)}–${AppFormatters.isoClockTime(att.clockOutAt)} $tzAbbr',
          bg: colors.successBg,
          fg: colors.successFg,
        )
      else
        _VerifChip(
          icon: Icons.hourglass_bottom_rounded,
          label: att.hasClockIn ? 'Belum Clock-Out' : 'Absensi tidak lengkap',
          bg: colors.warningBg,
          fg: colors.warningFg,
        ),
      if (att?.needsReview == true)
        _VerifChip(
          icon: Icons.flag_rounded,
          label: 'Absensi perlu tinjauan',
          bg: colors.warningBg,
          fg: colors.warningFg,
        ),
      if (item.hasAttachment)
        _VerifChip(
          icon: Icons.attach_file_rounded,
          label: 'Ada Bukti',
          bg: colors.accent,
          fg: colors.accentForeground,
        ),
      if (item.managerApproverName != null)
        _VerifChip(
          icon: Icons.verified_outlined,
          label: 'Atasan: ${item.managerApproverName}',
          bg: colors.infoBg,
          fg: colors.infoFg,
        ),
    ];
  }

  List<Widget> _buildReimbursementChips(
    BuildContext context,
    ReimbursementApprovalItem item,
  ) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final isDark = theme.brightness == Brightness.dark;
    final errorFg = isDark ? const Color(0xFFFF9CA3) : theme.colorScheme.error;
    final errorBg = theme.colorScheme.error.withValues(alpha: 0.14);
    final plafon = item.plafon;

    return [
      if (plafon != null)
        plafon.exceedsAnyLimit
            ? _VerifChip(
                icon: Icons.error_outline_rounded,
                label: 'Melebihi plafon',
                bg: errorBg,
                fg: errorFg,
              )
            : (plafon.monthlyLimit != null || plafon.annualLimit != null)
                ? _VerifChip(
                    icon: Icons.verified_outlined,
                    label: 'Dalam plafon',
                    bg: colors.successBg,
                    fg: colors.successFg,
                  )
                : _VerifChip(
                    icon: Icons.all_inclusive_rounded,
                    label: 'Tanpa plafon',
                    bg: colors.muted,
                    fg: colors.mutedForeground,
                  ),
      if (item.hasReceipt)
        _VerifChip(
          icon: Icons.receipt_outlined,
          label: item.isImageReceipt ? 'Lihat Struk' : 'Ada PDF',
          bg: colors.accent,
          fg: colors.accentForeground,
        )
      else if (item.requiresReceipt)
        _VerifChip(
          icon: Icons.warning_amber_rounded,
          label: 'Struk belum ada',
          bg: errorBg,
          fg: errorFg,
        ),
      if (item.managerApproverName != null)
        _VerifChip(
          icon: Icons.verified_user_outlined,
          label: 'Atasan: ${item.managerApproverName}',
          bg: colors.infoBg,
          fg: colors.infoFg,
        ),
    ];
  }
}

class _OvertimeVerificationBody extends StatelessWidget {
  const _OvertimeVerificationBody({required this.item});

  final OvertimeApprovalItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final isDark = theme.brightness == Brightness.dark;
    final errorFg = isDark ? const Color(0xFFFF9CA3) : theme.colorScheme.error;
    final errorBg = theme.colorScheme.error.withValues(alpha: 0.12);
    final tzAbbr = AppFormatters.timezoneAbbr(item.timezone);
    final att = item.attendanceRecord;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _VerifHeader(
          employeeName: item.employeeName,
          employeeNip: item.employeeNip,
          branchCode: item.branchCode,
          status: item.status,
          finalStageLabel: 'HR',
          expectedManagerName: item.expectedManagerName,
          managerApproverName: item.managerApproverName,
        ),
        const SizedBox(height: 16),
        _VerifSection(
          title: 'Rincian Pengajuan Lembur',
          children: [
            _KVRow(
              label: 'Tanggal',
              value: AppFormatters.dateShortWithDay(item.workDate),
            ),
            _KVRow(
              label: 'Jam Lembur',
              value: '${item.startTime} – ${item.endTime} $tzAbbr',
            ),
            _KVRow(
              label: 'Durasi',
              value: AppFormatters.durationMinutes(item.durationMinutes),
            ),
            if (item.schedule != null)
              _KVRow(
                label: 'Jadwal Kerja',
                value:
                    '${item.schedule!.name} (${item.schedule!.startTime}–${item.schedule!.endTime})',
              ),
            const SizedBox(height: 6),
            Text(
              'Alasan',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.mutedForeground,
              ),
            ),
            const SizedBox(height: 2),
            Text(item.reason, style: theme.textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 14),
        _VerifSection(
          title: 'Verifikasi Absensi Aktual',
          children: [
            if (att == null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: errorBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, size: 18, color: errorFg),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Tidak ditemukan catatan absensi pada tanggal lembur ini.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: errorFg,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              _KVRow(
                label: 'Mode Kerja',
                value: AppFormatters.workModeLabel(att.workMode),
              ),
              _KVRow(
                label: 'Clock-In Aktual',
                value: att.hasClockIn
                    ? '${AppFormatters.isoClockTime(att.clockInAt)} $tzAbbr'
                    : '-',
              ),
              _KVRow(
                label: 'Clock-Out Aktual',
                value: att.hasClockOut
                    ? '${AppFormatters.isoClockTime(att.clockOutAt)} $tzAbbr'
                    : 'Belum tercatat',
              ),
              _KVRow(
                label: 'Total Durasi Kerja',
                value: att.workMinutes > 0
                    ? AppFormatters.durationMinutes(att.workMinutes)
                    : '-',
              ),
              if (att.needsReview) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.warningBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.flag_rounded, size: 16, color: colors.warningFg),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Absensi hari tersebut ditandai perlu tinjauan HR (mis. luar radius atau mock GPS).',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.warningFg,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ],
        ),
        if (item.hasAttachment) ...[
          const SizedBox(height: 14),
          _VerifSection(
            title: 'Bukti Lembur',
            children: [
              _AttachmentPreviewBox(
                attachmentId: item.attachmentId,
                fileName: item.attachmentName,
                mimeType: item.attachmentMime,
                emptyText: 'Tidak ada bukti lembur terlampir.',
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ReimbursementVerificationBody extends StatelessWidget {
  const _ReimbursementVerificationBody({required this.item});

  final ReimbursementApprovalItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final plafon = item.plafon;
    final isDark = theme.brightness == Brightness.dark;
    final errorFg = isDark ? const Color(0xFFFF9CA3) : theme.colorScheme.error;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _VerifHeader(
          employeeName: item.employeeName,
          employeeNip: item.employeeNip,
          branchCode: item.branchCode,
          status: item.status,
          finalStageLabel: 'Finance',
          isReimbursement: true,
          expectedManagerName: item.expectedManagerName,
          managerApproverName: item.managerApproverName,
        ),
        const SizedBox(height: 16),
        _VerifSection(
          title: 'Rincian Klaim',
          children: [
            _KVRow(label: 'Merchant', value: item.merchant),
            _KVRow(
              label: 'Kategori',
              value:
                  '${item.category}${item.isTaxable ? ' (Kena Pajak)' : ''}',
            ),
            _KVRow(
              label: 'Nominal Klaim',
              value: AppFormatters.rupiah(item.amount),
            ),
            _KVRow(
              label: 'Tanggal Transaksi',
              value: AppFormatters.dateShortWithDay(item.transactionDate),
            ),
            _KVRow(
              label: 'Metode Pencairan',
              value: item.payoutMethodLabel,
            ),
            const SizedBox(height: 6),
            Text(
              'Keterangan',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.mutedForeground,
              ),
            ),
            const SizedBox(height: 2),
            Text(item.description, style: theme.textTheme.bodySmall),
          ],
        ),
        if (plafon != null) ...[
          const SizedBox(height: 14),
          _VerifSection(
            title: 'Verifikasi Plafon (Termasuk Klaim Ini)',
            children: [
              if (plafon.monthlyLimit != null) ...[
                _PlafonBar(
                  label: 'Bulan Ini',
                  used: plafon.monthlyUsed,
                  limit: plafon.monthlyLimit!,
                  exceeded: plafon.exceedsMonthlyLimit,
                  progress: plafon.monthlyProgress ?? 0,
                  errorFg: errorFg,
                ),
                if (plafon.annualLimit != null) const SizedBox(height: 12),
              ],
              if (plafon.annualLimit != null)
                _PlafonBar(
                  label: 'Tahun Ini',
                  used: plafon.annualUsed,
                  limit: plafon.annualLimit!,
                  exceeded: plafon.exceedsAnnualLimit,
                  progress: plafon.annualProgress ?? 0,
                  errorFg: errorFg,
                ),
              if (plafon.monthlyLimit == null && plafon.annualLimit == null)
                _KVRow(
                  label: 'Total Terpakai Tahun Ini',
                  value: '${AppFormatters.rupiah(plafon.annualUsed)} (Tanpa plafon)',
                ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        _VerifSection(
          title: 'Bukti Struk / Nota',
          children: [
            _AttachmentPreviewBox(
              attachmentId: item.receiptId,
              fileName: item.receiptName,
              mimeType: item.receiptMime,
              emptyText: item.requiresReceipt
                  ? 'Perhatian: Kategori ini mewajibkan struk, namun belum ada bukti yang terlampir.'
                  : 'Tidak ada bukti struk yang dilampirkan.',
              isWarningWhenEmpty: item.requiresReceipt,
            ),
          ],
        ),
      ],
    );
  }
}

class _LeaveVerificationBody extends StatelessWidget {
  const _LeaveVerificationBody({required this.item});

  final LeaveApprovalItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _VerifHeader(
          employeeName: item.employeeName,
          employeeNip: item.employeeNip,
          branchCode: item.branchCode,
          status: item.status,
          finalStageLabel: 'HR',
          expectedManagerName: item.expectedManagerName,
          managerApproverName: item.managerApproverName,
        ),
        const SizedBox(height: 16),
        _VerifSection(
          title: 'Rincian Cuti / Izin',
          children: [
            _KVRow(label: 'Jenis', value: item.leaveType),
            _KVRow(
              label: 'Tanggal',
              value:
                  '${AppFormatters.dateShortWithDay(item.startDate)} – ${AppFormatters.dateShortWithDay(item.endDate)}',
            ),
            _KVRow(
              label: 'Durasi',
              value: AppFormatters.daysLabel(item.daysCount),
            ),
            const SizedBox(height: 6),
            Text(
              'Alasan',
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.mutedForeground,
              ),
            ),
            const SizedBox(height: 2),
            Text(item.reason, style: theme.textTheme.bodySmall),
          ],
        ),
        if (item.hasAttachment) ...[
          const SizedBox(height: 14),
          _VerifSection(
            title: 'Lampiran Pendukung',
            children: [
              _AttachmentPreviewBox(
                attachmentId: item.attachmentId,
                fileName: item.attachmentName,
                mimeType: item.attachmentMime,
                emptyText: 'Tidak ada lampiran.',
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _AttachmentPreviewBox extends ConsumerWidget {
  const _AttachmentPreviewBox({
    required this.attachmentId,
    required this.fileName,
    required this.mimeType,
    required this.emptyText,
    this.isWarningWhenEmpty = false,
  });

  final String? attachmentId;
  final String? fileName;
  final String? mimeType;
  final String emptyText;
  final bool isWarningWhenEmpty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;

    if (attachmentId == null || attachmentId!.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isWarningWhenEmpty ? colors.warningBg : colors.muted,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          emptyText,
          style: theme.textTheme.bodySmall?.copyWith(
            color: isWarningWhenEmpty
                ? colors.warningFg
                : colors.mutedForeground,
            fontWeight:
                isWarningWhenEmpty ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      );
    }

    final isImage = mimeType != null && mimeType!.startsWith('image/');
    if (!isImage) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.muted,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(
              Icons.picture_as_pdf_rounded,
              color: theme.colorScheme.primary,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fileName ?? 'Dokumen PDF',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'File PDF terlampir — dapat dibuka lengkap dari portal web.',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final bytesAsync = ref.watch(approvalAttachmentBytesProvider(attachmentId!));
    return bytesAsync.when(
      loading: () => Container(
        height: 180,
        decoration: BoxDecoration(
          color: colors.muted,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.center,
        child: const CircularProgressIndicator(strokeWidth: 2.4),
      ),
      error: (error, _) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.muted,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              error is ApiException
                  ? error.message
                  : 'Gagal memuat pratinjau gambar.',
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => ref.invalidate(
                approvalAttachmentBytesProvider(attachmentId!),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
      data: (bytes) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            onTap: () {
              showDialog<void>(
                context: context,
                builder: (context) => Dialog(
                  insetPadding: const EdgeInsets.all(12),
                  backgroundColor: Colors.black,
                  child: Stack(
                    children: [
                      InteractiveViewer(
                        maxScale: 4.0,
                        child: Center(
                          child: Image.memory(bytes, fit: BoxFit.contain),
                        ),
                      ),
                      Positioned(
                        right: 8,
                        top: 8,
                        child: IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black54,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Image.memory(
                  bytes,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Ketuk gambar untuk memperbesar${fileName != null ? ' • $fileName' : ''}',
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.mutedForeground,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _PlafonBar extends StatelessWidget {
  const _PlafonBar({
    required this.label,
    required this.used,
    required this.limit,
    required this.exceeded,
    required this.progress,
    required this.errorFg,
  });

  final String label;
  final int used;
  final int limit;
  final bool exceeded;
  final double progress;
  final Color errorFg;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              '${AppFormatters.rupiah(used)} / ${AppFormatters.rupiah(limit)}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: exceeded ? errorFg : colors.mutedForeground,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: colors.muted,
            color: exceeded
                ? theme.colorScheme.error
                : theme.colorScheme.primary,
          ),
        ),
        if (exceeded) ...[
          const SizedBox(height: 4),
          Text(
            'Melebihi plafon sebesar ${AppFormatters.rupiah(used - limit)}.',
            style: theme.textTheme.labelSmall?.copyWith(
              color: errorFg,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }
}

class _VerifHeader extends StatelessWidget {
  const _VerifHeader({
    required this.employeeName,
    this.employeeNip,
    this.branchCode,
    required this.status,
    this.finalStageLabel = 'HR',
    this.isReimbursement = false,
    this.expectedManagerName,
    this.managerApproverName,
  });

  final String employeeName;
  final String? employeeNip;
  final String? branchCode;
  final String status;
  final String finalStageLabel;
  final bool isReimbursement;
  final String? expectedManagerName;
  final String? managerApproverName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final meta = [
      ?employeeNip,
      if (branchCode != null) 'Cabang $branchCode',
    ].join(' • ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                employeeName,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            RequestStatusBadge(status: status),
          ],
        ),
        if (meta.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            meta,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.mutedForeground,
            ),
          ),
        ],
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
          decoration: BoxDecoration(
            color: colors.muted.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(14),
          ),
          child: ApprovalTimeline(
            status: status,
            finalStageLabel: finalStageLabel,
            isReimbursement: isReimbursement,
            expectedManagerName: expectedManagerName,
            managerApproverName: managerApproverName,
          ),
        ),
      ],
    );
  }
}

class _VerifSection extends StatelessWidget {
  const _VerifSection({
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.muted.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _VerifChip extends StatelessWidget {
  const _VerifChip({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
  });

  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4),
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

class _KVRow extends StatelessWidget {
  const _KVRow({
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
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.mutedForeground,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}

class _DecisionSheetResult {
  const _DecisionSheetResult({
    this.note,
    this.payoutMethod,
    this.approvedMinutes,
    this.approvedAmount,
  });

  final String? note;
  final String? payoutMethod;
  final int? approvedMinutes;
  final int? approvedAmount;
}

class _DecisionBottomSheet extends StatefulWidget {
  const _DecisionBottomSheet({
    required this.title,
    required this.subtitle,
    required this.isApprove,
    required this.showPayoutOption,
    this.initialApprovedMinutes,
    this.maxApprovedMinutes,
    this.initialApprovedAmount,
    this.maxApprovedAmount,
  });

  final String title;
  final String subtitle;
  final bool isApprove;
  final bool showPayoutOption;
  final int? initialApprovedMinutes;
  final int? maxApprovedMinutes;
  final int? initialApprovedAmount;
  final int? maxApprovedAmount;

  @override
  State<_DecisionBottomSheet> createState() => _DecisionBottomSheetState();
}

class _DecisionBottomSheetState extends State<_DecisionBottomSheet> {
  final _noteController = TextEditingController();
  late final TextEditingController _minutesController;
  late final TextEditingController _amountController;
  String _payoutMethod = 'separate';
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _minutesController = TextEditingController(
      text: widget.initialApprovedMinutes?.toString() ?? '',
    );
    _amountController = TextEditingController(
      text: widget.initialApprovedAmount != null
          ? RupiahInputFormatter()
              .formatEditUpdate(
                TextEditingValue.empty,
                TextEditingValue(text: widget.initialApprovedAmount.toString()),
              )
              .text
          : '',
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    _minutesController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.isApprove
                  ? 'Setujui ${widget.title}'
                  : 'Tolak ${widget.title}',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.colors.mutedForeground,
              ),
            ),
            if (widget.initialApprovedMinutes != null && widget.isApprove) ...[
              const SizedBox(height: 16),
              Text(
                'Durasi Disetujui (Menit)',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _minutesController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  suffixText: 'menit',
                  hintText: 'Maks. ${widget.maxApprovedMinutes ?? 720}',
                ),
              ),
            ],
            if (widget.initialApprovedAmount != null && widget.isApprove) ...[
              const SizedBox(height: 16),
              Text(
                'Nominal Disetujui (Rupiah)',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  RupiahInputFormatter(),
                ],
                decoration: InputDecoration(
                  prefixText: 'Rp ',
                  hintText: widget.maxApprovedAmount != null
                      ? 'Maks. ${AppFormatters.rupiah(widget.maxApprovedAmount!)}'
                      : 'Min. 1.000',
                ),
              ),
            ],
            if (widget.showPayoutOption && widget.isApprove) ...[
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
                selected: {_payoutMethod},
                onSelectionChanged: (selection) => setState(
                  () => _payoutMethod = selection.first,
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
              controller: _noteController,
              maxLines: 2,
              maxLength: 500,
              decoration: InputDecoration(
                hintText: widget.isApprove
                    ? 'Contoh: Disetujui, silakan koordinasi delegasi.'
                    : 'Contoh: Mohon lengkapi bukti atau ubah tanggal.',
              ),
            ),
            if (_validationError != null) ...[
              const SizedBox(height: 8),
              Text(
                _validationError!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton(
              style: widget.isApprove
                  ? null
                  : FilledButton.styleFrom(
                      backgroundColor: theme.colorScheme.error,
                      foregroundColor: theme.colorScheme.onError,
                    ),
              onPressed: () {
                int? approvedMinutes;
                if (widget.initialApprovedMinutes != null && widget.isApprove) {
                  final parsed = int.tryParse(_minutesController.text.trim());
                  final maxMin = widget.maxApprovedMinutes ?? 720;
                  if (parsed == null || parsed < 1 || parsed > maxMin) {
                    setState(() {
                      _validationError =
                          'Durasi disetujui harus antara 1 hingga $maxMin menit.';
                    });
                    return;
                  }
                  approvedMinutes = parsed;
                }

                int? approvedAmount;
                if (widget.initialApprovedAmount != null && widget.isApprove) {
                  final parsed =
                      AppFormatters.parseRupiahDigits(_amountController.text);
                  final maxAmt = widget.maxApprovedAmount;
                  if (parsed < 1000 || (maxAmt != null && parsed > maxAmt)) {
                    setState(() {
                      _validationError = maxAmt != null
                          ? 'Nominal disetujui harus Rp1.000 – ${AppFormatters.rupiah(maxAmt)}.'
                          : 'Nominal disetujui minimal Rp1.000.';
                    });
                    return;
                  }
                  approvedAmount = parsed;
                }

                final note = _noteController.text.trim();
                Navigator.of(context).pop(
                  _DecisionSheetResult(
                    note: note.isEmpty ? null : note,
                    payoutMethod: (widget.showPayoutOption && widget.isApprove)
                        ? _payoutMethod
                        : null,
                    approvedMinutes: approvedMinutes,
                    approvedAmount: approvedAmount,
                  ),
                );
              },
              child: Text(widget.isApprove ? 'Ya, Setujui' : 'Ya, Tolak'),
            ),
          ],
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
    return AppRefreshIndicator(
      onRefresh: onRefresh,
      child: items.isEmpty
          ? ListView(
              physics: appRefreshPhysics,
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
              physics: appRefreshPhysics,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              itemCount: items.length + 1,
              separatorBuilder: (_, index) =>
                  SizedBox(height: index == 0 ? 8 : 12),
              itemBuilder: (_, index) {
                if (index == 0) {
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.swipe_rounded,
                        size: 14,
                        color: colors.mutedForeground,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Geser kanan untuk Setujui • kiri untuk Tolak',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: colors.mutedForeground,
                            ),
                      ),
                    ],
                  );
                }
                return itemBuilder(items[index - 1]);
              },
            ),
    );
  }
}

class _ApprovalCard extends StatefulWidget {
  const _ApprovalCard({
    required this.dismissKey,
    required this.employeeName,
    this.employeeNip,
    this.branchCode,
    required this.title,
    required this.subtitle,
    required this.reason,
    required this.status,
    required this.verificationChips,
    required this.onInspect,
    required this.onApprove,
    required this.onReject,
  });

  final Key dismissKey;
  final String employeeName;
  final String? employeeNip;
  final String? branchCode;
  final String title;
  final String subtitle;
  final String reason;
  final String status;
  final List<Widget> verificationChips;
  final VoidCallback onInspect;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  State<_ApprovalCard> createState() => _ApprovalCardState();
}

class _ApprovalCardState extends State<_ApprovalCard> {
  static const double _threshold = 0.28;
  static const double _radius = 24;

  DismissDirection _dragDirection = DismissDirection.none;
  double _dragProgress = 0.0;
  bool _thresholdReached = false;

  void _handleUpdate(DismissUpdateDetails details) {
    final nextProgress = details.progress.clamp(0.0, 1.0);
    final nextDirection =
        nextProgress > 0.001 ? details.direction : DismissDirection.none;
    final crossed = details.reached;

    if (crossed && !_thresholdReached) {
      HapticFeedback.selectionClick();
    }

    if (nextDirection == _dragDirection &&
        (nextProgress - _dragProgress).abs() < 0.002 &&
        crossed == _thresholdReached) {
      return;
    }

    setState(() {
      _dragDirection = nextDirection;
      _dragProgress = nextProgress;
      _thresholdReached = crossed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final isDark = theme.brightness == Brightness.dark;
    final header = [
      widget.employeeName,
      if (widget.branchCode != null) '(${widget.branchCode})',
    ].join(' ');

    final isApprove = _dragDirection == DismissDirection.startToEnd;
    final isReject = _dragDirection == DismissDirection.endToStart;
    final eased = Curves.easeOut.transform(
      (_dragProgress / _threshold).clamp(0.0, 1.0),
    );
    final errorFg = isDark ? const Color(0xFFFF9CA3) : theme.colorScheme.error;
    final errorBg =
        theme.colorScheme.error.withValues(alpha: isDark ? 0.24 : 0.14);

    final bgColor = isApprove
        ? colors.successBg.withValues(alpha: eased)
        : isReject
            ? errorBg.withValues(alpha: errorBg.a * eased)
            : Colors.transparent;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_radius),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_radius),
        child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(
                color: bgColor,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: Row(
                    mainAxisAlignment: isReject
                        ? MainAxisAlignment.end
                        : MainAxisAlignment.start,
                    children: [
                      if (isApprove)
                        Opacity(
                          opacity: eased,
                          child: AnimatedScale(
                            duration: const Duration(milliseconds: 140),
                            scale: _thresholdReached
                                ? 1.06
                                : 0.86 + (0.14 * eased),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  color: colors.successFg,
                                  size: 22,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Setujui',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: colors.successFg,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else if (isReject)
                        Opacity(
                          opacity: eased,
                          child: AnimatedScale(
                            duration: const Duration(milliseconds: 140),
                            scale: _thresholdReached
                                ? 1.06
                                : 0.86 + (0.14 * eased),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Tolak',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: errorFg,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.cancel_rounded,
                                  color: errorFg,
                                  size: 22,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Dismissible(
              key: widget.dismissKey,
              direction: DismissDirection.horizontal,
              dismissThresholds: const {
                DismissDirection.startToEnd: _threshold,
                DismissDirection.endToStart: _threshold,
              },
              movementDuration: const Duration(milliseconds: 220),
              onUpdate: _handleUpdate,
              confirmDismiss: (direction) async {
                if (direction == DismissDirection.startToEnd) {
                  widget.onApprove();
                } else {
                  widget.onReject();
                }
                return false;
              },
              background: const SizedBox.shrink(),
              secondaryBackground: const SizedBox.shrink(),
              child: Card(
                elevation: 0,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(_radius),
                  side: isDark
                      ? BorderSide(
                          color: colors.border.withValues(alpha: 0.42),
                          width: 0.75,
                        )
                      : BorderSide.none,
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(_radius),
                  onTap: widget.onInspect,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    header,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (widget.employeeNip != null)
                                    Text(
                                      widget.employeeNip!,
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: colors.mutedForeground,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            RequestStatusBadge(status: widget.status),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.title,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(widget.reason, style: theme.textTheme.bodySmall),
                        if (widget.verificationChips.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: widget.verificationChips,
                          ),
                        ],
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Text(
                              'Ketuk untuk verifikasi data',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 16,
                              color: theme.colorScheme.primary,
                            ),
                          ],
                        ),
                      ],
                    ),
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
