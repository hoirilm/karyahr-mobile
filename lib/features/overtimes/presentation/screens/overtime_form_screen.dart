import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/attachment_picker.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/attachment_picker_card.dart';
import '../../../../core/widgets/sticky_form_bar.dart';
import '../../data/overtime_repository.dart';
import '../providers/overtime_controller.dart';

class OvertimeFormScreen extends ConsumerStatefulWidget {
  const OvertimeFormScreen({super.key});

  @override
  ConsumerState<OvertimeFormScreen> createState() => _OvertimeFormScreenState();
}

class _OvertimeFormScreenState extends ConsumerState<OvertimeFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();

  DateTime _workDate = DateTime.now();
  TimeOfDay _startTime = const TimeOfDay(hour: 17, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 19, minute: 0);
  PickedAttachment? _attachment;
  String? _submitError;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  String _formatTime(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  int get _durationMinutes {
    final start = _startTime.hour * 60 + _startTime.minute;
    final end = _endTime.hour * 60 + _endTime.minute;
    if (end == start) return 0;
    // Dukung lembur lintas tengah malam (overnight), paritas dengan OvertimeService.
    return end > start ? end - start : (end + 1440) - start;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _workDate,
      firstDate: DateTime.now().subtract(const Duration(days: 60)),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked == null || !mounted) return;
    setState(() => _workDate = picked);
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startTime = picked;
      } else {
        _endTime = picked;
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
      setState(() => _submitError = 'Gagal mengambil file bukti lembur.');
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitError = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_durationMinutes <= 0) {
      setState(() {
        _submitError = 'Jam selesai tidak boleh sama dengan jam mulai.';
      });
      return;
    }
    if (_durationMinutes > 720) {
      setState(() {
        _submitError = 'Durasi lembur maksimal 12 jam (720 menit).';
      });
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final msg = await ref.read(overtimeRepositoryProvider).submitOvertime(
            workDate: AppFormatters.toDateParam(_workDate),
            startTime: _formatTime(_startTime),
            endTime: _formatTime(_endTime),
            reason: _reasonController.text,
            attachmentPath: _attachment?.path,
            attachmentName: _attachment?.name,
          );
      ref.invalidate(overtimesListProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      context.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitError = 'Gagal mengirim pengajuan lembur.');
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final duration = _durationMinutes;

    return Scaffold(
      appBar: AppBar(title: const Text('Ajukan Lembur')),
      body: Form(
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
                    _PickerTile(
                      label: 'Tanggal Lembur',
                      value: AppFormatters.dateShortWithDay(
                        AppFormatters.toDateParam(_workDate),
                      ),
                      icon: Icons.calendar_today_outlined,
                      onTap: _isSubmitting ? null : _pickDate,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _PickerTile(
                            label: 'Jam Mulai',
                            value: _formatTime(_startTime),
                            icon: Icons.schedule_rounded,
                            onTap: _isSubmitting
                                ? null
                                : () => _pickTime(isStart: true),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _PickerTile(
                            label: 'Jam Selesai',
                            value: _formatTime(_endTime),
                            icon: Icons.schedule_rounded,
                            onTap: _isSubmitting
                                ? null
                                : () => _pickTime(isStart: false),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: duration > 0 ? colors.infoBg : colors.warningBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        duration > 0
                            ? 'Estimasi durasi: ${AppFormatters.durationMinutes(duration)}'
                            : 'Jam selesai harus setelah jam mulai',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color:
                              duration > 0 ? colors.infoFg : colors.warningFg,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Alasan / Tugas Lembur',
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
                        hintText: 'Contoh: Deploy rilis akhir bulan & monitoring.',
                      ),
                      validator: (value) {
                        if ((value ?? '').trim().isEmpty) {
                          return 'Alasan lembur wajib diisi.';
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
              title: 'Bukti Lembur (Opsional)',
              requiredFile: false,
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
      ),
      bottomNavigationBar: StickyFormBar(
        child: FilledButton(
          onPressed: _isSubmitting ? null : _submit,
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
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.label,
    required this.value,
    required this.icon,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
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
                Icon(icon, size: 15, color: theme.colorScheme.primary),
                const SizedBox(width: 6),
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
          ],
        ),
      ),
    );
  }
}
