import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../network/api_client.dart';
import '../network/api_exception.dart';
import '../theme/app_colors.dart';

/// Modal pratinjau & unduh lampiran privat secara **in-memory** dengan
/// Bearer token (`GET /api/v1/attachments/{publicId}`). Tidak pernah disimpan
/// sebagai cache persisten tidak terenkripsi di perangkat.
Future<void> showSecureAttachmentSheet(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  String? subtitle,
  String? attachmentId,
  String? mimeType,
  String? fileName,
}) {
  final lowerName = (fileName ?? '').toLowerCase();
  final isPdf = attachmentId != null &&
      attachmentId.isNotEmpty &&
      (mimeType == 'application/pdf' || lowerName.endsWith('.pdf'));
  final isImage = attachmentId != null &&
      attachmentId.isNotEmpty &&
      !isPdf &&
      (mimeType == null || mimeType.startsWith('image/'));

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.colors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => _SecureAttachmentSheetBody(
      ref: ref,
      title: title,
      subtitle: subtitle,
      attachmentId: attachmentId,
      isImage: isImage,
      isPdf: isPdf,
      fileName: fileName,
    ),
  );
}

class _SecureAttachmentSheetBody extends StatefulWidget {
  const _SecureAttachmentSheetBody({
    required this.ref,
    required this.title,
    this.subtitle,
    this.attachmentId,
    required this.isImage,
    required this.isPdf,
    this.fileName,
  });

  final WidgetRef ref;
  final String title;
  final String? subtitle;
  final String? attachmentId;
  final bool isImage;
  final bool isPdf;
  final String? fileName;

  @override
  State<_SecureAttachmentSheetBody> createState() =>
      _SecureAttachmentSheetBodyState();
}

class _SecureAttachmentSheetBodyState
    extends State<_SecureAttachmentSheetBody> {
  Future<Uint8List>? _future;
  bool _openingPdf = false;
  bool _sharingPdf = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final id = widget.attachmentId;
    if (id != null && id.isNotEmpty && (widget.isImage || widget.isPdf)) {
      _future = widget.ref
          .read(apiClientProvider)
          .getBytes('/attachments/$id', queryParameters: const {'inline': 1});
    }
  }

  String _safePdfName() {
    final raw = (widget.fileName ?? '').trim();
    if (raw.isNotEmpty) {
      return raw.toLowerCase().endsWith('.pdf') ? raw : '$raw.pdf';
    }
    final sanitized = widget.title
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return '${sanitized.isEmpty ? 'dokumen' : sanitized}.pdf';
  }

  String _formatBytes(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    final kb = (bytes / 1024).ceil();
    return '$kb KB';
  }

  Future<void> _openPdfViewer(Uint8List bytes) async {
    if (_openingPdf || _sharingPdf) return;
    HapticFeedback.lightImpact();
    setState(() => _openingPdf = true);
    try {
      await Printing.layoutPdf(
        name: _safePdfName(),
        onLayout: (_) async => bytes,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal membuka penampil PDF. Coba gunakan Simpan / Bagikan.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _openingPdf = false);
    }
  }

  Future<void> _shareOrSavePdf(Uint8List bytes) async {
    if (_openingPdf || _sharingPdf) return;
    HapticFeedback.lightImpact();
    setState(() => _sharingPdf = true);
    try {
      await Printing.sharePdf(
        bytes: bytes,
        filename: _safePdfName(),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal membagikan atau menyimpan PDF. Silakan coba lagi.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _sharingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (widget.subtitle != null)
                        Text(
                          widget.subtitle!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  constraints:
                      const BoxConstraints(minWidth: 44, minHeight: 44),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (!widget.isImage && !widget.isPdf)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.muted,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.insert_drive_file_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.fileName ?? 'Lampiran Dokumen',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Format file ini belum didukung untuk pratinjau mobile. Buka melalui portal web KaryaHR.',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.mutedForeground,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            else
              FutureBuilder<Uint8List>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Container(
                      height: widget.isPdf ? 148 : 220,
                      decoration: BoxDecoration(
                        color: colors.muted,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(strokeWidth: 2.4),
                          const SizedBox(height: 10),
                          Text(
                            widget.isPdf
                                ? 'Mengunduh dokumen PDF…'
                                : 'Memuat gambar…',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.mutedForeground,
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  if (snapshot.hasError || !snapshot.hasData) {
                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colors.muted,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Text(
                            snapshot.error is ApiException
                                ? (snapshot.error! as ApiException).message
                                : 'Gagal memuat lampiran. Periksa koneksi lalu coba lagi.',
                            style: theme.textTheme.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: () => setState(_load),
                            icon: const Icon(Icons.refresh_rounded, size: 16),
                            label: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    );
                  }

                  final bytes = snapshot.data!;
                  if (widget.isPdf) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: colors.muted,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: colors.infoBg,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.picture_as_pdf_rounded,
                                  color: colors.infoFg,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _safePdfName(),
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'PDF siap dibuka atau disimpan • ${_formatBytes(bytes.length)}',
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: colors.mutedForeground,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size.fromHeight(48),
                                ),
                                onPressed: (_openingPdf || _sharingPdf)
                                    ? null
                                    : () => _openPdfViewer(bytes),
                                icon: const Icon(
                                  Icons.open_in_new_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  _openingPdf ? 'Membuka…' : 'Buka PDF',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size.fromHeight(48),
                                ),
                                onPressed: (_openingPdf || _sharingPdf)
                                    ? null
                                    : () => _shareOrSavePdf(bytes),
                                icon: const Icon(
                                  Icons.download_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  _sharingPdf ? 'Menyiapkan…' : 'Unduh / Bagikan',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  }

                  return Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 380),
                          child: InteractiveViewer(
                            maxScale: 4.0,
                            child: Image.memory(
                              bytes,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => Container(
                                height: 180,
                                alignment: Alignment.center,
                                child: Text(
                                  'Gagal menampilkan gambar lampiran.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.mutedForeground,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Cubit untuk memperbesar${widget.fileName != null ? ' • ${widget.fileName}' : ''}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.mutedForeground,
                        ),
                        textAlign: TextAlign.center,
                      ),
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
