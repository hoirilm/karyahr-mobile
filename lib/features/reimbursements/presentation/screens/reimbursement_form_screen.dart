import 'package:flutter/services.dart';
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
import '../../data/models/reimbursement_models.dart';
import '../../data/reimbursement_repository.dart';
import '../providers/reimbursement_controller.dart';

class ReimbursementFormScreen extends ConsumerStatefulWidget {
  const ReimbursementFormScreen({super.key});

  @override
  ConsumerState<ReimbursementFormScreen> createState() =>
      _ReimbursementFormScreenState();
}

class _ReimbursementFormScreenState
    extends ConsumerState<ReimbursementFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _merchantController = TextEditingController();
  final _amountController = TextEditingController();
  final _descController = TextEditingController();

  int? _categoryId;
  DateTime _transactionDate = DateTime.now();
  String _payoutMethod = 'separate';
  PickedAttachment? _receipt;
  String? _submitError;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _merchantController.dispose();
    _amountController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _transactionDate,
      firstDate: DateTime.now().subtract(const Duration(days: 90)),
      lastDate: DateTime.now(),
    );
    if (picked == null || !mounted) return;
    setState(() => _transactionDate = picked);
  }

  Future<void> _pickReceipt({required bool fromCamera}) async {
    setState(() => _submitError = null);
    try {
      final picker = ref.read(attachmentPickerServiceProvider);
      final file = fromCamera
          ? await picker.pickFromCamera()
          : await picker.pickDocument();
      if (!mounted || file == null) return;
      if (file.sizeBytes > 5 * 1024 * 1024) {
        setState(() => _submitError = 'Ukuran struk melebihi batas 5 MB.');
        return;
      }
      setState(() => _receipt = file);
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitError = 'Gagal mengambil file struk.');
    }
  }

  Future<void> _submit(ReimbursementsOverview overview) async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitError = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final category = overview.categories.firstWhere(
      (c) => c.id == _categoryId,
      orElse: () => overview.categories.first,
    );

    if (category.requiresReceipt && _receipt == null) {
      setState(() {
        _submitError =
            'Kategori "${category.name}" wajib melampirkan bukti struk/nota.';
      });
      return;
    }

    final amount = AppFormatters.parseRupiahDigits(_amountController.text);

    setState(() => _isSubmitting = true);
    try {
      final msg = await ref.read(reimbursementRepositoryProvider).submitClaim(
            categoryId: category.id,
            transactionDate: AppFormatters.toDateParam(_transactionDate),
            merchant: _merchantController.text,
            amount: amount,
            description: _descController.text,
            payoutMethod: _payoutMethod,
            receiptPath: _receipt?.path,
            receiptName: _receipt?.name,
          );
      ref.invalidate(reimbursementsOverviewProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      context.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitError = 'Gagal mengirim klaim reimbursement.');
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final overviewAsync = ref.watch(reimbursementsOverviewProvider);
    final theme = Theme.of(context);
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text('Ajukan Reimbursement')),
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
                      : 'Gagal memuat kategori reimbursement.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () =>
                      ref.invalidate(reimbursementsOverviewProvider),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (overview) {
          if (overview.categories.isEmpty) {
            return const Center(
              child: Text('Belum ada kategori reimbursement aktif.'),
            );
          }

          _categoryId ??= overview.categories.first.id;
          final category = overview.categories.firstWhere(
            (c) => c.id == _categoryId,
            orElse: () => overview.categories.first,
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
                          'Kategori',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<int>(
                          initialValue: category.id,
                          isExpanded: true,
                          items: overview.categories
                              .map(
                                (cat) => DropdownMenuItem(
                                  value: cat.id,
                                  child: Text(cat.name),
                                ),
                              )
                              .toList(),
                          onChanged: _isSubmitting
                              ? null
                              : (val) => setState(() => _categoryId = val),
                        ),
                        if (category.monthlyLimit != null ||
                            category.annualLimit != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: colors.infoBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              [
                                if (category.monthlyRemaining != null)
                                  'Sisa bulan ini: ${AppFormatters.rupiah(category.monthlyRemaining!)}',
                                if (category.annualRemaining != null)
                                  'Sisa tahun ini: ${AppFormatters.rupiah(category.annualRemaining!)}',
                              ].join(' • '),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colors.infoFg,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: _isSubmitting ? null : _pickDate,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              color: colors.muted,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.calendar_today_outlined,
                                  size: 16,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Tanggal Transaksi',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                        color: colors.mutedForeground,
                                      ),
                                    ),
                                    Text(
                                      AppFormatters.dateShortWithDay(
                                        AppFormatters.toDateParam(
                                          _transactionDate,
                                        ),
                                      ),
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Merchant / Penyedia',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _merchantController,
                          enabled: !_isSubmitting,
                          maxLength: 150,
                          decoration: const InputDecoration(
                            hintText: 'Contoh: Apotek Kimia Farma / Bluebird',
                          ),
                          validator: (value) {
                            if ((value ?? '').trim().isEmpty) {
                              return 'Merchant wajib diisi.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Nominal (Rupiah)',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _amountController,
                          enabled: !_isSubmitting,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() {}),
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            RupiahInputFormatter(),
                          ],
                          decoration: const InputDecoration(
                            prefixText: 'Rp ',
                            hintText: 'Min. 1.000',
                          ),
                          validator: (value) {
                            final amount =
                                AppFormatters.parseRupiahDigits(value ?? '');
                            if (amount < 1000) {
                              return 'Nominal minimal Rp1.000.';
                            }
                            if (amount > 500000000) {
                              return 'Nominal maksimal Rp500.000.000.';
                            }
                            return null;
                          },
                        ),
                        Builder(
                          builder: (_) {
                            final entered = AppFormatters.parseRupiahDigits(
                              _amountController.text,
                            );
                            final overMonthly =
                                category.monthlyRemaining != null &&
                                    entered > category.monthlyRemaining!;
                            final overAnnual =
                                category.annualRemaining != null &&
                                    entered > category.annualRemaining!;
                            if (entered <= 0 || (!overMonthly && !overAnnual)) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.warningBg,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  overMonthly
                                      ? 'Nominal melebihi sisa plafon bulan ini (${AppFormatters.rupiah(category.monthlyRemaining!)}). Pengajuan akan ditolak server bila melebihi plafon.'
                                      : 'Nominal melebihi sisa plafon tahun ini (${AppFormatters.rupiah(category.annualRemaining!)}). Pengajuan akan ditolak server bila melebihi plafon.',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colors.warningFg,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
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
                          onSelectionChanged: _isSubmitting
                              ? null
                              : (selection) => setState(
                                    () => _payoutMethod = selection.first,
                                  ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Keterangan',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _descController,
                          enabled: !_isSubmitting,
                          maxLines: 3,
                          maxLength: 500,
                          decoration: const InputDecoration(
                            hintText: 'Jelaskan keperluan klaim...',
                          ),
                          validator: (value) {
                            if ((value ?? '').trim().isEmpty) {
                              return 'Keterangan wajib diisi.';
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
                  title: 'Bukti Struk / Nota',
                  requiredFile: category.requiresReceipt,
                  maxSizeMb: 5,
                  attachment: _receipt,
                  enabled: !_isSubmitting,
                  onPickCamera: () => _pickReceipt(fromCamera: true),
                  onPickDocument: () => _pickReceipt(fromCamera: false),
                  onClear: () => setState(() => _receipt = null),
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
        data: (overview) => overview.categories.isEmpty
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
                      : const Text('Kirim Klaim'),
                ),
              ),
      ),
    );
  }
}
