import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Timeline/stepper status persetujuan yang mengikuti perilaku web KaryaHR:
/// `Diajukan` → `Atasan` → `HR`/`Finance` → `Disetujui`/`Dibayar`,
/// lengkap dengan informasi approver yang dituju dan siapa yang sudah
/// menyetujui / menolak.
class ApprovalTimeline extends StatelessWidget {
  const ApprovalTimeline({
    super.key,
    required this.status,
    this.finalStageLabel = 'HR',
    this.expectedManagerName,
    this.managerApproverName,
    this.finalApproverName,
    this.isReimbursement = false,
  });

  final String status;
  final String finalStageLabel;
  final String? expectedManagerName;
  final String? managerApproverName;
  final String? finalApproverName;
  final bool isReimbursement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final isDark = theme.brightness == Brightness.dark;
    final s = status.toLowerCase();

    final List<({String label, _StepState state})> steps;
    if (s == 'cancelled') {
      steps = const [
        (label: 'Diajukan', state: _StepState.done),
        (label: 'Dibatalkan', state: _StepState.cancelled),
      ];
    } else {
      final _StepState step1;
      final _StepState step2;
      final _StepState step3;
      String label1 = 'Atasan';
      String label2 = finalStageLabel;
      String label3 = isReimbursement ? 'Dibayar' : 'Disetujui';

      switch (s) {
        case 'pending_manager':
          step1 = _StepState.current;
          step2 = _StepState.upcoming;
          step3 = _StepState.upcoming;
        case 'pending_hr':
        case 'pending_finance':
          step1 = _StepState.done;
          step2 = _StepState.current;
          step3 = _StepState.upcoming;
        case 'approved':
          step1 = _StepState.done;
          step2 = _StepState.done;
          if (isReimbursement) {
            label3 = 'Siap Cair';
            step3 = _StepState.current;
          } else {
            step3 = _StepState.done;
          }
        case 'paid':
          step1 = _StepState.done;
          step2 = _StepState.done;
          step3 = _StepState.done;
        case 'rejected':
          if (finalApproverName != null) {
            step1 = _StepState.done;
            label2 = 'Ditolak $finalStageLabel';
            step2 = _StepState.failed;
          } else {
            label1 = 'Ditolak Atasan';
            step1 = _StepState.failed;
            step2 = _StepState.upcoming;
          }
          label3 = 'Selesai';
          step3 = _StepState.failed;
        default:
          step1 = _StepState.upcoming;
          step2 = _StepState.upcoming;
          step3 = _StepState.upcoming;
      }

      steps = [
        (label: 'Diajukan', state: _StepState.done),
        (label: label1, state: step1),
        (label: label2, state: step2),
        (label: label3, state: step3),
      ];
    }

    final summaryText = _buildSummaryText(s);
    final isRejected = s == 'rejected';
    final errorFg = isDark ? const Color(0xFFFF9CA3) : theme.colorScheme.error;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: List.generate(steps.length * 2 - 1, (index) {
            if (index.isOdd) {
              final leftState = steps[index ~/ 2].state;
              final lineColor = switch (leftState) {
                _StepState.done => colors.successFg.withValues(alpha: 0.65),
                _StepState.failed => theme.colorScheme.error.withValues(alpha: 0.55),
                _ => colors.border.withValues(alpha: 0.7),
              };
              return Expanded(
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.only(bottom: 18),
                  color: lineColor,
                ),
              );
            }
            final step = steps[index ~/ 2];
            return _TimelineNode(
              label: step.label,
              state: step.state,
              width: s == 'cancelled' ? 76 : 64,
            );
          }),
        ),
        if (summaryText != null) ...[
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1.5),
                child: Icon(
                  switch (s) {
                    'pending_manager' ||
                    'pending_hr' ||
                    'pending_finance' =>
                      Icons.schedule_rounded,
                    'rejected' => Icons.error_outline_rounded,
                    'paid' => Icons.verified_outlined,
                    'approved' => isReimbursement
                        ? Icons.account_balance_wallet_outlined
                        : Icons.verified_outlined,
                    _ => Icons.info_outline_rounded,
                  },
                  size: 13,
                  color: isRejected
                      ? errorFg
                      : (s == 'pending_manager' ||
                              s == 'pending_hr' ||
                              s == 'pending_finance')
                          ? colors.warningFg
                          : colors.mutedForeground,
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  summaryText,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: isRejected ? errorFg : colors.mutedForeground,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  String? _buildSummaryText(String s) {
    if (s == 'cancelled') return null;

    final waitingManager = expectedManagerName != null
        ? 'Atasan ($expectedManagerName)'
        : 'Atasan Langsung';

    String approvedTrail() {
      final parts = <String>[
        if (managerApproverName != null) '$managerApproverName (Atasan)',
        if (finalApproverName != null) '$finalApproverName ($finalStageLabel)',
      ];
      return parts.join(' → ');
    }

    return switch (s) {
      'pending_manager' => 'Menunggu persetujuan $waitingManager',
      'pending_hr' || 'pending_finance' => managerApproverName != null
          ? 'Disetujui Atasan: $managerApproverName · Menunggu Tim $finalStageLabel'
          : 'Menunggu persetujuan Tim $finalStageLabel',
      'approved' when isReimbursement => approvedTrail().isNotEmpty
          ? 'Disetujui oleh: ${approvedTrail()} · Menunggu pencairan'
          : 'Menunggu pencairan oleh Tim $finalStageLabel',
      'approved' || 'paid' =>
        approvedTrail().isNotEmpty ? 'Disetujui oleh: ${approvedTrail()}' : null,
      'rejected' => () {
          final actor = finalApproverName != null
              ? '$finalApproverName ($finalStageLabel)'
              : managerApproverName != null
                  ? '$managerApproverName (Atasan)'
                  : null;
          return actor != null ? 'Ditolak oleh: $actor' : null;
        }(),
      _ => null,
    };
  }
}

enum _StepState { done, current, upcoming, failed, cancelled }

class _TimelineNode extends StatelessWidget {
  const _TimelineNode({
    required this.label,
    required this.state,
    this.width = 64,
  });

  final String label;
  final _StepState state;
  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final isDark = theme.brightness == Brightness.dark;

    final (Color bg, Color fg, IconData? icon) = switch (state) {
      _StepState.done => (
          isDark ? const Color(0xFF34D399) : const Color(0xFF10B981),
          isDark ? const Color(0xFF052E1C) : Colors.white,
          Icons.check_rounded,
        ),
      _StepState.current => (
          isDark ? const Color(0xFFFBBF24) : const Color(0xFFF59E0B),
          isDark ? const Color(0xFF3B2400) : Colors.white,
          Icons.schedule_rounded,
        ),
      _StepState.failed => (
          theme.colorScheme.error,
          theme.colorScheme.onError,
          Icons.close_rounded,
        ),
      _StepState.cancelled => (
          colors.mutedForeground.withValues(alpha: 0.55),
          Colors.white,
          Icons.block_rounded,
        ),
      _StepState.upcoming => (
          colors.muted,
          colors.mutedForeground,
          null,
        ),
    };

    final labelColor = switch (state) {
      _StepState.current => colors.warningFg,
      _StepState.done => theme.colorScheme.onSurface,
      _StepState.failed =>
        isDark ? const Color(0xFFFF9CA3) : theme.colorScheme.error,
      _ => colors.mutedForeground,
    };

    return SizedBox(
      width: width,
      child: Column(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
              boxShadow: state == _StepState.current
                  ? [
                      BoxShadow(
                        color: bg.withValues(alpha: 0.30),
                        spreadRadius: 3,
                      ),
                    ]
                  : null,
            ),
            alignment: Alignment.center,
            child: icon != null
                ? Icon(icon, size: 12, color: fg)
                : Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: colors.mutedForeground.withValues(alpha: 0.45),
                      shape: BoxShape.circle,
                    ),
                  ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 10,
              fontWeight:
                  state == _StepState.current || state == _StepState.done
                      ? FontWeight.w700
                      : FontWeight.w500,
              color: labelColor,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
