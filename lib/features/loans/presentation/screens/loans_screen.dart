import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_refresh_indicator.dart';
import '../../../../core/widgets/confirm_bottom_sheet.dart';
import '../../../../core/widgets/request_status_badge.dart';
import '../../../../core/widgets/screen_hero_card.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../../../core/widgets/status_filter_bar.dart';
import '../../data/loan_repository.dart';
import '../../data/models/loan_models.dart';
import '../providers/loan_controller.dart';

class LoansScreen extends ConsumerStatefulWidget {
  const LoansScreen({super.key});

  @override
  ConsumerState<LoansScreen> createState() => _LoansScreenState();
}

class _LoansScreenState extends ConsumerState<LoansScreen> {
  String _statusFilter = 'all';

  Future<void> _confirmCancel(
    BuildContext context,
    LoanItem loan,
  ) async {
    final confirmed = await showConfirmBottomSheet(
      context,
      title: 'Batalkan Pengajuan?',
      message:
          'Pengajuan ${loan.typeLabel} sebesar ${AppFormatters.rupiah(loan.principalAmount)} akan dibatalkan.',
      confirmLabel: 'Batalkan',
      cancelLabel: 'Kembali',
    );
    if (!confirmed || !context.mounted) return;

    try {
      final msg = await ref.read(loanRepositoryProvider).cancelLoan(loan.id);
      ref.invalidate(loansListProvider);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  void _showInstallments(BuildContext context, LoanItem loan) {
    final theme = Theme.of(context);
    final colors = context.colors;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Jadwal Cicilan (${loan.typeLabel})',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              if (loan.installments.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'Jadwal cicilan dibuat otomatis setelah pengajuan disetujui Finance.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 360),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: loan.installments.length,
                    separatorBuilder: (_, _) => const Divider(height: 16),
                    itemBuilder: (_, index) {
                      final ins = loan.installments[index];
                      return Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Cicilan #${ins.sequenceNo} • ${AppFormatters.monthLabel(ins.periodKey)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  AppFormatters.rupiah(ins.amount),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          RequestStatusBadge(status: ins.status),
                        ],
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loansAsync = ref.watch(loansListProvider);
    final theme = Theme.of(context);
    final colors = context.colors;
    final isDark = theme.brightness == Brightness.dark;
    final errorFg = isDark ? const Color(0xFFFF9CA3) : theme.colorScheme.error;

    return Scaffold(
      appBar: AppBar(title: const Text('Kasbon & Pinjaman')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          HapticFeedback.lightImpact();
          context.push(AppRoutes.loanNew);
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Ajukan'),
      ),
      body: loansAsync.when(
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
                      : 'Gagal memuat data kasbon.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () => ref.invalidate(loansListProvider),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (loans) {
          final activeLoans = loans.where((l) => l.status == 'active');
          final activeCount = activeLoans.length;
          final activeRemaining =
              activeLoans.fold<int>(0, (sum, l) => sum + l.remainingAmount);
          final pendingCount =
              loans.where((l) => l.status == 'pending').length;

          return AppRefreshIndicator(
            onRefresh: () async {
              ref.invalidate(loansListProvider);
              await ref.read(loansListProvider.future);
            },
            child: ListView(
              physics: appRefreshPhysics,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 98),
              children: [
                ScreenHeroCard(
                  watermarkIcon: Icons.account_balance_rounded,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: const Icon(
                              Icons.account_balance_wallet_outlined,
                              size: 16,
                              color: Color(0xFF9FE8DB),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Text(
                            'Sisa Kewajiban Aktif',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: Colors.white.withValues(alpha: 0.90),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        AppFormatters.rupiah(activeRemaining),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: HeroStatChip(
                              label: 'Aktif',
                              value: '$activeCount pinjaman',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: HeroStatChip(
                              label: 'Menunggu',
                              value: '$pendingCount pengajuan',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      Text(
                        'Daftar Pengajuan',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const Spacer(),
                      if (loans.isNotEmpty)
                        Text(
                          '${loans.length} total',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.mutedForeground,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (loans.isNotEmpty) ...[
                  StatusFilterBar(
                    selected: _statusFilter,
                    onSelected: (v) {
                      HapticFeedback.selectionClick();
                      setState(() => _statusFilter = v);
                    },
                    options: [
                      (value: 'all', label: 'Semua', count: loans.length),
                      (
                        value: 'pending',
                        label: 'Menunggu',
                        count: pendingCount,
                      ),
                      (
                        value: 'active',
                        label: 'Aktif',
                        count: activeCount,
                      ),
                      (
                        value: 'paid_off',
                        label: 'Lunas',
                        count: loans.where((l) => l.status == 'paid_off').length,
                      ),
                      (
                        value: 'rejected',
                        label: 'Ditolak',
                        count: loans.where((l) => l.status == 'rejected').length,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],
                Builder(
                  builder: (_) {
                    final filtered = _statusFilter == 'all'
                        ? loans
                        : loans
                            .where((l) => l.status == _statusFilter)
                            .toList();

                    return AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOutCubic,
                      child: filtered.isEmpty
                          ? BalancedEmptyCard(
                              key: ValueKey('empty-$_statusFilter'),
                              icon: Icons.account_balance_wallet_outlined,
                              tintBg: colors.accent,
                              tintFg: colors.accentForeground,
                              title: loans.isEmpty
                                  ? 'Belum Ada Pinjaman'
                                  : 'Tidak Ada Hasil',
                              description: loans.isEmpty
                                  ? 'Ketuk tombol + Ajukan di pojok kanan bawah untuk mengajukan kasbon atau pinjaman karyawan.'
                                  : 'Belum ada pengajuan pinjaman dengan status filter ini.',
                              steps: loans.isEmpty
                                  ? const ['Isi Form', 'Finance', 'Cicilan']
                                  : null,
                            )
                          : Column(
                              key: ValueKey(
                                'list-$_statusFilter-${filtered.length}',
                              ),
                              children: List.generate(filtered.length, (index) {
                                final loan = filtered[index];
                                final (Color iconBg, Color iconFg, IconData icon) =
                                    switch (loan.status) {
                                  'paid_off' => (
                                      colors.successBg,
                                      colors.successFg,
                                      Icons.verified_outlined,
                                    ),
                                  'active' => (
                                      colors.accent,
                                      colors.accentForeground,
                                      Icons.account_balance_wallet_outlined,
                                    ),
                                  'pending' => (
                                      colors.warningBg,
                                      colors.warningFg,
                                      Icons.hourglass_top_rounded,
                                    ),
                                  'rejected' => (
                                      theme.colorScheme.error.withValues(
                                        alpha: isDark ? 0.22 : 0.12,
                                      ),
                                      errorFg,
                                      Icons.cancel_outlined,
                                    ),
                                  _ => (
                                      colors.muted,
                                      colors.mutedForeground,
                                      Icons.account_balance_wallet_outlined,
                                    ),
                                };

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: StaggeredEntrance(
                                    index: index,
                                    child: PressableScale(
                                      child: Card(
                                        clipBehavior: Clip.antiAlias,
                                        child: Padding(
                                          padding: const EdgeInsets.all(16),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.all(9),
                                                    decoration: BoxDecoration(
                                                      color: iconBg,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        13,
                                                      ),
                                                    ),
                                                    child: Icon(
                                                      icon,
                                                      size: 19,
                                                      color: iconFg,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 11),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Text(
                                                          '${loan.typeLabel} • ${loan.tenorMonths} bln',
                                                          style: theme.textTheme
                                                              .titleSmall
                                                              ?.copyWith(
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            letterSpacing: -0.1,
                                                          ),
                                                        ),
                                                        const SizedBox(height: 2),
                                                        Text(
                                                          'Mulai ${AppFormatters.monthLabel(loan.startPeriod)}',
                                                          style: theme.textTheme
                                                              .labelSmall
                                                              ?.copyWith(
                                                            color: colors
                                                                .mutedForeground,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  RequestStatusBadge(
                                                    status: loan.status,
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 12),
                                              Text(
                                                AppFormatters.rupiah(
                                                  loan.principalAmount,
                                                ),
                                                style: theme
                                                    .textTheme.titleMedium
                                                    ?.copyWith(
                                                  color:
                                                      theme.colorScheme.primary,
                                                  fontWeight: FontWeight.w800,
                                                  fontFeatures: const [
                                                    FontFeature
                                                        .tabularFigures(),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Wrap(
                                                spacing: 6,
                                                runSpacing: 6,
                                                children: [
                                                  MetaPill(
                                                    icon: Icons.payments_outlined,
                                                    label:
                                                        '${AppFormatters.rupiah(loan.installmentAmount)}/bln',
                                                  ),
                                                  MetaPill(
                                                    icon: Icons.timelapse_rounded,
                                                    label:
                                                        '${loan.tenorMonths} bulan',
                                                  ),
                                                ],
                                              ),
                                              if (loan.status == 'active') ...[
                                                const SizedBox(height: 10),
                                                TweenAnimationBuilder<double>(
                                                  tween: Tween<double>(
                                                    begin: 0.0,
                                                    end: loan.paidProgress,
                                                  ),
                                                  duration: const Duration(
                                                    milliseconds: 650,
                                                  ),
                                                  curve: Curves.easeOutCubic,
                                                  builder:
                                                      (context, value, _) =>
                                                          ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      999,
                                                    ),
                                                    child:
                                                        LinearProgressIndicator(
                                                      value: value,
                                                      minHeight: 7,
                                                      backgroundColor:
                                                          colors.muted,
                                                      color: colors.successFg,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  'Sisa ${AppFormatters.rupiah(loan.remainingAmount)}',
                                                  style: theme
                                                      .textTheme.labelSmall
                                                      ?.copyWith(
                                                    color:
                                                        colors.mutedForeground,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                              const SizedBox(height: 8),
                                              Text(
                                                loan.reason,
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                  color: theme
                                                      .colorScheme.onSurface
                                                      .withValues(alpha: 0.86),
                                                ),
                                              ),
                                              const SizedBox(height: 12),
                                              Container(
                                                padding:
                                                    const EdgeInsets.fromLTRB(
                                                  12,
                                                  12,
                                                  12,
                                                  10,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: colors.muted.withValues(
                                                    alpha: isDark ? 0.45 : 0.6,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(16),
                                                ),
                                                child: _LoanTimeline(
                                                  status: loan.status,
                                                  approverName:
                                                      loan.approverName,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.end,
                                                children: [
                                                  TextButton.icon(
                                                    onPressed: () {
                                                      HapticFeedback
                                                          .selectionClick();
                                                      _showInstallments(
                                                        context,
                                                        loan,
                                                      );
                                                    },
                                                    icon: const Icon(
                                                      Icons
                                                          .calendar_view_month_outlined,
                                                      size: 17,
                                                    ),
                                                    label:
                                                        const Text('Cicilan'),
                                                  ),
                                                  if (loan.canCancel) ...[
                                                    const SizedBox(width: 4),
                                                    TextButton.icon(
                                                      style:
                                                          TextButton.styleFrom(
                                                        foregroundColor:
                                                            errorFg,
                                                      ),
                                                      onPressed: () {
                                                        HapticFeedback
                                                            .lightImpact();
                                                        _confirmCancel(
                                                          context,
                                                          loan,
                                                        );
                                                      },
                                                      icon: const Icon(
                                                        Icons.cancel_outlined,
                                                        size: 17,
                                                      ),
                                                      label: const Text(
                                                        'Batalkan',
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _LoanTimeline extends StatelessWidget {
  const _LoanTimeline({
    required this.status,
    this.approverName,
  });

  final String status;
  final String? approverName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final isDark = theme.brightness == Brightness.dark;
    final s = status.toLowerCase();
    final isRejected = s == 'rejected';
    final errorFg = isDark ? const Color(0xFFFF9CA3) : theme.colorScheme.error;

    final List<({String label, _LoanStepState state})> steps;
    if (s == 'cancelled') {
      steps = const [
        (label: 'Diajukan', state: _LoanStepState.done),
        (label: 'Dibatalkan', state: _LoanStepState.cancelled),
      ];
    } else if (s == 'active') {
      steps = const [
        (label: 'Diajukan', state: _LoanStepState.done),
        (label: 'Finance', state: _LoanStepState.done),
        (label: 'Cicilan', state: _LoanStepState.current),
      ];
    } else if (s == 'paid_off') {
      steps = const [
        (label: 'Diajukan', state: _LoanStepState.done),
        (label: 'Finance', state: _LoanStepState.done),
        (label: 'Lunas', state: _LoanStepState.done),
      ];
    } else if (isRejected) {
      steps = const [
        (label: 'Diajukan', state: _LoanStepState.done),
        (label: 'Ditolak Finance', state: _LoanStepState.failed),
        (label: 'Selesai', state: _LoanStepState.failed),
      ];
    } else {
      steps = const [
        (label: 'Diajukan', state: _LoanStepState.done),
        (label: 'Finance', state: _LoanStepState.current),
        (label: 'Lunas', state: _LoanStepState.upcoming),
      ];
    }

    final summaryText = switch (s) {
      'cancelled' => null,
      'pending' => 'Menunggu persetujuan Tim Finance',
      'active' => approverName != null
          ? 'Disetujui oleh: $approverName (Finance) · Cicilan berjalan'
          : 'Disetujui Tim Finance · Cicilan berjalan',
      'paid_off' => approverName != null
          ? 'Disetujui oleh: $approverName (Finance) · Lunas'
          : 'Pinjaman telah lunas',
      'rejected' => approverName != null
          ? 'Ditolak oleh: $approverName (Finance)'
          : 'Ditolak oleh Tim Finance',
      _ => null,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: List.generate(steps.length * 2 - 1, (index) {
            if (index.isOdd) {
              final leftState = steps[index ~/ 2].state;
              final lineColor = switch (leftState) {
                _LoanStepState.done => colors.successFg.withValues(alpha: 0.65),
                _LoanStepState.failed =>
                  theme.colorScheme.error.withValues(alpha: 0.55),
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
            return _LoanTimelineNode(
              label: step.label,
              state: step.state,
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
                    'pending' => Icons.schedule_rounded,
                    'rejected' => Icons.error_outline_rounded,
                    'paid_off' || 'active' => Icons.verified_outlined,
                    _ => Icons.info_outline_rounded,
                  },
                  size: 13,
                  color: isRejected
                      ? errorFg
                      : s == 'pending'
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
}

enum _LoanStepState { done, current, upcoming, failed, cancelled }

class _LoanTimelineNode extends StatelessWidget {
  const _LoanTimelineNode({
    required this.label,
    required this.state,
  });

  final String label;
  final _LoanStepState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final isDark = theme.brightness == Brightness.dark;

    final (Color bg, Color fg, IconData? icon) = switch (state) {
      _LoanStepState.done => (
          isDark ? const Color(0xFF34D399) : const Color(0xFF10B981),
          isDark ? const Color(0xFF052E1C) : Colors.white,
          Icons.check_rounded,
        ),
      _LoanStepState.current => (
          isDark ? const Color(0xFFFBBF24) : const Color(0xFFF59E0B),
          isDark ? const Color(0xFF3B2400) : Colors.white,
          Icons.schedule_rounded,
        ),
      _LoanStepState.failed => (
          theme.colorScheme.error,
          theme.colorScheme.onError,
          Icons.close_rounded,
        ),
      _LoanStepState.cancelled => (
          colors.mutedForeground.withValues(alpha: 0.55),
          Colors.white,
          Icons.block_rounded,
        ),
      _LoanStepState.upcoming => (
          colors.muted,
          colors.mutedForeground,
          null,
        ),
    };

    final labelColor = switch (state) {
      _LoanStepState.current => colors.warningFg,
      _LoanStepState.done => theme.colorScheme.onSurface,
      _LoanStepState.failed =>
        isDark ? const Color(0xFFFF9CA3) : theme.colorScheme.error,
      _ => colors.mutedForeground,
    };

    return SizedBox(
      width: 78,
      child: Column(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
              boxShadow: state == _LoanStepState.current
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
                  state == _LoanStepState.current || state == _LoanStepState.done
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
