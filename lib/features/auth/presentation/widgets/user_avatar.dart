import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/auth_models.dart';
import '../providers/auth_controller.dart';

/// Avatar pengguna dengan ring gradient Ocean Teal yang menampilkan foto profil
/// dari `/api/v1/attachments/{id}` (in-memory) atau inisial jika belum ada.
class UserAvatar extends ConsumerWidget {
  const UserAvatar({
    super.key,
    required this.user,
    required this.radius,
    this.showEditBadge = false,
    this.onTap,
  });

  final AuthUser user;
  final double radius;
  final bool showEditBadge;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final attachmentId = user.avatarAttachmentId;
    final avatarBytes = attachmentId != null
        ? ref.watch(userAvatarBytesProvider(attachmentId)).value
        : null;

    final innerAvatar = CircleAvatar(
      radius: radius,
      backgroundColor: colors.accent,
      foregroundColor: colors.accentForeground,
      backgroundImage: avatarBytes != null ? MemoryImage(avatarBytes) : null,
      child: avatarBytes == null
          ? Text(
              AppFormatters.initials(user.displayName),
              style: (radius >= 30
                      ? theme.textTheme.headlineSmall
                      : theme.textTheme.titleSmall)
                  ?.copyWith(
                fontWeight: FontWeight.w800,
                color: colors.accentForeground,
              ),
            )
          : null,
    );

    final ringed = Container(
      padding: EdgeInsets.all(radius >= 30 ? 3 : 2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [theme.colorScheme.primary, colors.ring],
        ),
      ),
      child: CircleAvatar(
        radius: radius + (radius >= 30 ? 4 : 2),
        backgroundColor: colors.card,
        child: innerAvatar,
      ),
    );

    final widgetWithBadge = showEditBadge
        ? Stack(
            clipBehavior: Clip.none,
            children: [
              ringed,
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.card, width: 2.5),
                  ),
                  child: Icon(
                    Icons.camera_alt_rounded,
                    size: 14,
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
              ),
            ],
          )
        : ringed;

    if (onTap == null) return widgetWithBadge;

    return InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: widgetWithBadge,
    );
  }
}

/// Membuka bottom sheet untuk memilih/mengambil/menghapus foto profil pengguna.
Future<void> showAvatarPickerSheet(BuildContext context, WidgetRef ref) async {
  final user = ref.read(authControllerProvider).user;
  final hasAvatar = user?.avatarAttachmentId != null;

  final action = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    backgroundColor: context.colors.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Foto Profil',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Ambil dari Kamera'),
              onTap: () => Navigator.of(context).pop('camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari Galeri'),
              onTap: () => Navigator.of(context).pop('gallery'),
            ),
            if (hasAvatar)
              ListTile(
                leading: Icon(
                  Icons.delete_outline_rounded,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  'Hapus Foto Profil',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                onTap: () => Navigator.of(context).pop('remove'),
              ),
          ],
        ),
      ),
    ),
  );

  if (action == null || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  try {
    if (action == 'remove') {
      final msg = await ref.read(authControllerProvider.notifier).removeAvatar();
      messenger.showSnackBar(SnackBar(content: Text(msg)));
      return;
    }

    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: action == 'camera' ? ImageSource.camera : ImageSource.gallery,
      preferredCameraDevice: CameraDevice.front,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 82,
    );
    if (picked == null || !context.mounted) return;

    messenger.showSnackBar(
      const SnackBar(
        content: Text('Mengunggah foto profil...'),
        duration: Duration(seconds: 2),
      ),
    );
    final msg =
        await ref.read(authControllerProvider.notifier).updateAvatar(picked.path);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  } on ApiException catch (e) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(e.message)));
  } catch (_) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Gagal memperbarui foto profil. Periksa izin kamera/galeri lalu coba lagi.',
          ),
        ),
      );
  }
}
