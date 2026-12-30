import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../network/api_client.dart';
import '../network/api_exception.dart';
import '../theme/app_colors.dart';

/// Modal pratinjau lampiran/struk/selfie privat secara **in-memory** dengan
/// Bearer token (`GET /api/v1/attachments/{publicId}`), tidak pernah disimpan
/// ke storage perangkat tidak terenkripsi.
Future<void> showSecureAttachmentSheet(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  String? subtitle,
  String? attachmentId,
  String? mimeType,
  String? fileName,
}) {
  final isImage = attachmentId != null &&
      attachmentId.isNotEmpty &&
      (mimeType == null || mimeType.startsWith('image/'));

  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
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
    this.fileName,
  });

  final WidgetRef ref;
  final String title;
  final String? subtitle;
  final String? attachmentId;
  final bool isImage;
  final String? fileName;

  @override
  State<_SecureAttachmentSheetBody> createState() =>
      _SecureAttachmentSheetBodyState();
}

class _SecureAttachmentSheetBodyState
    extends State<_SecureAttachmentSheetBody> {
  Future<dynamic>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    if (widget.isImage && widget.attachmentId != null) {
      _future = widget.ref
          .read(apiClientProvider)
          .getBytes('/attachments/${widget.attachmentId}');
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
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (!widget.isImage)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.muted,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.picture_as_pdf_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.fileName ?? 'Dokumen PDF',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'File PDF terlampir — dapat dibuka lengkap dari portal web.',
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
              FutureBuilder(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Container(
                      height: 220,
                      decoration: BoxDecoration(
                        color: colors.muted,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      alignment: Alignment.center,
                      child: const CircularProgressIndicator(strokeWidth: 2.4),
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
                                : 'Gagal memuat pratinjau lampiran.',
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

                  return Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 380),
                          child: InteractiveViewer(
                            maxScale: 4.0,
                            child: Image.memory(
                              snapshot.data!,
                              fit: BoxFit.contain,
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
