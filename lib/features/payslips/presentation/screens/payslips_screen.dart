import 'package:flutter/services.dart';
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
import '../../../../core/widgets/screen_hero_card.dart';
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
    HapticFeedback.selectionClick();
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
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Slip Gaji'),
        actions: [
          IconButton(
            onPressed: () => _toggleVisibility(context, ref, isVisible),
            tooltip: isVisible ? 'Sembunyikan nominal' : 'Tampilkan nominal',
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: Icon(
                isVisible
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                key: ValueKey(isVisible),
              ),
            ),
          ),
        ],
      ),
      body: payslipsAsync.when(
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
              ScreenHeroCard(
                watermarkIcon: Icons.shield_outlined,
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
                            Icons.lock_outline_rounded,
                            size: 16,
                            color: Color(0xFF9FE8DB),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            'Privat & Terlindungi',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: Colors.white.withValues(alpha: 0.92),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            isVisible ? 'Terbuka' : 'Tersensor',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Slip gaji hanya dapat dibuka oleh pemilik akun dan tidak disimpan di cache perangkat.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.82),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: HeroStatChip(
                            label: 'Slip Tersedia',
                            value: '${items.length} periode',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: HeroStatChip(
                            label: 'Proteksi',
                            value: 'Biometrik / PIN',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              StaggeredEntrance(
                index: 0,
                child: PressableScale(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color.alphaBlend(
                            colors.accent
                                .withValues(alpha: isDark ? 0.24 : 0.42),
                            colors.card,
                          ),
                          colors.card,
                        ],
                      ),
                      border: Border.all(
                        color: colors.border
                            .withValues(alpha: isDark ? 0.45 : 0.30),
                        width: 0.75,
                      ),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          context.push(AppRoutes.bupot);
                        },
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
                                      style:
                                          theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      'Ringkasan PPh 21 tahunan & ekspor PDF',
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: colors.mutedForeground,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: colors.muted,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 14,
                                  color: colors.mutedForeground,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    Text(
                      'Riwayat Slip Gaji',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const Spacer(),
                    if (items.isNotEmpty)
                      Text(
                        '${items.length} periode',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.mutedForeground,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              if (items.isEmpty)
                BalancedEmptyCard(
                  icon: Icons.payments_outlined,
                  tintBg: colors.successBg,
                  tintFg: colors.successFg,
                  title: 'Belum Ada Slip Gaji',
                  description:
                      'Slip gaji bulanan akan tampil di sini secara otomatis setelah difinalisasi oleh tim Payroll.',
                )
              else
                ...List.generate(items.length, (index) {
                  final item = items[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: StaggeredEntrance(
                      index: index + 1,
                      child: PressableScale(
                        child: Card(
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              context
                                  .push('${AppRoutes.payslips}/${item.publicId}');
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(9),
                                        decoration: BoxDecoration(
                                          color: colors.successBg,
                                          borderRadius:
                                              BorderRadius.circular(13),
                                        ),
                                        child: Icon(
                                          Icons.payments_outlined,
                                          size: 19,
                                          color: colors.successFg,
                                        ),
                                      ),
                                      const SizedBox(width: 11),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.label,
                                              style: theme.textTheme.titleSmall
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: -0.1,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              [
                                                AppFormatters.monthLabel(
                                                  item.periodKey,
                                                ),
                                                if (item.payDate != null)
                                                  'Bayar ${AppFormatters.dateShortWithDay(item.payDate!)}',
                                              ].join(' • '),
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color: colors.mutedForeground,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      RequestStatusBadge(status: item.status),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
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
                                            AnimatedSwitcher(
                                              duration: const Duration(
                                                milliseconds: 220,
                                              ),
                                              child: Text(
                                                _formatNominal(
                                                  item.takeHomePay,
                                                  isVisible,
                                                ),
                                                key: ValueKey(
                                                  '${item.publicId}-$isVisible',
                                                ),
                                                style: theme
                                                    .textTheme.titleLarge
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
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        width: 28,
                                        height: 28,
                                        decoration: BoxDecoration(
                                          color: colors.muted,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.arrow_forward_rounded,
                                          size: 14,
                                          color: colors.mutedForeground,
                                        ),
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
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}
