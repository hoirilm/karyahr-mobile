import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_refresh_indicator.dart';
import '../../../../core/widgets/screen_hero_card.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/models/company_models.dart';
import '../providers/company_controller.dart';

/// Direktori Rekan Kerja (UU PDP compliant): hanya menampilkan info kolaborasi
/// aman (jabatan, departemen, cabang, email kerja, mode kerja, status hadir,
/// dan daftar tim langsung).
class DirectoryScreen extends ConsumerStatefulWidget {
  const DirectoryScreen({super.key});

  @override
  ConsumerState<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends ConsumerState<DirectoryScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openColleague(ColleagueSummary colleague) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _ColleagueDetailSheet(colleague: colleague),
    );
  }

  @override
  Widget build(BuildContext context) {
    final listAsync = ref.watch(directoryListProvider(_query));
    final theme = Theme.of(context);
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text('Direktori Rekan Kerja')),
      body: AppRefreshIndicator(
        onRefresh: () async {
          ref.invalidate(directoryListProvider(_query));
          await ref.read(directoryListProvider(_query).future);
        },
        child: ListView(
          physics: appRefreshPhysics,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari nama, NIP, departemen, atau jabatan…',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        tooltip: 'Hapus pencarian',
                        constraints:
                            const BoxConstraints(minWidth: 44, minHeight: 44),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 14),
            listAsync.when(
              loading: () => Column(
                children: List.generate(
                  5,
                  (_) => const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(14),
                        child: Row(
                          children: [
                            SkeletonBox(width: 44, height: 44, borderRadius: 22),
                            SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SkeletonBox(width: 150, height: 14),
                                  SizedBox(height: 6),
                                  SkeletonBox(width: 110, height: 11),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              error: (error, _) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Text(
                        error is ApiException
                            ? error.message
                            : 'Gagal memuat direktori. Periksa koneksi lalu coba lagi.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.mutedForeground,
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () =>
                            ref.invalidate(directoryListProvider(_query)),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (employees) {
                if (employees.isEmpty) {
                  return BalancedEmptyCard(
                    icon: Icons.people_outline_rounded,
                    tintBg: colors.infoBg,
                    tintFg: colors.infoFg,
                    title: 'Rekan tidak ditemukan',
                    description:
                        'Coba gunakan kata kunci nama, NIP, atau departemen yang berbeda.',
                  );
                }
                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (int i = 0; i < employees.length; i++) ...[
                        if (i > 0) Divider(height: 1, color: colors.border),
                        _ColleagueRow(
                          colleague: employees[i],
                          onTap: () => _openColleague(employees[i]),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ColleagueAvatar extends ConsumerWidget {
  const _ColleagueAvatar({
    required this.fullName,
    required this.attachmentId,
    this.radius = 22,
  });

  final String fullName;
  final String? attachmentId;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final bytes = attachmentId != null
        ? ref.watch(userAvatarBytesProvider(attachmentId!)).value
        : null;

    return CircleAvatar(
      radius: radius,
      backgroundColor: colors.accent,
      foregroundColor: colors.accentForeground,
      backgroundImage: bytes != null ? MemoryImage(bytes) : null,
      child: bytes == null
          ? Text(
              AppFormatters.initials(fullName),
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: radius * 0.65,
                color: colors.accentForeground,
              ),
            )
          : null,
    );
  }
}

class _ColleagueRow extends StatelessWidget {
  const _ColleagueRow({
    required this.colleague,
    required this.onTap,
  });

  final ColleagueSummary colleague;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            _ColleagueAvatar(
              fullName: colleague.fullName,
              attachmentId: colleague.avatarAttachmentId,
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
                          colleague.fullName,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (colleague.isSelf)
                        Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: Text(
                            'Anda',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (colleague.jobPosition != null) colleague.jobPosition!,
                      if (colleague.department != null) colleague.department!,
                    ].join(' • '),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.mutedForeground,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            MetaPill(
              icon: Icons.badge_outlined,
              label: colleague.workModeLabel,
            ),
          ],
        ),
      ),
    );
  }
}

class _ColleagueDetailSheet extends ConsumerWidget {
  const _ColleagueDetailSheet({required this.colleague});

  final ColleagueSummary colleague;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(colleagueDetailProvider(colleague.publicId));
    final detail = detailAsync.value;
    final theme = Theme.of(context);
    final colors = context.colors;

    final fullName = detail?.fullName ?? colleague.fullName;
    final nip = detail?.nip ?? colleague.nip;
    final jobPosition = detail?.jobPosition ?? colleague.jobPosition;
    final department = detail?.department ?? colleague.department;
    final branch = detail?.branchName ??
        detail?.branchCode ??
        colleague.branchName ??
        colleague.branchCode;
    final workEmail = detail?.workEmail ?? colleague.workEmail;
    final workModeLabel = detail?.workModeLabel ?? colleague.workModeLabel;
    final avatarId = detail?.avatarAttachmentId ?? colleague.avatarAttachmentId;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _ColleagueAvatar(
                    fullName: fullName,
                    attachmentId: avatarId,
                    radius: 30,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fullName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          jobPosition ?? '-',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            MetaPill(
                              icon: Icons.work_outline_rounded,
                              label: workModeLabel,
                            ),
                            if (detail?.todayStatusLabel != null)
                              MetaPill(
                                icon: Icons.circle,
                                label: detail!.todayStatusLabel!,
                              )
                            else if (detailAsync.isLoading)
                              const SkeletonBox(
                                width: 64,
                                height: 24,
                                borderRadius: 999,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _InfoRow(label: 'NIP', value: nip),
              _InfoRow(label: 'Departemen', value: department ?? '-'),
              _InfoRow(label: 'Cabang', value: branch ?? '-'),
              if (detail?.tenureLabel != null)
                _InfoRow(label: 'Masa Kerja', value: detail!.tenureLabel!),
              if (detail?.managerName != null)
                _InfoRow(label: 'Atasan', value: detail!.managerName!),
              if (workEmail != null)
                Row(
                  children: [
                    Expanded(
                      child: _InfoRow(
                        label: 'Email Kerja',
                        value: workEmail,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Salin email kerja',
                      constraints:
                          const BoxConstraints(minWidth: 44, minHeight: 44),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: workEmail));
                        HapticFeedback.selectionClick();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Email kerja disalin.'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 18),
                    ),
                  ],
                ),
              if (detailAsync.isLoading) ...[
                const SizedBox(height: 6),
                const Row(
                  children: [
                    SkeletonBox(width: 92, height: 12),
                    SizedBox(width: 16),
                    SkeletonBox(width: 110, height: 12),
                  ],
                ),
              ] else if (detailAsync.hasError) ...[
                const SizedBox(height: 10),
                Text(
                  detailAsync.error is ApiException
                      ? (detailAsync.error as ApiException).message
                      : 'Detail tambahan belum bisa dimuat. Tarik atau coba lagi.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.mutedForeground,
                  ),
                ),
              ],
              if (detail != null && detail.subordinates.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  'TIM LANGSUNG (${detail.subordinates.length})',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.mutedForeground,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 8),
                ...detail.subordinates.map(
                  (sub) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        _ColleagueAvatar(
                          fullName: sub.fullName,
                          attachmentId: sub.avatarAttachmentId,
                          radius: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                sub.fullName,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                sub.jobPosition ?? sub.department ?? '-',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colors.mutedForeground,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 108,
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
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
