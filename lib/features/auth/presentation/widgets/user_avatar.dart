import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/confirm_bottom_sheet.dart';
import '../../data/models/auth_models.dart';
import '../providers/auth_controller.dart';
import '../screens/avatar_crop_screen.dart';

/// Avatar pengguna dengan ring gradient Ocean Teal, dukungan animasi `Hero`
/// mulus ke pratinjau layar penuh, dan badge kamera opsional untuk ganti foto.
class UserAvatar extends ConsumerStatefulWidget {
  const UserAvatar({
    super.key,
    required this.user,
    required this.radius,
    this.heroTag,
    this.showEditBadge = false,
    this.onTap,
    this.onEditTap,
  });

  final AuthUser user;
  final double radius;

  /// Tag unik `Hero` (wajib berbeda antara Beranda dan Profil karena `IndexedStack`).
  final String? heroTag;
  final bool showEditBadge;

  /// Aksi saat foto profil diketuk (mis. tampilkan layar penuh).
  final VoidCallback? onTap;

  /// Aksi saat badge kamera kecil diketuk (mis. buka pemilih foto).
  final VoidCallback? onEditTap;

  @override
  ConsumerState<UserAvatar> createState() => _UserAvatarState();
}

class _UserAvatarState extends ConsumerState<UserAvatar> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final user = widget.user;
    final radius = widget.radius;
    final attachmentId = user.avatarAttachmentId;
    final avatarBytes = attachmentId != null
        ? ref.watch(userAvatarBytesProvider(attachmentId)).value
        : null;

    Widget innerAvatar = CircleAvatar(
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

    if (widget.heroTag != null) {
      innerAvatar = Hero(
        tag: widget.heroTag!,
        flightShuttleBuilder: (
          flightContext,
          animation,
          flightDirection,
          fromHeroContext,
          toHeroContext,
        ) {
          final radiusTween = Tween<double>(
            begin: flightDirection == HeroFlightDirection.push ? 999 : 0,
            end: flightDirection == HeroFlightDirection.push ? 0 : 999,
          );
          return AnimatedBuilder(
            animation: animation,
            builder: (context, child) => ClipRRect(
              borderRadius: BorderRadius.circular(
                attachmentId == null ? 999 : radiusTween.evaluate(animation),
              ),
              child: child,
            ),
            child: toHeroContext.widget,
          );
        },
        child: innerAvatar,
      );
    }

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

    final tappableRinged = widget.onTap != null
        ? Semantics(
            button: true,
            label: 'Lihat foto profil ${user.displayName}',
            child: GestureDetector(
              onTapDown: (_) => setState(() => _isPressed = true),
              onTapUp: (_) => setState(() => _isPressed = false),
              onTapCancel: () => setState(() => _isPressed = false),
              onTap: widget.onTap,
              child: AnimatedScale(
                scale: _isPressed ? 0.92 : 1.0,
                duration: const Duration(milliseconds: 140),
                curve: Curves.easeOutCubic,
                child: ringed,
              ),
            ),
          )
        : ringed;

    if (!widget.showEditBadge) return tappableRinged;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        tappableRinged,
        Positioned(
          right: 0,
          bottom: 0,
          child: Semantics(
            button: true,
            label: 'Ubah foto profil',
            child: GestureDetector(
              onTap: widget.onEditTap ?? widget.onTap,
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
          ),
        ),
      ],
    );
  }
}

/// Membuka pratinjau foto profil layar penuh dengan animasi transisi `Hero`,
/// fade backdrop halus, pinch-to-zoom (`InteractiveViewer`), dan tombol Ganti Foto.
Future<void> showAvatarPreviewDialog(
  BuildContext context,
  WidgetRef ref,
  AuthUser user, {
  String? heroTag,
}) async {
  final shouldEdit = await Navigator.of(context, rootNavigator: true).push<bool>(
    PageRouteBuilder<bool>(
      opaque: false,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 340),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (context, animation, secondaryAnimation) =>
          _AvatarPreviewPage(
        user: user,
        heroTag: heroTag,
        animation: animation,
      ),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: child,
        );
      },
    ),
  );

  if (shouldEdit == true && context.mounted) {
    await showAvatarPickerSheet(context, ref);
  }
}

class _AvatarPreviewPage extends ConsumerStatefulWidget {
  const _AvatarPreviewPage({
    required this.user,
    required this.animation,
    this.heroTag,
  });

  final AuthUser user;
  final String? heroTag;
  final Animation<double> animation;

  @override
  ConsumerState<_AvatarPreviewPage> createState() => _AvatarPreviewPageState();
}

class _AvatarPreviewPageState extends ConsumerState<_AvatarPreviewPage> {
  double _dragOffset = 0;

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final attachmentId = user.avatarAttachmentId;
    final bytesAsync = attachmentId != null
        ? ref.watch(userAvatarBytesProvider(attachmentId))
        : null;
    final colors = context.colors;

    final dragOpacity = (1.0 - (_dragOffset.abs() / 360)).clamp(0.35, 1.0);
    final dragScale = (1.0 - (_dragOffset.abs() / 1100)).clamp(0.84, 1.0);

    final controlsAnimation = CurvedAnimation(
      parent: widget.animation,
      curve: const Interval(0.25, 1.0, curve: Curves.easeOutCubic),
    );

    Widget wrapHero(Widget child) {
      if (widget.heroTag == null) return child;
      return Hero(tag: widget.heroTag!, child: child);
    }

    return Scaffold(
      backgroundColor: Colors.black.withValues(alpha: 0.94 * dragOpacity),
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragUpdate: (details) {
            setState(() {
              _dragOffset += details.delta.dy;
            });
          },
          onVerticalDragEnd: (details) {
            final shouldClose = _dragOffset.abs() > 110 ||
                (details.primaryVelocity?.abs() ?? 0) > 650;
            if (shouldClose) {
              Navigator.of(context).pop(false);
            } else {
              setState(() => _dragOffset = 0);
            }
          },
          child: Stack(
            children: [
              Positioned.fill(
                child: AnimatedContainer(
                  duration: _dragOffset == 0
                      ? const Duration(milliseconds: 220)
                      : Duration.zero,
                  curve: Curves.easeOutCubic,
                  transform: Matrix4.translationValues(0, _dragOffset, 0)
                    ..multiply(Matrix4.diagonal3Values(dragScale, dragScale, 1)),
                  transformAlignment: Alignment.center,
                  child: attachmentId == null
                      ? Center(
                          child: wrapHero(
                            Container(
                              width: 230,
                              height: 230,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colors.accent,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                AppFormatters.initials(user.displayName),
                                style: TextStyle(
                                  fontSize: 76,
                                  fontWeight: FontWeight.w800,
                                  color: colors.accentForeground,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                            ),
                          ),
                        )
                      : bytesAsync!.when(
                          loading: () => const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          ),
                          error: (_, _) => Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.broken_image_outlined,
                                  color: Colors.white70,
                                  size: 48,
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'Gagal memuat foto profil.',
                                  style: TextStyle(color: Colors.white70),
                                ),
                                const SizedBox(height: 12),
                                TextButton.icon(
                                  onPressed: () => ref.invalidate(
                                    userAvatarBytesProvider(attachmentId),
                                  ),
                                  icon: const Icon(
                                    Icons.refresh_rounded,
                                    color: Colors.white,
                                  ),
                                  label: const Text(
                                    'Coba Lagi',
                                    style: TextStyle(color: Colors.white),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          data: (bytes) => InteractiveViewer(
                            minScale: 1.0,
                            maxScale: 4.0,
                            child: Center(
                              child: wrapHero(
                                Image.memory(
                                  bytes,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.broken_image_outlined,
                                    color: Colors.white70,
                                    size: 48,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                ),
              ),
              Positioned(
                top: 8,
                left: 16,
                right: 8,
                child: FadeTransition(
                  opacity: controlsAnimation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, -0.35),
                      end: Offset.zero,
                    ).animate(controlsAnimation),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            user.displayName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.16),
                            foregroundColor: Colors.white,
                          ),
                          tooltip: 'Tutup',
                          onPressed: () => Navigator.of(context).pop(false),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 24,
                left: 0,
                right: 0,
                child: FadeTransition(
                  opacity: controlsAnimation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.4),
                      end: Offset.zero,
                    ).animate(controlsAnimation),
                    child: Center(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.18),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(164, 48),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () => Navigator.of(context).pop(true),
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: Text(
                          attachmentId == null ? 'Unggah Foto' : 'Ganti Foto',
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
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
      final confirmed = await showConfirmBottomSheet(
        context,
        title: 'Hapus foto profil?',
        message:
            'Foto profil Anda akan dihapus dan diganti dengan inisial nama.',
        confirmLabel: 'Hapus Foto',
        isDestructive: true,
      );
      if (!confirmed || !context.mounted) return;
      final msg =
          await ref.read(authControllerProvider.notifier).removeAvatar();
      messenger.showSnackBar(SnackBar(content: Text(msg)));
      return;
    }

    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: action == 'camera' ? ImageSource.camera : ImageSource.gallery,
      preferredCameraDevice: CameraDevice.front,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 90,
    );
    if (picked == null || !context.mounted) return;

    final croppedPath = await showAvatarCropScreen(
      context,
      sourcePath: picked.path,
    );
    if (croppedPath == null || !context.mounted) return;

    messenger.showSnackBar(
      const SnackBar(
        content: Text('Mengunggah foto profil…'),
        duration: Duration(seconds: 2),
      ),
    );
    final msg = await ref
        .read(authControllerProvider.notifier)
        .updateAvatar(croppedPath);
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
