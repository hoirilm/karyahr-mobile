import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/sticky_form_bar.dart';
import '../../data/loan_repository.dart';
import '../providers/loan_controller.dart';

class LoanFormScreen extends ConsumerStatefulWidget {
  const LoanFormScreen({super.key});

  @override
  ConsumerState<LoanFormScreen> createState() => _LoanFormScreenState();
}

class _LoanFormScreenState extends ConsumerState<LoanFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _reasonController = TextEditingController();

  String _loanType = 'kasbon';
  int _tenorMonths = 1;
  DateTime _startPeriod = DateTime(DateTime.now().year, DateTime.now().month + 1);
  String? _submitError;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _amountController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  int get _principalAmount =>
      AppFormatters.parseRupiahDigits(_amountController.text);

  int get _estimatedInstallment =>
      _tenorMonths > 0 ? (_principalAmount / _tenorMonths).ceil() : 0;

  void _shiftStartPeriod(int deltaMonths) {
    final now = DateTime.now();
    final minPeriod = DateTime(now.year, now.month);
    final next = DateTime(_startPeriod.year, _startPeriod.month + deltaMonths);
    if (next.isBefore(minPeriod)) return;
    setState(() => _startPeriod = next);
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitError = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);
    try {
      final msg = await ref.read(loanRepositoryProvider).submitLoan(
            loanType: _loanType,
            principalAmount: _principalAmount,
            tenorMonths: _tenorMonths,
            startPeriod: AppFormatters.toMonthParam(_startPeriod),
            reason: _reasonController.text,
          );
      ref.invalidate(loansListProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      context.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitError = 'Gagal mengirim pengajuan kasbon.');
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
    final startPeriodParam = AppFormatters.toMonthParam(_startPeriod);

    return Scaffold(
      appBar: AppBar(title: const Text('Ajukan Kasbon / Pinjaman')),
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
                    Text(
                      'Jenis Pengajuan',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'kasbon', label: Text('Kasbon')),
                        ButtonSegment(value: 'loan', label: Text('Pinjaman')),
                      ],
                      selected: {_loanType},
                      onSelectionChanged: _isSubmitting
                          ? null
                          : (selection) => setState(() {
                                _loanType = selection.first;
                                if (_loanType == 'kasbon' && _tenorMonths > 6) {
                                  _tenorMonths = 1;
                                }
                              }),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Nominal Pokok (Rupiah)',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _amountController,
                      enabled: !_isSubmitting,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        RupiahInputFormatter(),
                      ],
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        prefixText: 'Rp ',
                        hintText: 'Min. 50.000',
                      ),
                      validator: (value) {
                        final amount =
                            AppFormatters.parseRupiahDigits(value ?? '');
                        if (amount < 50000) {
                          return 'Nominal minimal Rp50.000.';
                        }
                        if (amount > 200000000) {
                          return 'Nominal maksimal Rp200.000.000.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Tenor Cicilan',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [1, 3, 6, 12, 24, 36].map((months) {
                        final selected = _tenorMonths == months;
                        return ChoiceChip(
                          label: Text('$months bln'),
                          selected: selected,
                          showCheckmark: false,
                          selectedColor: theme.colorScheme.primary,
                          labelStyle: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? theme.colorScheme.onPrimary
                                : theme.colorScheme.onSurface,
                          ),
                          shape: const StadiumBorder(),
                          onSelected: _isSubmitting
                              ? null
                              : (_) => setState(() => _tenorMonths = months),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int>(
                      key: ValueKey(_tenorMonths),
                      initialValue: _tenorMonths,
                      items: List.generate(
                        36,
                        (i) => DropdownMenuItem(
                          value: i + 1,
                          child: Text('${i + 1} bulan'),
                        ),
                      ),
                      onChanged: _isSubmitting
                          ? null
                          : (val) => setState(() => _tenorMonths = val ?? 1),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colors.infoBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Estimasi cicilan per bulan: ${AppFormatters.rupiah(_estimatedInstallment)}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.infoFg,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Periode Mulai Potong Gaji',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.muted,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: _isSubmitting
                                ? null
                                : () => _shiftStartPeriod(-1),
                            tooltip: 'Bulan sebelumnya',
                            constraints: const BoxConstraints(
                              minWidth: 44,
                              minHeight: 44,
                            ),
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          Expanded(
                            child: Text(
                              AppFormatters.monthLabel(startPeriodParam),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          IconButton(
                            onPressed: _isSubmitting
                                ? null
                                : () => _shiftStartPeriod(1),
                            tooltip: 'Bulan berikutnya',
                            constraints: const BoxConstraints(
                              minWidth: 44,
                              minHeight: 44,
                            ),
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
                      ),
                    ),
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
                      maxLength: 400,
                      decoration: const InputDecoration(
                        hintText: 'Jelaskan keperluan pengajuan kasbon…',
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
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: theme.colorScheme.onPrimary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text('Memproses…'),
                  ],
                )
              : const Text('Kirim Pengajuan'),
        ),
      ),
    );
  }
}
