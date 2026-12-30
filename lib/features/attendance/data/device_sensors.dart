import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import 'models/attendance_models.dart';

/// Error ramah pengguna dari layanan GPS/kamera perangkat.
class DeviceSensorException implements Exception {
  const DeviceSensorException(
    this.message, {
    this.canOpenSettings = false,
  });

  final String message;
  final bool canOpenSettings;

  @override
  String toString() => message;
}

/// Kontrak layanan GPS agar mudah di-mock dalam pengujian widget.
abstract interface class LocationService {
  Future<ClockLocationSnapshot> getCurrentLocation();

  int distanceMeters({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  });

  Future<void> openAppSettings() async {}
}

class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<ClockLocationSnapshot> getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw const DeviceSensorException(
          'Layanan lokasi (GPS) nonaktif. Aktifkan GPS terlebih dahulu.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        throw const DeviceSensorException(
          'Izin lokasi diperlukan untuk mencatat absensi.',
          canOpenSettings: true,
        );
      }

      if (permission == LocationPermission.deniedForever) {
        throw const DeviceSensorException(
          'Izin lokasi ditolak permanen. Aktifkan di Pengaturan aplikasi.',
          canOpenSettings: true,
        );
      }

      Position position;
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 15),
          ),
        );
      } on TimeoutException {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 12),
          ),
        );
      }

      return ClockLocationSnapshot(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: position.accuracy,
        isMocked: position.isMocked,
      );
    } on DeviceSensorException {
      rethrow;
    } on LocationServiceDisabledException {
      throw const DeviceSensorException(
        'Layanan lokasi (GPS) nonaktif. Aktifkan GPS terlebih dahulu.',
      );
    } on PermissionDeniedException {
      throw const DeviceSensorException(
        'Izin lokasi ditolak. Aktifkan izin Lokasi di Pengaturan aplikasi.',
        canOpenSettings: true,
      );
    } on TimeoutException {
      throw const DeviceSensorException(
        'Waktu pencarian GPS habis. Coba pindah ke dekat jendela/area terbuka lalu ketuk Perbarui.',
      );
    } on PlatformException catch (e) {
      if (kDebugMode) {
        debugPrint('Geolocator PlatformException(${e.code}): ${e.message}');
      }
      throw DeviceSensorException(
        kDebugMode
            ? 'Gagal mengakses lokasi (${e.code}): ${e.message ?? 'tidak diketahui'}'
            : 'Gagal mengakses lokasi perangkat. Periksa izin lokasi di Pengaturan.',
        canOpenSettings: e.code.toLowerCase().contains('permission'),
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Geolocator unexpected error: $e');
      }
      throw DeviceSensorException(
        kDebugMode
            ? 'Gagal mengambil koordinat GPS ($e).'
            : 'Gagal mengambil koordinat GPS. Pastikan sinyal lokasi baik lalu coba lagi.',
      );
    }
  }

  @override
  int distanceMeters({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) {
    return Geolocator.distanceBetween(
      startLat,
      startLng,
      endLat,
      endLng,
    ).round();
  }

  @override
  Future<void> openAppSettings() async {
    await Geolocator.openAppSettings();
  }
}

/// Kontrak pengambilan foto selfie agar mudah di-mock dalam pengujian widget.
abstract interface class SelfieCaptureService {
  Future<String?> captureFrontSelfie();
}

class ImagePickerSelfieService implements SelfieCaptureService {
  ImagePickerSelfieService({ImagePicker? picker})
      : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<String?> captureFrontSelfie() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 1080,
        maxHeight: 1080,
        imageQuality: 78,
      );
      return file?.path;
    } on PlatformException catch (e) {
      if (kDebugMode) {
        debugPrint('ImagePicker PlatformException(${e.code}): ${e.message}');
      }
      final message = switch (e.code) {
        'camera_access_denied' =>
          'Izin kamera ditolak. Aktifkan izin Kamera di Pengaturan aplikasi.',
        'already_active' => 'Kamera sedang dibuka. Tunggu sebentar lalu coba lagi.',
        'no_available_camera' => 'Kamera tidak tersedia pada perangkat ini.',
        _ => kDebugMode
            ? 'Gagal membuka kamera (${e.code}): ${e.message ?? 'tidak diketahui'}'
            : 'Gagal membuka kamera. Pastikan izin kamera telah diaktifkan.',
      };
      throw DeviceSensorException(
        message,
        canOpenSettings: e.code == 'camera_access_denied',
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('ImagePicker unexpected error: $e');
      }
      throw DeviceSensorException(
        kDebugMode
            ? 'Gagal membuka kamera ($e).'
            : 'Gagal membuka kamera. Pastikan izin kamera telah diaktifkan.',
      );
    }
  }
}

final locationServiceProvider = Provider<LocationService>(
  (ref) => const GeolocatorLocationService(),
);

final selfieCaptureServiceProvider = Provider<SelfieCaptureService>(
  (ref) => ImagePickerSelfieService(),
);
