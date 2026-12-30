import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/attachment_picker.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/attachment_picker_card.dart';
import '../../../../core/widgets/skeleton_box.dart';
import '../../../../core/widgets/sticky_form_bar.dart';
import '../../data/leave_repository.dart';
import '../../data/models/leave_models.dart';
import '../providers/leave_controller.dart';

class LeaveFormScreen extends ConsumerStatefulWidget {
  const LeaveFormScreen({super.key});

  @override
  ConsumerState<LeaveFormScreen> createState() => _LeaveFormScreenState();
}

class _LeaveFormScreenState extends ConsumerState<LeaveFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();

  int? _leaveTypeId;
  int? _delegateId;
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now();
  PickedAttachment? _attachment;
  String? _submitError;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: isStart ? DateTime.now().subtract(const Duration(days: 30)) : _startDate,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate;
        }
      } else {
        _endDate = picked;
      }
    });
  }

  Future<void> _pickAttachment({required bool fromCamera}) async {
    setState(() => _submitError = null);
    try {
      final picker = ref.read(attachmentPickerServiceProvider);
      final file = fromCamera
          ? await picker.pickFromCamera()
          : await picker.pickDocument();
      if (!mounted || file == null) return;
      if (file.sizeBytes > 4 * 1024 * 1024) {
        setState(() => _submitError = 'Ukuran lampiran melebihi batas 4 MB.');
        return;
      }
      setState(() => _attachment = file);
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitError = 'Gagal mengambil file lampiran.');
    }
  }

  Future<void> _submit(LeavesOverview overview) async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitError = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final selectedType = overview.leaveTypes.firstWhere(
      (t) => t.id == _leaveTypeId,
      orElse: () => overview.leaveTypes.first,
    );

    if (selectedType.requiresAttachment && _attachment == null) {
      setState(() {
        _submitError =
            'Jenis "${selectedType.name}" wajib melampirkan dokumen pendukung.';
      });
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final message = await ref.read(leaveRepositoryProvider).submitLeave(
            leaveTypeId: selectedType.id,
            startDate: AppFormatters.toDateParam(_startDate),
            endDate: AppFormatters.toDateParam(_endDate),
            reason: _reasonController.text,
            delegateEmployeeId: _delegateId,
            attachmentPath: _attachment?.path,
            attachmentName: _attachment?.name,
          );
      ref.invalidate(leavesOverviewProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
      context.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitError = 'Gagal mengirim pengajuan cuti/izin.');
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final overviewAsync = ref.watch(leavesOverviewProvider);
    final theme = Theme.of(context);
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text('Ajukan Cuti / Izin')),
      body: overviewAsync.when(
        loading: () => const SkeletonCardList(itemCount: 2),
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
                      : 'Gagal memuat jenis cuti.',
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
        data: (overview) {
          if (overview.leaveTypes.isEmpty) {
            return const Center(
              child: Text('Belum ada jenis cuti aktif dari perusahaan.'),
            );
          }

          _leaveTypeId ??= overview.leaveTypes.first.id;
          final selectedType = overview.leaveTypes.firstWhere(
            (t) => t.id == _leaveTypeId,
            orElse: () => overview.leaveTypes.first,
          );

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Jenis Cuti / Izin',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<int>(
                          initialValue: selectedType.id,
                          isExpanded: true,
                          items: overview.leaveTypes
                              .map(
                                (type) => DropdownMenuItem(
                                  value: type.id,
                                  child: Text(type.name),
                                ),
                              )
                              .toList(),
                          onChanged: _isSubmitting
                              ? null
                              : (val) => setState(() => _leaveTypeId = val),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          [
                            selectedType.isPaid ? 'Berbayar' : 'Potong gaji',
                            if (selectedType.deductsAnnual)
                              'Memotong saldo cuti tahunan',
                            if (selectedType.requiresAttachment)
                              'Wajib lampiran',
                          ].join(' • '),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _DateFieldTile(
                                label: 'Tanggal Mulai',
                                value: AppFormatters.dateShortWithDay(
                                  AppFormatters.toDateParam(_startDate),
                                ),
                                onTap: _isSubmitting
                                    ? null
                                    : () => _pickDate(isStart: true),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _DateFieldTile(
                                label: 'Tanggal Selesai',
                                value: AppFormatters.dateShortWithDay(
                                  AppFormatters.toDateParam(_endDate),
                                ),
                                onTap: _isSubmitting
                                    ? null
                                    : () => _pickDate(isStart: false),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Builder(
                          builder: (_) {
                            final start = DateTime(
                              _startDate.year,
                              _startDate.month,
                              _startDate.day,
                            );
                            final end = DateTime(
                              _endDate.year,
                              _endDate.month,
                              _endDate.day,
                            );
                            final totalDays = end.difference(start).inDays + 1;
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: colors.infoBg,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Estimasi rentang: $totalDays hari (hari kerja dihitung otomatis oleh server)',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colors.infoFg,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            );
                          },
                        ),
                        if (overview.delegates.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Text(
                            'Delegasi Rekan Satu Cabang (Opsional)',
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<int?>(
                            initialValue: _delegateId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              hintText: 'Tanpa delegasi',
                            ),
                            items: [
                              const DropdownMenuItem<int?>(
                                value: null,
                                child: Text('Tanpa delegasi'),
                              ),
                              ...overview.delegates.map(
                                (d) => DropdownMenuItem<int?>(
                                  value: d.id,
                                  child: Text('${d.fullName} (${d.nip})'),
                                ),
                              ),
                            ],
                            onChanged: _isSubmitting
                                ? null
                                : (val) => setState(() => _delegateId = val),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Text(
                          'Alasan',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _reasonController,
                          enabled: !_isSubmitting,
                          maxLines: 3,
                          maxLength: 500,
                          decoration: const InputDecoration(
                            hintText: 'Tuliskan alasan pengajuan cuti/izin...',
                          ),
                          validator: (value) {
                            if ((value ?? '').trim().isEmpty) {
                              return 'Alasan wajib diisi.';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                AttachmentPickerCard(
                  title: 'Lampiran Pendukung',
                  requiredFile: selectedType.requiresAttachment,
                  maxSizeMb: 4,
                  attachment: _attachment,
                  enabled: !_isSubmitting,
                  onPickCamera: () => _pickAttachment(fromCamera: true),
                  onPickDocument: () => _pickAttachment(fromCamera: false),
                  onClear: () => setState(() => _attachment = null),
                ),
                if (_submitError != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.error.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _submitError!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.brightness == Brightness.dark
                            ? const Color(0xFFFF9CA3)
                            : theme.colorScheme.error,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: overviewAsync.whenOrNull(
        data: (overview) => overview.leaveTypes.isEmpty
            ? null
            : StickyFormBar(
                child: FilledButton(
                  onPressed: _isSubmitting ? null : () => _submit(overview),
                  child: _isSubmitting
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.3,
                            color: theme.colorScheme.onPrimary,
                          ),
                        )
                      : const Text('Kirim Pengajuan'),
                ),
              ),
      ),
    );
  }
}

class _DateFieldTile extends StatelessWidget {
  const _DateFieldTile({
    required this.label,
    required this.value,
    this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: colors.muted,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.mutedForeground,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 14,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    value,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
