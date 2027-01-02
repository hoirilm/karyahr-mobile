import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/attachment_picker.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_refresh_indicator.dart';
import '../../../../core/widgets/confirm_bottom_sheet.dart';
import '../../../../core/widgets/screen_hero_card.dart';
import '../../../../core/widgets/secure_attachment_preview.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../data/company_repository.dart';
import '../../data/models/company_models.dart';
import '../providers/company_controller.dart';

const List<({String key, String label, IconData icon})> _companyTabs = [
  (key: 'pengumuman', label: 'Pengumuman', icon: Icons.campaign_outlined),
  (key: 'dokumen', label: 'Dokumen', icon: Icons.folder_outlined),
  (key: 'polling', label: 'Polling', icon: Icons.bar_chart_rounded),
  (key: 'tugas', label: 'Tugas', icon: Icons.check_box_outlined),
  (key: 'onboarding', label: 'Onboarding', icon: Icons.checklist_rounded),
  (key: 'aset', label: 'Aset', icon: Icons.devices_other_outlined),
  (key: 'sp', label: 'SP & Teguran', icon: Icons.warning_amber_rounded),
];

/// Hub Perusahaan ESS (Pengumuman, Dokumen, Polling, Tugas, Onboarding, Aset,
/// dan SP & Teguran) yang tersinkron langsung dengan web KaryaHR.
class CompanyHubScreen extends ConsumerStatefulWidget {
  const CompanyHubScreen({super.key, this.initialTab = 'pengumuman'});

  final String initialTab;

  @override
  ConsumerState<CompanyHubScreen> createState() => _CompanyHubScreenState();
}

class _CompanyHubScreenState extends ConsumerState<CompanyHubScreen> {
  late String _tab;

  @override
  void initState() {
    super.initState();
    _tab = _companyTabs.any((t) => t.key == widget.initialTab)
        ? widget.initialTab
        : 'pengumuman';
  }

  @override
  void didUpdateWidget(covariant CompanyHubScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab &&
        _companyTabs.any((t) => t.key == widget.initialTab)) {
      _tab = widget.initialTab;
    }
  }

  void _selectTab(String key) {
    if (_tab == key) return;
    HapticFeedback.selectionClick();
    setState(() => _tab = key);
  }

  Future<void> _refreshAll() async {
    ref.invalidate(companyOverviewProvider);
    final tabFuture = switch (_tab) {
      'pengumuman' => () {
          ref.invalidate(announcementsProvider);
          return ref.read(announcementsProvider.future);
        }(),
      'dokumen' => () {
          ref.invalidate(companyFilesProvider);
          return ref.read(companyFilesProvider.future);
        }(),
      'polling' => () {
          ref.invalidate(pollsProvider);
          return ref.read(pollsProvider.future);
        }(),
      'tugas' => () {
          ref.invalidate(companyTasksProvider);
          return ref.read(companyTasksProvider.future);
        }(),
      'onboarding' => () {
          ref.invalidate(onboardingOverviewProvider);
          return ref.read(onboardingOverviewProvider.future);
        }(),
      'aset' => () {
          ref.invalidate(companyAssetsProvider);
          return ref.read(companyAssetsProvider.future);
        }(),
      _ => () {
          ref.invalidate(reprimandsProvider);
          return ref.read(reprimandsProvider.future);
        }(),
    };
    try {
      await Future.wait([
        ref.read(companyOverviewProvider.future),
        tabFuture,
      ]);
    } catch (_) {
      // Error tampil di masing-masing tab provider.
    }
  }

  @override
  Widget build(BuildContext context) {
    final overview =
        ref.watch(companyOverviewProvider).value ?? const CompanyOverview();
    final theme = Theme.of(context);
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text('Perusahaan')),
      body: AppRefreshIndicator(
        onRefresh: _refreshAll,
        child: ListView(
          physics: appRefreshPhysics,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            ScreenHeroCard(
              watermarkIcon: Icons.apartment_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'HUB PERUSAHAAN',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.9,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${overview.totalAttention}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'perlu perhatian',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _selectTab('pengumuman'),
                          child: HeroStatChip(
                            label: 'Info',
                            value: '${overview.unreadAnnouncements}',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _selectTab('polling'),
                          child: HeroStatChip(
                            label: 'Polling',
                            value: '${overview.activePolls}',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _selectTab('tugas'),
                          child: HeroStatChip(
                            label: 'Tugas',
                            value: '${overview.openTasks}',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => _selectTab('onboarding'),
                          child: HeroStatChip(
                            label: 'Onboard',
                            value: '${overview.pendingOnboarding}',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _companyTabs.map((t) {
                  final active = _tab == t.key;
                  return Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => _selectTab(t.key),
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
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              t.icon,
                              size: 16,
                              color: active
                                  ? theme.colorScheme.primary
                                  : colors.mutedForeground,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              t.label,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight:
                                    active ? FontWeight.w700 : FontWeight.w500,
                                color: active
                                    ? theme.colorScheme.onSurface
                                    : colors.mutedForeground,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            Divider(height: 1, color: colors.border),
            const SizedBox(height: 14),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeOutCubic,
              child: KeyedSubtree(
                key: ValueKey(_tab),
                child: switch (_tab) {
                  'pengumuman' => const _AnnouncementsTab(),
                  'dokumen' => const _DocumentsTab(),
                  'polling' => const _PollsTab(),
                  'tugas' => const _TasksTab(),
                  'onboarding' => const _OnboardingTab(),
                  'aset' => const _AssetsTab(),
                  _ => const _ReprimandsTab(),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabSkeleton extends StatelessWidget {
  const _TabSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        3,
        (_) => const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 170, height: 14),
                  SizedBox(height: 8),
                  SkeletonBox(width: double.infinity, height: 12),
                  SizedBox(height: 6),
                  SkeletonBox(width: 110, height: 10),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabError extends StatelessWidget {
  const _TabError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final msg = error is ApiException
        ? (error as ApiException).message
        : 'Gagal memuat data. Periksa koneksi lalu coba lagi.';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              msg,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.colors.mutedForeground,
                  ),
            ),
            const SizedBox(height: 10),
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

class _AnnouncementsTab extends ConsumerWidget {
  const _AnnouncementsTab();

  Future<void> _openAnnouncement(
    BuildContext context,
    WidgetRef ref,
    AnnouncementItem item,
  ) async {
    if (!item.isRead) {
      try {
        await ref.read(companyRepositoryProvider).markAnnouncementRead(item.id);
        ref.invalidate(announcementsProvider);
        ref.invalidate(companyOverviewProvider);
      } catch (_) {
        // Tetap tampilkan isi pengumuman.
      }
    }
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: context.colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final colors = sheetContext.colors;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    MetaPill(
                      icon: item.isPinned
                          ? Icons.push_pin_rounded
                          : Icons.campaign_outlined,
                      label: item.categoryLabel,
                    ),
                    const Spacer(),
                    Text(
                      AppFormatters.dateTimeShort(item.publishedAt),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.mutedForeground,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  item.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Oleh ${item.creatorName}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.mutedForeground,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  item.body,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                ),
                if (item.attachment != null) ...[
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () => showSecureAttachmentSheet(
                      sheetContext,
                      ref,
                      title: item.title,
                      attachmentId: item.attachment!.id,
                      mimeType: item.attachment!.mimeType,
                      fileName: item.attachment!.name,
                    ),
                    icon: const Icon(Icons.attachment_rounded, size: 18),
                    label: Text(
                      item.attachment!.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(announcementsProvider);
    final colors = context.colors;
    final theme = Theme.of(context);

    return dataAsync.when(
      loading: () => const _TabSkeleton(),
      error: (e, _) => _TabError(
        error: e,
        onRetry: () => ref.invalidate(announcementsProvider),
      ),
      data: (items) {
        if (items.isEmpty) {
          return BalancedEmptyCard(
            icon: Icons.campaign_outlined,
            tintBg: colors.infoBg,
            tintFg: colors.infoFg,
            title: 'Belum ada pengumuman',
            description:
                'Info kebijakan, jadwal libur, dan pengumuman HR akan tampil di sini.',
          );
        }
        return Column(
          children: items.map((item) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _openAnnouncement(context, ref, item),
                  child: Container(
                    color: !item.isRead
                        ? theme.colorScheme.primary.withValues(alpha: 0.05)
                        : null,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.title,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: item.isRead
                                      ? FontWeight.w600
                                      : FontWeight.w800,
                                ),
                              ),
                            ),
                            if (!item.isRead)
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
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colors.infoFg,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            MetaPill(
                              icon: item.isPinned
                                  ? Icons.push_pin_rounded
                                  : Icons.label_outline_rounded,
                              label: item.categoryLabel,
                            ),
                            Text(
                              AppFormatters.dateTimeShort(item.publishedAt),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.mutedForeground,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _DocumentsTab extends ConsumerWidget {
  const _DocumentsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(companyFilesProvider);
    final colors = context.colors;
    final theme = Theme.of(context);

    return dataAsync.when(
      loading: () => const _TabSkeleton(),
      error: (e, _) => _TabError(
        error: e,
        onRetry: () => ref.invalidate(companyFilesProvider),
      ),
      data: (items) {
        if (items.isEmpty) {
          return BalancedEmptyCard(
            icon: Icons.folder_outlined,
            tintBg: colors.infoBg,
            tintFg: colors.infoFg,
            title: 'Belum ada dokumen',
            description:
                'SOP, kebijakan perusahaan, dan buku pegangan karyawan akan tampil di sini.',
          );
        }
        return Column(
          children: items.map((file) {
            final att = file.attachment;
            final isPdf = att != null &&
                ((att.mimeType ?? '') == 'application/pdf' ||
                    att.name.toLowerCase().endsWith('.pdf'));
            final sizeLabel = att != null && att.sizeBytes > 0
                ? ' • ${(att.sizeBytes / 1024).ceil()} KB'
                : '';

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: att == null
                      ? null
                      : () => showSecureAttachmentSheet(
                            context,
                            ref,
                            title: file.title,
                            subtitle: file.categoryLabel,
                            attachmentId: att.id,
                            mimeType: att.mimeType,
                            fileName: att.name,
                          ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: colors.infoBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            isPdf
                                ? Icons.picture_as_pdf_outlined
                                : Icons.description_outlined,
                            color: colors.infoFg,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                file.title,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${file.categoryLabel}'
                                '${file.version != null ? ' • v${file.version}' : ''}'
                                '$sizeLabel',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.mutedForeground,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              if (att != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  isPdf
                                      ? 'Ketuk untuk buka / unduh PDF'
                                      : 'Ketuk untuk lihat lampiran',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Icon(
                          att != null
                              ? Icons.download_outlined
                              : Icons.chevron_right_rounded,
                          color: att != null
                              ? theme.colorScheme.primary
                              : colors.mutedForeground,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _PollsTab extends ConsumerWidget {
  const _PollsTab();

  Future<void> _vote(
    BuildContext context,
    WidgetRef ref,
    PollItem poll,
    int optionId,
  ) async {
    HapticFeedback.selectionClick();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final msg = await ref
          .read(companyRepositoryProvider)
          .votePoll(pollId: poll.id, optionId: optionId);
      ref.invalidate(pollsProvider);
      ref.invalidate(companyOverviewProvider);
      if (!context.mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(msg)));
    } on ApiException catch (e) {
      if (!context.mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(pollsProvider);
    final colors = context.colors;
    final theme = Theme.of(context);

    return dataAsync.when(
      loading: () => const _TabSkeleton(),
      error: (e, _) =>
          _TabError(error: e, onRetry: () => ref.invalidate(pollsProvider)),
      data: (items) {
        if (items.isEmpty) {
          return BalancedEmptyCard(
            icon: Icons.bar_chart_rounded,
            tintBg: colors.infoBg,
            tintFg: colors.infoFg,
            title: 'Belum ada polling aktif',
            description:
                'Polling atau survei internal dari HR akan tampil di sini.',
          );
        }
        return Column(
          children: items.map((poll) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              poll.question,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          MetaPill(
                            icon: poll.isActive
                                ? Icons.how_to_vote_outlined
                                : Icons.lock_outline_rounded,
                            label: poll.isActive ? 'Aktif' : 'Ditutup',
                          ),
                        ],
                      ),
                      if (poll.description != null &&
                          poll.description!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          poll.description!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      ...poll.options.map((opt) {
                        final selected = poll.myOptionId == opt.id;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: poll.isActive
                                ? () => _vote(context, ref, poll, opt.id)
                                : null,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selected
                                      ? theme.colorScheme.primary
                                      : colors.border,
                                  width: selected ? 1.5 : 1,
                                ),
                                color: selected
                                    ? theme.colorScheme.primary
                                        .withValues(alpha: 0.08)
                                    : null,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          opt.label,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            fontWeight: selected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${opt.percentage.toStringAsFixed(opt.percentage == opt.percentage.roundToDouble() ? 0 : 1)}%',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(99),
                                    child: LinearProgressIndicator(
                                      minHeight: 5,
                                      value: (opt.percentage / 100)
                                          .clamp(0.0, 1.0),
                                      backgroundColor: colors.muted,
                                      color: selected
                                          ? theme.colorScheme.primary
                                          : colors.mutedForeground
                                              .withValues(alpha: 0.5),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                      Text(
                        '${poll.totalVotes} suara'
                        '${poll.isAnonymous ? ' • Anonim' : ''}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.mutedForeground,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

const List<({String key, String label, String shortLabel})> _taskStages = [
  (key: 'todo', label: 'Belum Mulai', shortLabel: 'Belum'),
  (key: 'in_progress', label: 'Dikerjakan', shortLabel: 'Dikerjakan'),
  (key: 'in_review', label: 'Menunggu Review', shortLabel: 'Review'),
  (key: 'done', label: 'Selesai', shortLabel: 'Selesai'),
];

class _TasksTab extends ConsumerStatefulWidget {
  const _TasksTab();

  @override
  ConsumerState<_TasksTab> createState() => _TasksTabState();
}

class _TasksTabState extends ConsumerState<_TasksTab> {
  final _searchCtrl = TextEditingController();
  String _stageFilter = 'all';
  String _priorityFilter = 'all';
  bool _onlyMine = false;
  String _query = '';
  String? _updatingTaskId;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Color _stageColor(BuildContext context, String status) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return switch (status) {
      'done' => colors.successFg,
      'in_review' => colors.warningFg,
      'in_progress' => theme.colorScheme.primary,
      _ => colors.mutedForeground,
    };
  }

  Color _stageBg(BuildContext context, String status) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return switch (status) {
      'done' => colors.successBg,
      'in_review' => colors.warningBg,
      'in_progress' => theme.colorScheme.primary.withValues(alpha: 0.12),
      _ => colors.muted,
    };
  }

  Future<void> _setStatus(CompanyTaskItem task, String nextStatus) async {
    if (task.status == nextStatus ||
        !task.canUpdateStatus ||
        _updatingTaskId != null) {
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _updatingTaskId = task.id);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final msg = await ref
          .read(companyRepositoryProvider)
          .updateTaskStatus(taskId: task.id, status: nextStatus);
      ref.invalidate(companyTasksProvider);
      ref.invalidate(companyOverviewProvider);
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(msg)));
    } on ApiException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _updatingTaskId = null);
    }
  }

  Future<void> _openDetailSheet(CompanyTaskItem task) async {
    final theme = Theme.of(context);
    final colors = context.colors;
    final dueColor = task.isOverdue
        ? (theme.brightness == Brightness.dark
            ? const Color(0xFFFF9CA3)
            : theme.colorScheme.error)
        : (task.isDueSoon ? colors.warningFg : colors.mutedForeground);

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _stageBg(sheetContext, task.status),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      task.statusLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: _stageColor(sheetContext, task.status),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  MetaPill(
                    icon: Icons.flag_outlined,
                    label: 'Prioritas ${task.priorityLabel}',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                task.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (task.description != null &&
                  task.description!.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  task.description!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.mutedForeground,
                    height: 1.45,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              _TaskStageBar(
                currentIndex: task.stageIndex,
                activeColor: _stageColor(sheetContext, task.status),
              ),
              const SizedBox(height: 16),
              if (task.assigneeName != null)
                _TaskDetailRow(
                  icon: Icons.person_outline_rounded,
                  label: 'Penanggung Jawab',
                  value: task.isMine
                      ? '${task.assigneeName!} (Anda)'
                      : task.assigneeName!,
                ),
              _TaskDetailRow(
                icon: Icons.assignment_ind_outlined,
                label: 'Pemberi Tugas',
                value: task.creatorName,
              ),
              if (task.dueDate != null)
                _TaskDetailRow(
                  icon: Icons.calendar_today_outlined,
                  label: 'Tenggat',
                  value:
                      '${AppFormatters.dateShortWithDay(task.dueDate!)}'
                      '${task.isOverdue ? ' • Terlambat' : (task.isDueSoon ? ' • Segera' : '')}',
                  valueColor: dueColor,
                ),
              if (task.createdAt != null)
                _TaskDetailRow(
                  icon: Icons.schedule_rounded,
                  label: 'Dibuat',
                  value: AppFormatters.dateTimeShort(task.createdAt),
                ),
              if (task.completedAt != null)
                _TaskDetailRow(
                  icon: Icons.check_circle_outline_rounded,
                  label: 'Selesai',
                  value: AppFormatters.dateTimeShort(task.completedAt),
                  valueColor: colors.successFg,
                ),
              if (task.canUpdateStatus &&
                  (task.status != 'done' || task.canComplete)) ...[
                const SizedBox(height: 18),
                Text(
                  'PINDAHKAN TAHAP',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.mutedForeground,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _taskStages
                      .where((s) => s.key != 'done' || task.canComplete)
                      .map((stage) {
                    final selected = task.status == stage.key;
                    final chipBg = _stageColor(sheetContext, stage.key);
                    final chipFg = selected
                        ? (ThemeData.estimateBrightnessForColor(chipBg) ==
                                Brightness.dark
                            ? Colors.white
                            : const Color(0xFF04191F))
                        : theme.colorScheme.onSurface;
                    return ChoiceChip(
                      label: Text(stage.label),
                      selected: selected,
                      showCheckmark: false,
                      selectedColor: chipBg,
                      backgroundColor: colors.muted,
                      side: BorderSide.none,
                      labelStyle: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: chipFg,
                      ),
                      shape: const StadiumBorder(),
                      onSelected: (_) async {
                        Navigator.of(sheetContext).pop();
                        await _setStatus(task, stage.key);
                      },
                    );
                  }).toList(),
                ),
              ],
              if (!task.canComplete && task.status == 'in_review') ...[
                const SizedBox(height: 14),
                Text(
                  'Menunggu verifikasi dari pembuat tugas atau HR untuk ditandai selesai.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.warningFg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _resetFilters() {
    HapticFeedback.selectionClick();
    _searchCtrl.clear();
    setState(() {
      _stageFilter = 'all';
      _priorityFilter = 'all';
      _onlyMine = false;
      _query = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final dataAsync = ref.watch(companyTasksProvider);
    final colors = context.colors;
    final theme = Theme.of(context);

    return dataAsync.when(
      loading: () => const _TabSkeleton(),
      error: (e, _) => _TabError(
        error: e,
        onRetry: () => ref.invalidate(companyTasksProvider),
      ),
      data: (items) {
        if (items.isEmpty) {
          return BalancedEmptyCard(
            icon: Icons.check_box_outlined,
            tintBg: colors.successBg,
            tintFg: colors.successFg,
            title: 'Tidak ada tugas aktif',
            description:
                'Penugasan dari atasan atau tim HR akan tampil di sini.',
          );
        }

        final counts = <String, int>{
          'todo': 0,
          'in_progress': 0,
          'in_review': 0,
          'done': 0,
        };
        var overdueCount = 0;
        var mineCount = 0;
        for (final t in items) {
          counts[t.status] = (counts[t.status] ?? 0) + 1;
          if (t.isOverdue) overdueCount++;
          if (t.isMine) mineCount++;
        }
        final showMineFilter = mineCount > 0 && mineCount < items.length;
        final effectiveOnlyMine = showMineFilter && _onlyMine;
        final total = items.length;
        final doneCount = counts['done'] ?? 0;
        final completionRatio = total > 0 ? doneCount / total : 0.0;
        final completionPct = (completionRatio * 100).round();

        final q = _query.trim().toLowerCase();
        final filtered = items.where((t) {
          if (effectiveOnlyMine && !t.isMine) return false;
          if (_stageFilter != 'all' && t.status != _stageFilter) return false;
          if (_priorityFilter != 'all' && t.priority != _priorityFilter) {
            return false;
          }
          if (q.isNotEmpty) {
            final hay = [
              t.title,
              t.description ?? '',
              t.assigneeName ?? '',
              t.creatorName,
            ].join(' ').toLowerCase();
            if (!hay.contains(q)) return false;
          }
          return true;
        }).toList();

        final hasActiveFilter = effectiveOnlyMine ||
            _stageFilter != 'all' ||
            _priorityFilter != 'all' ||
            q.isNotEmpty;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Ringkasan Progres 4-Stage
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Progres Tugas ($doneCount/$total selesai)',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        if (overdueCount > 0)
                          Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.error
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              '$overdueCount terlambat',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.brightness == Brightness.dark
                                    ? const Color(0xFFFF9CA3)
                                    : theme.colorScheme.error,
                                fontWeight: FontWeight.w700,
                                fontSize: 10.5,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        Text(
                          '$completionPct%',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        minHeight: 6,
                        value: completionRatio,
                        backgroundColor: colors.muted,
                        color: colors.successFg,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: _taskStages.map((stage) {
                        final count = counts[stage.key] ?? 0;
                        final selected = _stageFilter == stage.key;
                        final color = _stageColor(context, stage.key);
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: stage.key == 'done' ? 0 : 6,
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  _stageFilter =
                                      selected ? 'all' : stage.key;
                                });
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOutCubic,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                  horizontal: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? _stageBg(context, stage.key)
                                      : colors.muted.withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: selected
                                        ? color
                                        : Colors.transparent,
                                    width: 1.2,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      '$count',
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: color,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      stage.shortLabel,
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        fontSize: 10,
                                        color: colors.mutedForeground,
                                        fontWeight: selected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Pencarian & Filter Prioritas / Tugas Saya
            TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari tugas, PIC, atau pemberi tugas…',
                prefixIcon: const Icon(Icons.search_rounded, size: 19),
                isDense: true,
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        tooltip: 'Hapus pencarian',
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (showMineFilter) ...[
                    FilterChip(
                      label: Text('Tugas Saya ($mineCount)'),
                      selected: effectiveOnlyMine,
                      showCheckmark: true,
                      checkmarkColor: theme.colorScheme.onPrimary,
                      selectedColor: theme.colorScheme.primary,
                      backgroundColor: colors.muted,
                      side: BorderSide.none,
                      labelStyle: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: effectiveOnlyMine
                            ? theme.colorScheme.onPrimary
                            : theme.colorScheme.onSurface,
                      ),
                      shape: const StadiumBorder(),
                      onSelected: (v) {
                        HapticFeedback.selectionClick();
                        setState(() => _onlyMine = v);
                      },
                    ),
                    const SizedBox(width: 6),
                  ],
                  ...const [
                    ('all', 'Semua Prioritas'),
                    ('high', 'Tinggi'),
                    ('medium', 'Sedang'),
                    ('low', 'Rendah'),
                  ].map((pair) {
                    final selected = _priorityFilter == pair.$1;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(pair.$2),
                        selected: selected,
                        showCheckmark: false,
                        selectedColor: theme.colorScheme.primary,
                        backgroundColor: colors.muted,
                        side: BorderSide.none,
                        labelStyle: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? theme.colorScheme.onPrimary
                              : theme.colorScheme.onSurface,
                        ),
                        shape: const StadiumBorder(),
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _priorityFilter = pair.$1);
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
            if (hasActiveFilter) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Menampilkan ${filtered.length} dari $total tugas',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.mutedForeground,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    onPressed: _resetFilters,
                    child: const Text('Reset filter'),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),

            if (filtered.isEmpty)
              BalancedEmptyCard(
                icon: Icons.filter_alt_off_outlined,
                tintBg: colors.infoBg,
                tintFg: colors.infoFg,
                title: 'Tidak ada tugas yang cocok',
                description:
                    'Ubah kata kunci pencarian atau tekan Reset untuk melihat semua tugas.',
              )
            else
              ...filtered.map((task) {
                final stageColor = _stageColor(context, task.status);
                final stageBg = _stageBg(context, task.status);
                final isBusy = _updatingTaskId == task.id;
                final idx = task.stageIndex;
                final prevStage = idx > 0 ? _taskStages[idx - 1] : null;
                final nextStage =
                    idx < _taskStages.length - 1 ? _taskStages[idx + 1] : null;
                final dueColor = task.isOverdue
                    ? (theme.brightness == Brightness.dark
                        ? const Color(0xFFFF9CA3)
                        : theme.colorScheme.error)
                    : (task.isDueSoon
                        ? colors.warningFg
                        : colors.mutedForeground);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => _openDetailSheet(task),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: stageColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: stageBg,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    task.statusLabel,
                                    style:
                                        theme.textTheme.labelSmall?.copyWith(
                                      color: stageColor,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 10.5,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                MetaPill(
                                  icon: Icons.flag_outlined,
                                  label: task.priorityLabel,
                                ),
                              ],
                            ),
                            const SizedBox(height: 9),
                            Text(
                              task.title,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                decoration: task.status == 'done'
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            if (task.description != null &&
                                task.description!.trim().isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                task.description!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.mutedForeground,
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            _TaskStageBar(
                              currentIndex: idx,
                              activeColor: stageColor,
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 12,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (task.assigneeName != null)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.person_outline_rounded,
                                        size: 14,
                                        color: colors.mutedForeground,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        task.isMine
                                            ? '${task.assigneeName!} (Anda)'
                                            : task.assigneeName!,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: colors.mutedForeground,
                                          fontWeight: task.isMine
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                if (task.dueDate != null)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        task.isOverdue
                                            ? Icons.error_outline_rounded
                                            : Icons.calendar_today_outlined,
                                        size: 13.5,
                                        color: dueColor,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${AppFormatters.dateShortWithDay(task.dueDate!)}'
                                        '${task.isOverdue ? ' • Terlambat' : (task.isDueSoon ? ' • Segera' : '')}',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: dueColor,
                                          fontWeight: (task.isOverdue ||
                                                  task.isDueSoon)
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                            if (task.canUpdateStatus &&
                                (task.status != 'done' ||
                                    task.canComplete)) ...[
                              const SizedBox(height: 10),
                              Divider(height: 1, color: colors.border),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  if (prevStage != null)
                                    TextButton.icon(
                                      style: TextButton.styleFrom(
                                        minimumSize: const Size(0, 44),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                      ),
                                      onPressed: isBusy
                                          ? null
                                          : () => _setStatus(
                                                task,
                                                prevStage.key,
                                              ),
                                      icon: const Icon(
                                        Icons.arrow_back_rounded,
                                        size: 15,
                                      ),
                                      label: Text(prevStage.shortLabel),
                                    ),
                                  const Spacer(),
                                  if (isBusy)
                                    const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  else if (nextStage != null &&
                                      (nextStage.key != 'done' ||
                                          task.canComplete))
                                    FilledButton.tonalIcon(
                                      style: FilledButton.styleFrom(
                                        minimumSize: const Size(0, 44),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                      ),
                                      onPressed: () =>
                                          _setStatus(task, nextStage.key),
                                      icon: Icon(
                                        nextStage.key == 'done'
                                            ? Icons.check_rounded
                                            : Icons.arrow_forward_rounded,
                                        size: 15,
                                      ),
                                      label: Text(
                                        nextStage.key == 'in_review'
                                            ? 'Ajukan Review'
                                            : (nextStage.key == 'done'
                                                ? 'Tandai Selesai'
                                                : 'Ke ${nextStage.shortLabel}'),
                                      ),
                                    )
                                  else if (nextStage?.key == 'done' &&
                                      !task.canComplete)
                                    Text(
                                      'Menunggu review HR/pembuat',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                        color: colors.warningFg,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}

class _TaskStageBar extends StatelessWidget {
  const _TaskStageBar({
    required this.currentIndex,
    required this.activeColor,
  });

  final int currentIndex;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: List.generate(4, (i) {
        final filled = i <= currentIndex;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i == 3 ? 0 : 4),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              height: 4.5,
              decoration: BoxDecoration(
                color: filled ? activeColor : colors.muted,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _TaskDetailRow extends StatelessWidget {
  const _TaskDetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: colors.mutedForeground),
          const SizedBox(width: 8),
          SizedBox(
            width: 118,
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
                color: valueColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingTab extends ConsumerWidget {
  const _OnboardingTab();

  Future<void> _openSubmitSheet(
    BuildContext context,
    OnboardingItem item,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _OnboardingSubmitSheet(item: item),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(onboardingOverviewProvider);
    final colors = context.colors;
    final theme = Theme.of(context);

    return dataAsync.when(
      loading: () => const _TabSkeleton(),
      error: (e, _) => _TabError(
        error: e,
        onRetry: () => ref.invalidate(onboardingOverviewProvider),
      ),
      data: (overview) {
        if (overview.items.isEmpty) {
          return BalancedEmptyCard(
            icon: Icons.checklist_rounded,
            tintBg: colors.successBg,
            tintFg: colors.successFg,
            title: 'Tidak ada checklist onboarding',
            description: 'Langkah onboarding dari HR akan tampil di sini.',
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Progres Onboarding',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          '${overview.completedCount}/${overview.totalCount}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        minHeight: 7,
                        value: overview.progress,
                        backgroundColor: colors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            ...overview.items.map((item) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              item.isCompleted
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 20,
                              color: item.isCompleted
                                  ? colors.successFg
                                  : colors.mutedForeground,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      MetaPill(
                                        icon: Icons.verified_outlined,
                                        label: item.modeLabel,
                                      ),
                                      MetaPill(
                                        icon: Icons.info_outline_rounded,
                                        label: item.statusLabel,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (item.summary != null &&
                            item.summary!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            item.summary!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.mutedForeground,
                            ),
                          ),
                        ],
                        if (item.verificationMode == 'auto_profile' &&
                            !item.isCompleted &&
                            item.missing.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Belum lengkap: ${item.missing.join(', ')}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.warningFg,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        if (item.verificationMode == 'auto_2fa' &&
                            !item.isCompleted) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: colors.infoBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.computer_rounded,
                                  size: 16,
                                  color: colors.infoFg,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Pengaturan 2FA hanya dapat diaktifkan melalui portal web KaryaHR (Pengaturan → Keamanan).',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: colors.infoFg,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (item.reviewNote != null &&
                            item.reviewNote!.trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.error
                                  .withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Catatan HR: ${item.reviewNote!}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.brightness == Brightness.dark
                                    ? const Color(0xFFFF9CA3)
                                    : theme.colorScheme.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                        if (item.proof != null ||
                            item.canSubmit ||
                            item.canReplaceProof) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (item.proof != null)
                                OutlinedButton.icon(
                                  onPressed: () => showSecureAttachmentSheet(
                                    context,
                                    ref,
                                    title: item.title,
                                    attachmentId: item.proof!.id,
                                    mimeType: item.proof!.mimeType,
                                    fileName: item.proof!.name,
                                  ),
                                  icon: const Icon(
                                    Icons.visibility_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Lihat Bukti'),
                                ),
                              if (item.canSubmit || item.canReplaceProof)
                                FilledButton.tonalIcon(
                                  onPressed: () =>
                                      _openSubmitSheet(context, item),
                                  icon: Icon(
                                    item.canReplaceProof
                                        ? Icons.swap_horiz_rounded
                                        : (item.verificationMode ==
                                                'require_proof'
                                            ? Icons.upload_rounded
                                            : Icons
                                                .check_circle_outline_rounded),
                                    size: 16,
                                  ),
                                  label: Text(
                                    item.canReplaceProof
                                        ? 'Ganti Bukti'
                                        : (item.verificationMode ==
                                                'require_proof'
                                            ? 'Unggah Bukti'
                                            : 'Tandai Selesai'),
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
            }),
          ],
        );
      },
    );
  }
}

class _OnboardingSubmitSheet extends ConsumerStatefulWidget {
  const _OnboardingSubmitSheet({required this.item});

  final OnboardingItem item;

  @override
  ConsumerState<_OnboardingSubmitSheet> createState() =>
      _OnboardingSubmitSheetState();
}

class _OnboardingSubmitSheetState
    extends ConsumerState<_OnboardingSubmitSheet> {
  late final TextEditingController _notesCtrl;
  PickedAttachment? _picked;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _notesCtrl = TextEditingController(text: widget.item.notes ?? '');
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final item = widget.item;
    final needsProof = item.verificationMode == 'require_proof';
    final messenger = ScaffoldMessenger.of(context);

    if (!needsProof && _notesCtrl.text.trim().length < 5) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Catatan pelaksanaan minimal 5 karakter.'),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final msg = await ref
          .read(companyRepositoryProvider)
          .submitOnboardingItem(
            itemId: item.id,
            notes: _notesCtrl.text,
            proofFilePath: _picked?.path,
          );
      ref.invalidate(onboardingOverviewProvider);
      ref.invalidate(companyOverviewProvider);
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(msg)));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Gagal mengirim langkah onboarding. Silakan coba lagi.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final theme = Theme.of(context);
    final colors = context.colors;
    final needsProof = item.verificationMode == 'require_proof';

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              item.canReplaceProof ? 'Ganti File Bukti' : item.title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              item.canReplaceProof
                  ? 'File bukti lama akan otomatis dihapus setelah file baru diunggah.'
                  : (item.description ??
                      'Lengkapi catatan atau unggah bukti penyelesaian.'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.mutedForeground,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _notesCtrl,
              enabled: !_submitting,
              maxLines: 3,
              maxLength: 500,
              decoration: InputDecoration(
                labelText: needsProof ? 'Catatan (opsional)' : 'Catatan',
                hintText: 'Tuliskan rincian penyelesaian…',
              ),
            ),
            if (needsProof) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _submitting
                          ? null
                          : () async {
                              final messenger = ScaffoldMessenger.of(context);
                              try {
                                final file = await ref
                                    .read(attachmentPickerServiceProvider)
                                    .pickFromCamera();
                                if (file == null || !mounted) return;
                                if (file.sizeBytes > 5 * 1024 * 1024) {
                                  messenger.showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Ukuran file melebihi batas 5 MB.',
                                      ),
                                    ),
                                  );
                                  return;
                                }
                                setState(() => _picked = file);
                              } catch (_) {
                                if (!mounted) return;
                                messenger.showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Gagal membuka kamera. Periksa izin kamera lalu coba lagi.',
                                    ),
                                  ),
                                );
                              }
                            },
                      icon: const Icon(Icons.camera_alt_outlined, size: 18),
                      label: const Text('Kamera'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _submitting
                          ? null
                          : () async {
                              final messenger = ScaffoldMessenger.of(context);
                              try {
                                final file = await ref
                                    .read(attachmentPickerServiceProvider)
                                    .pickDocument();
                                if (file == null || !mounted) return;
                                if (file.sizeBytes > 5 * 1024 * 1024) {
                                  messenger.showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Ukuran file melebihi batas 5 MB.',
                                      ),
                                    ),
                                  );
                                  return;
                                }
                                setState(() => _picked = file);
                              } catch (_) {
                                if (!mounted) return;
                                messenger.showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Gagal memilih file bukti. Coba lagi.',
                                    ),
                                  ),
                                );
                              }
                            },
                      icon: const Icon(Icons.upload_file_outlined, size: 18),
                      label: const Text('Pilih File'),
                    ),
                  ),
                ],
              ),
              if (_picked != null) ...[
                const SizedBox(height: 8),
                Text(
                  '${_picked!.name} (${_picked!.sizeLabel})',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.successFg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: Text(_submitting ? 'Mengirim…' : 'Kirim'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AssetsTab extends ConsumerWidget {
  const _AssetsTab();

  void _openDetail(BuildContext rootContext, EmployeeAssetItem asset) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: rootContext,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: rootContext.colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => _AssetDetailSheet(
        asset: asset,
        onReportIssue: asset.status == 'borrowed'
            ? () {
                Navigator.of(sheetContext).pop();
                if (!rootContext.mounted) return;
                _openReportSheet(rootContext, asset);
              }
            : null,
      ),
    );
  }

  void _openReportSheet(BuildContext context, EmployeeAssetItem asset) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: context.colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _AssetReportSheet(asset: asset),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(companyAssetsProvider);
    final colors = context.colors;
    final theme = Theme.of(context);

    return dataAsync.when(
      loading: () => const _TabSkeleton(),
      error: (e, _) => _TabError(
        error: e,
        onRetry: () => ref.invalidate(companyAssetsProvider),
      ),
      data: (items) {
        if (items.isEmpty) {
          return BalancedEmptyCard(
            icon: Icons.devices_other_outlined,
            tintBg: colors.infoBg,
            tintFg: colors.infoFg,
            title: 'Belum ada aset tercatat',
            description:
                'Perangkat atau inventaris perusahaan yang dipinjamkan kepada Anda akan tampil di sini.',
          );
        }
        return Column(
          children: items.map((asset) {
            final metaParts = <String>[
              if (asset.conditionLabel != null &&
                  asset.conditionLabel!.isNotEmpty)
                'Kondisi: ${asset.conditionLabel}',
              if (asset.assignedDate != null)
                'Sejak ${AppFormatters.dateShortWithDay(asset.assignedDate!)}',
            ];

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _openDetail(context, asset),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: colors.muted,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.laptop_mac_rounded,
                            color: theme.colorScheme.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                asset.name,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${asset.assetCode ?? '-'}'
                                '${asset.serialNumber != null && asset.serialNumber!.isNotEmpty ? ' • SN: ${asset.serialNumber}' : ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.mutedForeground,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              if (metaParts.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  metaParts.join(' • '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colors.mutedForeground,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  MetaPill(
                                    icon: Icons.inventory_2_outlined,
                                    label: asset.statusLabel,
                                  ),
                                  Text(
                                    asset.handovers.isNotEmpty
                                        ? 'Detail & ${asset.handovers.length}\u00A0riwayat'
                                        : 'Ketuk untuk detail',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.primary,
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: colors.mutedForeground,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _AssetDetailSheet extends StatelessWidget {
  const _AssetDetailSheet({
    required this.asset,
    this.onReportIssue,
  });

  final EmployeeAssetItem asset;
  final VoidCallback? onReportIssue;

  Future<void> _copy(
    BuildContext context, {
    required String value,
    required String label,
  }) async {
    await Clipboard.setData(ClipboardData(text: value));
    await HapticFeedback.selectionClick();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label disalin.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final maxH = MediaQuery.sizeOf(context).height * 0.85;

    final statusColors = switch (asset.status) {
      'returned' => (bg: colors.successBg, fg: colors.successFg),
      'damaged' || 'lost' => (
          bg: theme.colorScheme.error.withValues(alpha: 0.14),
          fg: theme.brightness == Brightness.dark
              ? const Color(0xFFFF9CA3)
              : theme.colorScheme.error,
        ),
      _ => (bg: colors.infoBg, fg: colors.infoFg),
    };

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxH),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.muted,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.laptop_mac_rounded,
                    color: theme.colorScheme.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        asset.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (asset.categoryLabel != null &&
                          asset.categoryLabel!.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          asset.categoryLabel!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColors.bg,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    asset.statusLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: statusColors.fg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: colors.border),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _AssetSpecRow(
                    label: 'Kode Aset',
                    value: asset.assetCode?.trim().isNotEmpty == true
                        ? asset.assetCode!
                        : '-',
                    tabular: true,
                    trailing: asset.assetCode?.trim().isNotEmpty == true
                        ? IconButton(
                            tooltip: 'Salin kode aset',
                            constraints: const BoxConstraints(
                              minWidth: 44,
                              minHeight: 44,
                            ),
                            icon: const Icon(Icons.copy_rounded, size: 18),
                            color: theme.colorScheme.primary,
                            onPressed: () => _copy(
                              context,
                              value: asset.assetCode!,
                              label: 'Kode aset',
                            ),
                          )
                        : null,
                  ),
                  if (asset.serialNumber?.trim().isNotEmpty == true)
                    _AssetSpecRow(
                      label: 'Nomor Seri',
                      value: asset.serialNumber!,
                      tabular: true,
                      trailing: IconButton(
                        tooltip: 'Salin nomor seri',
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        color: theme.colorScheme.primary,
                        onPressed: () => _copy(
                          context,
                          value: asset.serialNumber!,
                          label: 'Nomor seri',
                        ),
                      ),
                    ),
                  if (asset.branchName?.trim().isNotEmpty == true)
                    _AssetSpecRow(label: 'Cabang', value: asset.branchName!),
                  if (asset.conditionLabel?.trim().isNotEmpty == true)
                    _AssetSpecRow(
                      label: 'Kondisi',
                      value: asset.conditionLabel!,
                    ),
                  if (asset.assignedDate != null)
                    _AssetSpecRow(
                      label: 'Diserahkan',
                      value: AppFormatters.dateShortWithDay(asset.assignedDate!),
                      tabular: true,
                    ),
                  if (asset.returnedDate != null)
                    _AssetSpecRow(
                      label: 'Dikembalikan',
                      value: AppFormatters.dateShortWithDay(asset.returnedDate!),
                      tabular: true,
                    ),
                  if (asset.notes?.trim().isNotEmpty == true)
                    _AssetSpecRow(label: 'Catatan', value: asset.notes!),
                  const SizedBox(height: 16),
                  Text(
                    'RIWAYAT SERAH TERIMA',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.mutedForeground,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (asset.handovers.isEmpty)
                    Text(
                      'Belum ada riwayat serah terima tercatat.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.mutedForeground,
                      ),
                    )
                  else
                    ...asset.handovers.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final h = entry.value;
                      final isLast = idx == asset.handovers.length - 1;
                      final routeParts = [
                        if (h.fromName != null && h.fromName!.isNotEmpty)
                          h.fromName!,
                        if (h.toName != null && h.toName!.isNotEmpty) h.toName!,
                      ];
                      return IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              width: 20,
                              child: Column(
                                children: [
                                  Container(
                                    margin: const EdgeInsets.only(top: 4),
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: idx == 0
                                          ? theme.colorScheme.primary
                                          : colors.border,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  if (!isLast)
                                    Expanded(
                                      child: Container(
                                        width: 1.5,
                                        color: colors.border,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  bottom: isLast ? 0 : 14,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            h.eventLabel,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        if (h.createdAt != null)
                                          Text(
                                            AppFormatters.dateTimeShort(
                                              h.createdAt,
                                            ),
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                              color: colors.mutedForeground,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                    if (routeParts.isNotEmpty)
                                      Text(
                                        routeParts.join(' → '),
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: theme.colorScheme.onSurface,
                                        ),
                                      ),
                                    Text(
                                      [
                                        'Oleh ${h.actorName}',
                                        if (h.conditionLabel != null &&
                                            h.conditionLabel!.isNotEmpty)
                                          'Kondisi: ${h.conditionLabel}',
                                      ].join(' • '),
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: colors.mutedForeground,
                                      ),
                                    ),
                                    if (h.notes?.trim().isNotEmpty == true) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        h.notes!,
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          color: colors.mutedForeground,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
          if (onReportIssue != null) ...[
            Divider(height: 1, color: colors.border),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: onReportIssue,
                  icon: const Icon(Icons.report_problem_outlined, size: 18),
                  label: const Text('Laporkan Kendala'),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AssetSpecRow extends StatelessWidget {
  const _AssetSpecRow({
    required this.label,
    required this.value,
    this.trailing,
    this.tabular = false,
  });

  final String label;
  final String value;
  final Widget? trailing;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.mutedForeground,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
                fontFeatures:
                    tabular ? const [FontFeature.tabularFigures()] : null,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _AssetReportSheet extends ConsumerStatefulWidget {
  const _AssetReportSheet({required this.asset});

  final EmployeeAssetItem asset;

  @override
  ConsumerState<_AssetReportSheet> createState() => _AssetReportSheetState();
}

class _AssetReportSheetState extends ConsumerState<_AssetReportSheet> {
  static const _issueTypes = <({String key, String label})>[
    (key: 'damaged', label: 'Rusak'),
    (key: 'lost', label: 'Hilang'),
    (key: 'maintenance', label: 'Butuh Servis'),
    (key: 'other', label: 'Lainnya'),
  ];

  late final TextEditingController _descCtrl;
  String _issueType = 'damaged';
  String? _validationError;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _descCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final text = _descCtrl.text.trim();
    if (text.length < 5) {
      setState(
        () => _validationError = 'Keterangan kendala minimal 5 karakter.',
      );
      return;
    }

    setState(() {
      _validationError = null;
      _submitting = true;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      final msg = await ref.read(companyRepositoryProvider).reportAssetIssue(
            assetId: widget.asset.id,
            issueType: _issueType,
            description: text,
          );
      await HapticFeedback.mediumImpact();
      ref.invalidate(companyAssetsProvider);
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger.showSnackBar(SnackBar(content: Text(msg)));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Gagal mengirim laporan kendala. Periksa koneksi lalu coba lagi.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final isDark = theme.brightness == Brightness.dark;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Laporkan Kendala Aset',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.asset.name}'
              '${widget.asset.assetCode?.trim().isNotEmpty == true ? ' (${widget.asset.assetCode})' : ''}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.mutedForeground,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Jenis Kendala',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _issueTypes.map((type) {
                final selected = _issueType == type.key;
                final selectedFg =
                    isDark ? const Color(0xFF062A27) : Colors.white;
                return ChoiceChip(
                  label: Text(type.label),
                  selected: selected,
                  showCheckmark: false,
                  selectedColor: theme.colorScheme.primary,
                  labelStyle: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? selectedFg
                        : theme.colorScheme.onSurface,
                  ),
                  onSelected: _submitting
                      ? null
                      : (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _issueType = type.key);
                        },
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _descCtrl,
              enabled: !_submitting,
              maxLines: 3,
              maxLength: 500,
              onChanged: (_) {
                if (_validationError != null) {
                  setState(() => _validationError = null);
                }
              },
              decoration: InputDecoration(
                labelText: 'Keterangan kendala',
                hintText: 'Jelaskan kondisi atau kronologi singkat…',
                errorText: _validationError,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: _submitting ? null : _submit,
              child: Text(_submitting ? 'Mengirim…' : 'Kirim Laporan'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReprimandsTab extends ConsumerWidget {
  const _ReprimandsTab();

  Future<void> _acknowledge(
    BuildContext context,
    WidgetRef ref,
    ReprimandItem item,
  ) async {
    final ok = await showConfirmBottomSheet(
      context,
      title: 'Konfirmasi penerimaan?',
      message:
          'Dengan mengonfirmasi, Anda menyatakan telah membaca dan menerima ${item.typeLabel} ini.',
      confirmLabel: 'Konfirmasi',
      isDestructive: false,
    );
    if (!ok || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final msg = await ref
          .read(companyRepositoryProvider)
          .acknowledgeReprimand(item.id);
      ref.invalidate(reprimandsProvider);
      ref.invalidate(companyOverviewProvider);
      if (!context.mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(msg)));
    } on ApiException catch (e) {
      if (!context.mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(reprimandsProvider);
    final colors = context.colors;
    final theme = Theme.of(context);

    return dataAsync.when(
      loading: () => const _TabSkeleton(),
      error: (e, _) => _TabError(
        error: e,
        onRetry: () => ref.invalidate(reprimandsProvider),
      ),
      data: (items) {
        if (items.isEmpty) {
          return BalancedEmptyCard(
            icon: Icons.verified_user_outlined,
            tintBg: colors.successBg,
            tintFg: colors.successFg,
            title: 'Catatan bersih',
            description:
                'Tidak ada surat peringatan atau teguran untuk akun Anda.',
          );
        }
        return Column(
          children: items.map((rep) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${rep.typeLabel} — ${rep.category}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          MetaPill(
                            icon: Icons.shield_outlined,
                            label: rep.statusLabel,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        rep.description,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.mutedForeground,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Terbit: ${rep.issuedDate != null ? AppFormatters.dateShortWithDay(rep.issuedDate!) : '-'}'
                        '${rep.validUntil != null ? ' • Berlaku s.d. ${AppFormatters.dateShortWithDay(rep.validUntil!)}' : ''}'
                        ' • Oleh ${rep.issuerName}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.mutedForeground,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (rep.attachment != null)
                            OutlinedButton.icon(
                              onPressed: () => showSecureAttachmentSheet(
                                context,
                                ref,
                                title: rep.typeLabel,
                                attachmentId: rep.attachment!.id,
                                mimeType: rep.attachment!.mimeType,
                                fileName: rep.attachment!.name,
                              ),
                              icon: const Icon(
                                Icons.attachment_rounded,
                                size: 16,
                              ),
                              label: const Text('Lampiran'),
                            ),
                          if (!rep.isAcknowledged)
                            FilledButton.tonalIcon(
                              onPressed: () => _acknowledge(context, ref, rep),
                              icon: const Icon(Icons.check_rounded, size: 16),
                              label: const Text('Konfirmasi Terima'),
                            )
                          else
                            MetaPill(
                              icon: Icons.done_all_rounded,
                              label: 'Sudah dikonfirmasi',
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
