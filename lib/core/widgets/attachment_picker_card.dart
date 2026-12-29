import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../utils/attachment_picker.dart';

/// Kartu pemilih lampiran (kamera foto atau file PDF/gambar).
class AttachmentPickerCard extends StatelessWidget {
  const AttachmentPickerCard({
    super.key,
    required this.title,
    required this.requiredFile,
    required this.maxSizeMb,
    required this.attachment,
    required this.enabled,
    required this.onPickCamera,
    required this.onPickDocument,
    required this.onClear,
  });

  final String title;
  final bool requiredFile;
  final int maxSizeMb;
  final PickedAttachment? attachment;
  final bool enabled;
  final VoidCallback onPickCamera;
  final VoidCallback onPickDocument;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.attach_file_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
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
                    color: requiredFile ? colors.warningBg : colors.muted,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    requiredFile ? 'Wajib' : 'Opsional',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: requiredFile
                          ? colors.warningFg
                          : colors.mutedForeground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Format PDF, JPG, PNG, atau WEBP (maks. $maxSizeMb MB).',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.mutedForeground,
              ),
            ),
            const SizedBox(height: 12),
            if (attachment != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      attachment!.name.toLowerCase().endsWith('.pdf')
                          ? Icons.picture_as_pdf_rounded
                          : Icons.image_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            attachment!.name,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            attachment!.sizeLabel,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.mutedForeground,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: enabled ? onClear : null,
                      tooltip: 'Hapus lampiran',
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: enabled ? onPickCamera : null,
                      icon: const Icon(Icons.camera_alt_outlined, size: 18),
                      label: const Text('Foto'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: enabled ? onPickDocument : null,
                      icon: const Icon(Icons.upload_file_outlined, size: 18),
                      label: const Text('Pilih File'),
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
