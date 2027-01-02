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
import '../../../../core/widgets/screen_hero_card.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../../approvals/presentation/providers/approval_controller.dart';
import '../../../attendance/presentation/providers/attendance_controller.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/models/notification_models.dart';
import '../providers/notification_controller.dart';

enum AppNotificationTone { info, warning, success, error }

/// Item pengingat lokal real-time (Clock-In/Out, perlu tinjauan, antrean MSS).
class AppNotificationItem {
  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    required this.route,
    required this.icon,
    required this.tone,
    this.isActionable = false,
  });

  final String id;
  final String title;
  final String message;
  final String category;
  final String route;
  final IconData icon;
  final AppNotificationTone tone;
  final bool isActionable;
}

/// Menghimpun pengingat instan ESS/MSS dari state aktif hari ini agar aksi
/// mendesak (belum Clock-In, shift berjalan, antrean persetujuan) tetap
/// mudah dijangkau dari Pusat Notifikasi tanpa menduplikasi riwayat server.
final appNotificationsProvider = Provider<List<AppNotificationItem>>((ref) {
  final user = ref.watch(authControllerProvider).user;
  if (user == null) return const [];

  final items = <AppNotificationItem>[];
  final hasEmp = user.employee != null;

  if (hasEmp) {
    final today = ref.watch(attendanceTodayProvider).value;
    final rec = today?.record;
    if (today != null) {
      if (rec == null || !rec.hasClockedIn) {
        items.add(
          const AppNotificationItem(
            id: 'att-clock-in',
            title: 'Pengingat Clock-In',
            message: 'Anda belum melakukan absensi masuk hari ini.',
            category: 'Absensi',
            route: '${AppRoutes.attendanceClock}?mode=in',
            icon: Icons.login_rounded,
            tone: AppNotificationTone.warning,
            isActionable: true,
          ),
        );
      } else if (!rec.hasClockedOut) {
        items.add(
          AppNotificationItem(
            id: 'att-clock-out',
            title: 'Shift Sedang Berjalan',
            message:
                'Clock-in tercatat pukul ${AppFormatters.isoClockTime(rec.clockInAt)}. Jangan lupa clock-out saat selesai.',
            category: 'Absensi',
            route: '${AppRoutes.attendanceClock}?mode=out',
            icon: Icons.logout_rounded,
            tone: AppNotificationTone.info,
          ),
        );
      }

      if (rec?.needsReview == true) {
        items.add(
          const AppNotificationItem(
            id: 'att-review',
            title: 'Absensi Perlu Tinjauan HR',
            message: 'Kehadiran hari ini ditandai untuk ditinjau tim HR.',
            category: 'Absensi',
            route: AppRoutes.home,
            icon: Icons.flag_rounded,
            tone: AppNotificationTone.error,
            isActionable: true,
          ),
        );
      }
    }
  }

  if (user.permissions.approveTeam) {
    final queue = ref.watch(approvalsQueueProvider).value;
    if (queue != null && queue.totalCount > 0) {
      final parts = <String>[
        if (queue.leaves.isNotEmpty) '${queue.leaves.length} cuti',
        if (queue.overtimes.isNotEmpty) '${queue.overtimes.length} lembur',
        if (queue.reimbursements.isNotEmpty)
          '${queue.reimbursements.length} reimbursement',
      ];
      items.add(
        AppNotificationItem(
          id: 'mss-approvals',
          title: '${queue.totalCount} Pengajuan Menunggu Persetujuan',
          message: 'Perlu ditindaklanjuti: ${parts.join(', ')}.',
          category: 'Persetujuan',
          route: AppRoutes.approvals,
          icon: Icons.fact_check_outlined,
          tone: AppNotificationTone.warning,
          isActionable: true,
        ),
      );
    }
  }

  return items;
});

final actionableNotificationCountProvider = Provider<int>((ref) {
  return ref
      .watch(appNotificationsProvider)
      .where((e) => e.isActionable)
      .length;
});

/// Pusat Notifikasi tersinkron 2-arah dengan inbox lonceng web KaryaHR
/// (`GET /api/v1/notifications`) ditambah pengingat cepat ESS/MSS hari ini.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _markingAll = false;
  bool _clearing = false;
  bool _loadingMore = false;

  Future<void> _onRefresh() async {
    final user = ref.read(authControllerProvider).user;
    await Future.wait([
      ref.read(serverNotificationsProvider.notifier).refresh(),
      if (user?.employee != null)
        ref.read(attendanceTodayProvider.notifier).refresh(),
    ]);
    if (user?.permissions.approveTeam == true) {
      ref.invalidate(approvalsQueueProvider);
    }
  }

  Future<void> _openNotification(ServerNotificationItem item) async {
    final user = ref.read(authControllerProvider).user;
    final messenger = ScaffoldMessenger.of(context);

    if (item.isUnread) {
      try {
        await ref.read(serverNotificationsProvider.notifier).markRead(item);
      } on ApiException catch (e) {
        if (!mounted) return;
        messenger.showSnackBar(SnackBar(content: Text(e.message)));
      } catch (_) {
        // Tetap arahkan pengguna bila navigasi masih relevan.
      }
    }

    if (!mounted) return;
    final route = resolveNotificationMobileRoute(
      item.linkUrl,
      canApproveTeam: user?.permissions.approveTeam ?? false,
      hasEmployee: user?.employee != null,
    );

    if (route == null) {
      if (isTwoFactorWebOnlyNotification(item)) {
        await _showTwoFactorWebOnlySheet();
        return;
      }
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Notifikasi ditandai dibaca. Detail menu ini tersedia di KaryaHR versi web.',
          ),
        ),
      );
      return;
    }

    if (route == AppRoutes.notifications) return;
    if (route == AppRoutes.home) {
      if (context.canPop()) context.pop();
      return;
    }

    await context.push(route);
    if (mounted) {
      await ref.read(serverNotificationsProvider.notifier).refresh();
    }
  }

  Future<void> _showTwoFactorWebOnlySheet() async {
    final openSettings = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      backgroundColor: context.colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final colors = sheetContext.colors;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colors.infoBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.security_rounded,
                        color: colors.infoFg,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Pengaturan 2FA Tersedia di Web',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Autentikasi dua faktor (2FA) saat ini hanya dapat diaktifkan melalui portal web KaryaHR (Pengaturan → Keamanan).',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.mutedForeground,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Di aplikasi mobile, Anda dapat mengaktifkan Kunci Aplikasi (biometrik/PIN) pada menu Pengaturan sebagai lapisan keamanan tambahan.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.mutedForeground,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () => Navigator.of(sheetContext).pop(false),
                  child: const Text('Mengerti'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () => Navigator.of(sheetContext).pop(true),
                  child: const Text('Buka Pengaturan Mobile'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (openSettings == true && mounted) {
      await context.push(AppRoutes.settings);
      if (mounted) {
        await ref.read(serverNotificationsProvider.notifier).refresh();
      }
    }
  }

  Future<void> _toggleRead(ServerNotificationItem item) async {
    HapticFeedback.selectionClick();
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (item.isUnread) {
        await ref.read(serverNotificationsProvider.notifier).markRead(item);
      } else {
        await ref.read(serverNotificationsProvider.notifier).markUnread(item);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Gagal memperbarui status notifikasi. Coba lagi.'),
        ),
      );
    }
  }

  Future<void> _handleMarkAllRead() async {
    if (_markingAll) return;
    HapticFeedback.lightImpact();
    setState(() => _markingAll = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final updated =
          await ref.read(serverNotificationsProvider.notifier).markAllRead();
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            updated > 0
                ? '$updated notifikasi ditandai sudah dibaca.'
                : 'Semua notifikasi sudah dibaca.',
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Gagal menandai semua notifikasi. Coba lagi.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  Future<void> _handleClearRead(int readCount) async {
    if (_clearing || readCount <= 0) return;
    final confirmed = await showConfirmBottomSheet(
      context,
      title: 'Bersihkan notifikasi terbaca?',
      message:
          'Sebanyak $readCount notifikasi yang sudah dibaca akan dihapus dari kotak masuk Anda di mobile dan web.',
      confirmLabel: 'Bersihkan',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _clearing = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result =
          await ref.read(serverNotificationsProvider.notifier).clearRead();
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(result.message)));
    } on ApiException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Gagal membersihkan notifikasi terbaca. Coba lagi.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _clearing = false);
    }
  }

  Future<void> _handleLoadMore() async {
    if (_loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      await ref.read(serverNotificationsProvider.notifier).loadMore();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final localReminders = ref.watch(appNotificationsProvider);
    final filterState = ref.watch(notificationFilterProvider);
    final pageAsync = ref.watch(serverNotificationsProvider);
    final theme = Theme.of(context);
    final colors = context.colors;
    final unreadCount = pageAsync.value?.unreadCount ?? 0;
    final readCount = pageAsync.value?.readCountInLoaded ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          if (unreadCount > 0)
            IconButton(
              onPressed: _markingAll ? null : _handleMarkAllRead,
              tooltip: _markingAll
                  ? 'Memproses…'
                  : 'Tandai semua sudah dibaca',
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              icon: _markingAll
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.done_all_rounded),
            ),
          if (readCount > 0)
            IconButton(
              onPressed:
                  _clearing ? null : () => _handleClearRead(readCount),
              tooltip: _clearing
                  ? 'Membersihkan…'
                  : 'Bersihkan notifikasi terbaca',
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              icon: _clearing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      body: AppRefreshIndicator(
        onRefresh: _onRefresh,
        child: ListView(
          physics: appRefreshPhysics,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            // Pengingat instan ESS/MSS (hanya tampil jika ada item aktif hari ini)
            if (localReminders.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
                child: Text(
                  'PERLU PERHATIAN HARI INI',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.mutedForeground,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              ...localReminders.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _LocalReminderCard(item: item),
                ),
              ),
              const SizedBox(height: 6),
            ],

            // Filter status: Semua vs Belum Dibaca (N)
            Row(
              children: [
                _FilterPill(
                  label: 'Semua',
                  selected: filterState.filter == 'all',
                  onTap: () => ref
                      .read(notificationFilterProvider.notifier)
                      .setFilter('all'),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: unreadCount > 0
                      ? 'Belum Dibaca ($unreadCount)'
                      : 'Belum Dibaca',
                  selected: filterState.filter == 'unread',
                  onTap: () => ref
                      .read(notificationFilterProvider.notifier)
                      .setFilter('unread'),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Strip filter tipe notifikasi (selaras dengan web)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: notificationTypeFilters.map((tf) {
                  final active = filterState.type == tf.key;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ref
                            .read(notificationFilterProvider.notifier)
                            .setType(tf.key);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: active
                                  ? theme.colorScheme.primary
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                        child: Text(
                          tf.label,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight:
                                active ? FontWeight.w700 : FontWeight.w500,
                            color: active
                                ? theme.colorScheme.onSurface
                                : colors.mutedForeground,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            Divider(height: 1, color: colors.border),
            const SizedBox(height: 14),

            // Daftar notifikasi persisten dari server
            pageAsync.when(
              loading: () => const _NotificationSkeletonList(),
              error: (error, _) => _NotificationErrorCard(
                message: error is ApiException
                    ? error.message
                    : 'Gagal memuat notifikasi dari server. Periksa koneksi lalu coba lagi.',
                onRetry: () =>
                    ref.read(serverNotificationsProvider.notifier).refresh(),
              ),
              data: (page) {
                if (page.items.isEmpty) {
                  return BalancedEmptyCard(
                    icon: filterState.filter == 'unread'
                        ? Icons.done_all_rounded
                        : Icons.notifications_none_rounded,
                    tintBg: filterState.filter == 'unread'
                        ? colors.successBg
                        : colors.infoBg,
                    tintFg: filterState.filter == 'unread'
                        ? colors.successFg
                        : colors.infoFg,
                    title: filterState.filter == 'unread'
                        ? 'Semua notifikasi sudah dibaca'
                        : 'Tidak ada notifikasi',
                    description: filterState.filter == 'unread'
                        ? 'Tidak ada pemberitahuan baru yang tertunda di mobile maupun web.'
                        : 'Pengumuman, keputusan pengajuan, dan pengingat otomatis akan tampil di sini.',
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (int i = 0; i < page.items.length; i++) ...[
                            if (i > 0) Divider(height: 1, color: colors.border),
                            _ServerNotificationRow(
                              item: page.items[i],
                              onTap: () => _openNotification(page.items[i]),
                              onToggleRead: () => _toggleRead(page.items[i]),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (page.meta.hasMore) ...[
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: _loadingMore ? null : _handleLoadMore,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                        ),
                        child: Text(
                          _loadingMore ? 'Memuat…' : 'Muat lebih banyak',
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? theme.colorScheme.primary : colors.card,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? theme.colorScheme.primary : colors.border,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: selected
                    ? theme.colorScheme.onPrimary
                    : theme.colorScheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LocalReminderCard extends StatelessWidget {
  const _LocalReminderCard({required this.item});

  final AppNotificationItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final (Color bg, Color fg) = switch (item.tone) {
      AppNotificationTone.success => (colors.successBg, colors.successFg),
      AppNotificationTone.warning => (colors.warningBg, colors.warningFg),
      AppNotificationTone.error => (
          theme.colorScheme.error.withValues(alpha: 0.14),
          theme.brightness == Brightness.dark
              ? const Color(0xFFFF9CA3)
              : theme.colorScheme.error,
        ),
      AppNotificationTone.info => (colors.infoBg, colors.infoFg),
    };

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          if (item.route == AppRoutes.home) {
            if (context.canPop()) context.pop();
          } else {
            context.push(item.route);
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(item.icon, size: 20, color: fg),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (item.isActionable)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: fg,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.message,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: colors.mutedForeground,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServerNotificationRow extends StatelessWidget {
  const _ServerNotificationRow({
    required this.item,
    required this.onTap,
    required this.onToggleRead,
  });

  final ServerNotificationItem item;
  final VoidCallback onTap;
  final VoidCallback onToggleRead;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final icon = switch (item.type) {
      'announcement' => Icons.campaign_outlined,
      'task' => Icons.check_box_outlined,
      'reprimand' => Icons.warning_amber_rounded,
      'onboarding' => Icons.checklist_rounded,
      'poll' => Icons.bar_chart_rounded,
      _ => Icons.notifications_outlined,
    };
    final isUnread = item.isUnread;
    final iconColor = item.type == 'reprimand'
        ? (theme.brightness == Brightness.dark
            ? const Color(0xFFFF9CA3)
            : theme.colorScheme.error)
        : theme.colorScheme.primary;
    final createdLabel = AppFormatters.dateTimeShort(item.createdAt);

    return AnimatedContainer(
      duration: disableAnim ? Duration.zero : const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      color: isUnread
          ? theme.colorScheme.primary.withValues(alpha: 0.06)
          : Colors.transparent,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 1),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: colors.card,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: colors.border),
                      ),
                      child: Icon(icon, size: 18, color: iconColor),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Text(
                                  item.title,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: isUnread
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (isUnread) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.infoBg,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    'Baru',
                                    style:
                                        theme.textTheme.labelSmall?.copyWith(
                                      color: colors.infoFg,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (item.body != null &&
                              item.body!.trim().isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              item.body!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.mutedForeground,
                              ),
                            ),
                          ],
                          if (createdLabel.isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Text(
                              createdLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.mutedForeground,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Ikon amplop terbuka / tertutup (selaras dengan web KaryaHR)
          Padding(
            padding: const EdgeInsets.only(top: 6, right: 4),
            child: IconButton(
              onPressed: onToggleRead,
              tooltip:
                  isUnread ? 'Tandai sudah dibaca' : 'Tandai belum dibaca',
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              icon: Icon(
                isUnread
                    ? Icons.mark_email_read_outlined
                    : Icons.mark_email_unread_outlined,
                size: 20,
                color: isUnread
                    ? theme.colorScheme.primary
                    : colors.mutedForeground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationSkeletonList extends StatelessWidget {
  const _NotificationSkeletonList();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Card(
      child: Column(
        children: List.generate(3, (i) {
          return Column(
            children: [
              if (i > 0) Divider(height: 1, color: colors.border),
              const Padding(
                padding: EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 34, height: 34, borderRadius: 10),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonBox(width: 160, height: 14),
                          SizedBox(height: 8),
                          SkeletonBox(width: double.infinity, height: 12),
                          SizedBox(height: 6),
                          SkeletonBox(width: 96, height: 10),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _NotificationErrorCard extends StatelessWidget {
  const _NotificationErrorCard({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 32,
              color: colors.mutedForeground,
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.mutedForeground,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
