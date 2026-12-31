import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/security/biometric_gate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_refresh_indicator.dart';
import '../../../../core/widgets/request_status_badge.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../providers/payslip_controller.dart';

/// Daftar Slip Gaji owner-only dengan nominal tersensor secara default.
class PayslipsScreen extends ConsumerWidget {
  const PayslipsScreen({super.key});

  String _formatNominal(int amount, bool visible) =>
      visible ? AppFormatters.rupiah(amount) : 'Rp •••••••';

  Future<void> _toggleVisibility(
    BuildContext context,
    WidgetRef ref,
    bool currentlyVisible,
  ) async {
    if (currentlyVisible) {
      ref.read(payslipVisibilityProvider.notifier).setVisible(false);
      return;
    }

    final status = await ref.read(biometricGateProvider).authenticate(
          reason: 'Verifikasi identitas untuk menampilkan nominal slip gaji.',
        );
    if (!context.mounted) return;

    if (status == BiometricAuthStatus.cancelled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Verifikasi dibatalkan.')),
      );
      return;
    }

    ref.read(payslipVisibilityProvider.notifier).setVisible(true);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payslipsAsync = ref.watch(payslipsListProvider);
    final isVisible = ref.watch(payslipVisibilityProvider);
    final theme = Theme.of(context);
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Slip Gaji'),
        actions: [
          IconButton(
            onPressed: () => _toggleVisibility(context, ref, isVisible),
            tooltip: isVisible ? 'Sembunyikan nominal' : 'Tampilkan nominal',
            icon: Icon(
              isVisible
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
          ),
        ],
      ),
      body: payslipsAsync.when(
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
                      : 'Gagal memuat daftar slip gaji.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () => ref.invalidate(payslipsListProvider),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (items) => AppRefreshIndicator(
          onRefresh: () async {
            ref.invalidate(payslipsListProvider);
            await ref.read(payslipsListProvider.future);
          },
          child: ListView(
            physics: appRefreshPhysics,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.infoBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.lock_outline_rounded, size: 18, color: colors.infoFg),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Slip gaji hanya dapat dilihat oleh pemilik akun dan tidak disimpan di cache perangkat.',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.infoFg,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: () => context.push(AppRoutes.bupot),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: colors.accent,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.description_outlined,
                            size: 20,
                            color: colors.accentForeground,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Bukti Potong 1721-A1',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'Ringkasan PPh 21 tahunan & ekspor PDF',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colors.mutedForeground,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: colors.mutedForeground,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (items.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 36,
                      horizontal: 20,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.payments_outlined,
                          size: 36,
                          color: colors.mutedForeground,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Belum ada slip gaji yang difinalisasi.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () =>
                            context.push('${AppRoutes.payslips}/${item.publicId}'),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.label,
                                      style:
                                          theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  RequestStatusBadge(status: item.status),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                [
                                  AppFormatters.monthLabel(item.periodKey),
                                  if (item.payDate != null)
                                    'Bayar ${AppFormatters.dateShortWithDay(item.payDate!)}',
                                ].join(' • '),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colors.mutedForeground,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Gaji Bersih (Take Home Pay)',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: colors.mutedForeground,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _formatNominal(
                                            item.takeHomePay,
                                            isVisible,
                                          ),
                                          style: theme.textTheme.titleLarge
                                              ?.copyWith(
                                            color: theme.colorScheme.primary,
                                            fontWeight: FontWeight.w700,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    color: colors.mutedForeground,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
