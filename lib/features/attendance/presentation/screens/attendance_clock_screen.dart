import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/sticky_form_bar.dart';
import '../../../auth/data/models/auth_models.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../data/device_sensors.dart';
import '../../data/models/attendance_models.dart';
import '../providers/attendance_controller.dart';
import '../widgets/geofence_map_preview.dart';
import '../widgets/selfie_guide_sheet.dart';
import 'selfie_camera_screen.dart';

/// Layar Clock-In dan Clock-Out dengan pilihan WFO/WFA, lokasi GPS + kalkulasi
/// jarak geofence, deteksi mock GPS, foto selfie kamera depan, dan catatan.
class AttendanceClockScreen extends ConsumerStatefulWidget {
  const AttendanceClockScreen({
    super.key,
    required this.isClockOut,
  });

  final bool isClockOut;

  @override
  ConsumerState<AttendanceClockScreen> createState() =>
      _AttendanceClockScreenState();
}

class _AttendanceClockScreenState extends ConsumerState<AttendanceClockScreen> {
  final _notesController = TextEditingController();

  late String _workMode;
  ClockLocationSnapshot? _location;
  int? _distanceMeters;
  String? _locationError;
  bool _locationCanOpenSettings = false;
  bool _isLoadingLocation = false;

  String? _selfiePath;
  String? _selfieError;
  bool _selfieCanOpenSettings = false;
  String? _submitError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final emp = ref.read(authControllerProvider).user?.employee;
    final todayRecord = ref.read(attendanceTodayProvider).value?.record;
    if (widget.isClockOut && todayRecord != null) {
      _workMode = todayRecord.workMode == 'wfa' ? 'wfa' : 'wfo';
    } else if (emp?.workMode.toLowerCase() == 'wfa') {
      _workMode = 'wfa';
    } else {
      _workMode = 'wfo';
    }

    Future.microtask(_fetchLocation);
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  BranchInfo? get _branch =>
      ref.read(authControllerProvider).user?.employee?.branch;

  bool get _selfieRequired {
    final branch = _branch;
    if (branch == null) return false;
    return _workMode == 'wfa'
        ? branch.requireSelfieWfa
        : branch.requireSelfieWfo;
  }

  bool get _isOutsideGeofence {
    final branch = _branch;
    if (_workMode != 'wfo' || branch == null || _distanceMeters == null) {
      return false;
    }
    return _distanceMeters! > branch.geofenceRadiusM;
  }

  Future<void> _fetchLocation() async {
    if (_isLoadingLocation) return;
    setState(() {
      _isLoadingLocation = true;
      _locationError = null;
      _locationCanOpenSettings = false;
    });

    try {
      final locationService = ref.read(locationServiceProvider);
      final snapshot = await locationService.getCurrentLocation();

      int? distance;
      final branch = _branch;
      if (branch?.latitude != null && branch?.longitude != null) {
        distance = locationService.distanceMeters(
          startLat: snapshot.latitude,
          startLng: snapshot.longitude,
          endLat: branch!.latitude!,
          endLng: branch.longitude!,
        );
      }

      if (!mounted) return;
      setState(() {
        _location = snapshot;
        _distanceMeters = distance;
      });
    } on DeviceSensorException catch (e) {
      if (!mounted) return;
      setState(() {
        _locationError = e.message;
        _locationCanOpenSettings = e.canOpenSettings;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _locationError =
            'Gagal mengambil koordinat GPS. Pastikan sinyal lokasi baik lalu coba lagi.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoadingLocation = false);
      }
    }
  }

  Future<void> _captureSelfie() async {
    setState(() {
      _selfieError = null;
      _selfieCanOpenSettings = false;
      _submitError = null;
    });

    final result = await SelfieCameraScreen.open(context);
    if (!mounted || result == null) return;

    if (!result.useSystemFallback && result.path != null) {
      setState(() => _selfiePath = result.path);
      return;
    }

    try {
      final path =
          await ref.read(selfieCaptureServiceProvider).captureFrontSelfie();
      if (!mounted || path == null) return;
      setState(() => _selfiePath = path);
    } on DeviceSensorException catch (e) {
      if (!mounted) return;
      setState(() {
        _selfieError = e.message;
        _selfieCanOpenSettings = e.canOpenSettings;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _selfieError =
            'Gagal membuka kamera. Pastikan izin kamera telah diaktifkan.';
      });
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();

    setState(() => _submitError = null);

    if (_selfieRequired && _selfiePath == null) {
      setState(() {
        _submitError =
            'Foto selfie wajib diambil untuk mode ${AppFormatters.workModeLabel(_workMode)}.';
      });
      return;
    }

    if (_workMode == 'wfo' && _location == null) {
      setState(() {
        _submitError =
            'Lokasi GPS diperlukan untuk absensi WFO. Ketuk "Perbarui Lokasi".';
      });
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final notifier = ref.read(attendanceTodayProvider.notifier);
      final notes = _notesController.text.trim();
      final isMocked = _location?.isMocked ?? false;

      final result = widget.isClockOut
          ? await notifier.clockOut(
              lat: _location?.latitude,
              lng: _location?.longitude,
              notes: notes.isEmpty ? null : notes,
              isMockLocation: isMocked,
              selfiePath: _selfiePath,
            )
          : await notifier.clockIn(
              workMode: _workMode,
              lat: _location?.latitude,
              lng: _location?.longitude,
              notes: notes.isEmpty ? null : notes,
              isMockLocation: isMocked,
              selfiePath: _selfiePath,
            );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
      context.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitError =
            'Gagal mengirim absensi. Periksa koneksi Anda lalu coba lagi.';
      });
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
    final user = ref.watch(authControllerProvider).user;
    final branch = user?.employee?.branch;
    final isDark = theme.brightness == Brightness.dark;
    final title = widget.isClockOut ? 'Clock-Out' : 'Clock-In';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            if (!widget.isClockOut) ...[
              _SectionCard(
                title: 'Mode Kerja',
                icon: Icons.work_outline_rounded,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(
                          value: 'wfo',
                          label: Text('WFO (Kantor)'),
                          icon: Icon(Icons.apartment_rounded),
                        ),
                        ButtonSegment(
                          value: 'wfa',
                          label: Text('WFA (Remote)'),
                          icon: Icon(Icons.laptop_mac_rounded),
                        ),
                      ],
                      selected: {_workMode},
                      onSelectionChanged: _isSubmitting
                          ? null
                          : (selection) {
                              setState(() {
                                _workMode = selection.first;
                                _submitError = null;
                              });
                            },
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _workMode == 'wfo'
                          ? 'Lokasi akan dicocokkan dengan radius geofence cabang ${branch?.name ?? ''}.'
                          : 'Absensi WFA tetap mencatat koordinat lokasi jika tersedia.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            _SectionCard(
              title: 'Lokasi & Geofence',
              icon: Icons.my_location_rounded,
              trailing: TextButton.icon(
                onPressed: _isLoadingLocation || _isSubmitting
                    ? null
                    : _fetchLocation,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Perbarui'),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_isLoadingLocation)
                    Row(
                      children: [
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Mengambil koordinat GPS akurat...',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                      ],
                    )
                  else if (_locationError != null) ...[
                    _InlineAlert(
                      icon: Icons.location_off_rounded,
                      message: _locationError!,
                      backgroundColor:
                          theme.colorScheme.error.withValues(alpha: 0.12),
                      foregroundColor: isDark
                          ? const Color(0xFFFF9CA3)
                          : theme.colorScheme.error,
                    ),
                    if (_locationCanOpenSettings) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () =>
                            ref.read(locationServiceProvider).openAppSettings(),
                        icon: const Icon(Icons.settings_outlined, size: 18),
                        label: const Text('Buka Pengaturan Aplikasi'),
                      ),
                    ],
                  ]
                  else if (_location != null) ...[
                    if (_location!.isMocked) ...[
                      _InlineAlert(
                        icon: Icons.warning_amber_rounded,
                        message:
                            'Terdeteksi lokasi palsu (mock/fake GPS) pada perangkat ini. Jika Anda melanjutkan, absensi akan ditandai Perlu Tinjauan HR dan tercatat pada log audit.',
                        backgroundColor: colors.warningBg,
                        foregroundColor: colors.warningFg,
                      ),
                      const SizedBox(height: 12),
                    ],
                    _GeofenceStatusPill(
                      workMode: _workMode,
                      distanceMeters: _distanceMeters,
                      radiusMeters: branch?.geofenceRadiusM,
                      isOutside: _isOutsideGeofence,
                    ),
                    const SizedBox(height: 10),
                    GeofenceMapPreview(
                      userLat: _location!.latitude,
                      userLng: _location!.longitude,
                      branchLat: branch?.latitude,
                      branchLng: branch?.longitude,
                      radiusMeters: branch?.geofenceRadiusM,
                      workMode: _workMode,
                      isOutside: _isOutsideGeofence,
                      branchName: branch?.name,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _MetricMini(
                            label: 'Koordinat',
                            value:
                                '${_location!.latitude.toStringAsFixed(5)}, ${_location!.longitude.toStringAsFixed(5)}',
                          ),
                        ),
                        const SizedBox(width: 10),
                        _MetricMini(
                          label: 'Akurasi',
                          value: '±${_location!.accuracyMeters.round()} m',
                        ),
                      ],
                    ),
                  ] else
                    Text(
                      'Belum ada data lokasi.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.mutedForeground,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _SectionCard(
              title: 'Foto Selfie',
              icon: Icons.camera_alt_outlined,
              trailing: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _selfieRequired ? colors.warningBg : colors.muted,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _selfieRequired ? 'Wajib' : 'Opsional',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: _selfieRequired
                        ? colors.warningFg
                        : colors.mutedForeground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_selfiePath != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: AspectRatio(
                        aspectRatio: 4 / 3,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.file(
                              File(_selfiePath!),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                color: colors.muted,
                                alignment: Alignment.center,
                                child: const Text('Pratinjau selfie tersimpan'),
                              ),
                            ),
                            const SelfieOvalOverlay(),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isSubmitting ? null : _captureSelfie,
                            icon: const Icon(Icons.camera_front_rounded),
                            label: const Text('Ulangi Foto'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        IconButton(
                          onPressed: _isSubmitting
                              ? null
                              : () => setState(() => _selfiePath = null),
                          tooltip: 'Hapus foto',
                          icon: const Icon(Icons.delete_outline_rounded),
                        ),
                      ],
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 24,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: colors.muted,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.camera_front_outlined,
                            size: 36,
                            color: colors.mutedForeground,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _selfieRequired
                                ? 'Ambil foto wajah dengan kamera depan untuk verifikasi.'
                                : 'Anda dapat melampirkan foto selfie jika diperlukan.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.mutedForeground,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            onPressed: _isSubmitting ? null : _captureSelfie,
                            icon: const Icon(Icons.camera_alt_rounded),
                            label: const Text('Ambil Selfie'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_selfieError != null) ...[
                    const SizedBox(height: 12),
                    _InlineAlert(
                      icon: Icons.no_photography_outlined,
                      message: _selfieError!,
                      backgroundColor:
                          theme.colorScheme.error.withValues(alpha: 0.12),
                      foregroundColor: isDark
                          ? const Color(0xFFFF9CA3)
                          : theme.colorScheme.error,
                    ),
                    if (_selfieCanOpenSettings) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () =>
                            ref.read(locationServiceProvider).openAppSettings(),
                        icon: const Icon(Icons.settings_outlined, size: 18),
                        label: const Text('Buka Pengaturan Aplikasi'),
                      ),
                    ],
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            _SectionCard(
              title: 'Catatan (Opsional)',
              icon: Icons.edit_note_rounded,
              child: TextField(
                controller: _notesController,
                enabled: !_isSubmitting,
                maxLines: 3,
                maxLength: 500,
                decoration: InputDecoration(
                  hintText: widget.isClockOut
                      ? 'Contoh: Selesai sprint review & update tiket.'
                      : 'Contoh: Kunjungan klien / kerja dari cabang.',
                ),
              ),
            ),
            if (_submitError != null) ...[
              const SizedBox(height: 14),
              _InlineAlert(
                icon: Icons.error_outline_rounded,
                message: _submitError!,
                backgroundColor:
                    theme.colorScheme.error.withValues(alpha: 0.12),
                foregroundColor: isDark
                    ? const Color(0xFFFF9CA3)
                    : theme.colorScheme.error,
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: StickyFormBar(
        child: FilledButton.icon(
          onPressed: _isSubmitting ? null : _submit,
          icon: _isSubmitting
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.3,
                    color: theme.colorScheme.onPrimary,
                  ),
                )
              : Icon(
                  widget.isClockOut
                      ? Icons.logout_rounded
                      : Icons.login_rounded,
                ),
          label: Text(
            _isSubmitting
                ? 'Mengirim...'
                : widget.isClockOut
                    ? 'Kirim Clock-Out'
                    : 'Kirim Clock-In',
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _GeofenceStatusPill extends StatelessWidget {
  const _GeofenceStatusPill({
    required this.workMode,
    required this.distanceMeters,
    required this.radiusMeters,
    required this.isOutside,
  });

  final String workMode;
  final int? distanceMeters;
  final int? radiusMeters;
  final bool isOutside;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final (IconData icon, String label, Color bg, Color fg) = switch (workMode) {
      'wfa' => (
          Icons.laptop_mac_rounded,
          distanceMeters != null
              ? 'Mode WFA • Jarak dari cabang ${AppFormatters.distanceMeters(distanceMeters!)}'
              : 'Mode WFA • Koordinat perangkat tercatat',
          colors.infoBg,
          colors.infoFg,
        ),
      _ when distanceMeters == null || radiusMeters == null => (
          Icons.gps_fixed_rounded,
          'Koordinat GPS tercatat',
          colors.infoBg,
          colors.infoFg,
        ),
      _ when isOutside => (
          Icons.warning_amber_rounded,
          'Di luar radius (${AppFormatters.distanceMeters(distanceMeters!)} > ${AppFormatters.distanceMeters(radiusMeters!)}) — ditandai tinjauan HR',
          colors.warningBg,
          colors.warningFg,
        ),
      _ => (
          Icons.check_circle_rounded,
          'Dalam radius kantor (${AppFormatters.distanceMeters(distanceMeters!)} / ${AppFormatters.distanceMeters(radiusMeters!)})',
          colors.successBg,
          colors.successFg,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricMini extends StatelessWidget {
  const _MetricMini({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colors.muted,
        borderRadius: BorderRadius.circular(14),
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
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _InlineAlert extends StatelessWidget {
  const _InlineAlert({
    required this.icon,
    required this.message,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final IconData icon;
  final String message;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: foregroundColor.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: foregroundColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: foregroundColor,
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
