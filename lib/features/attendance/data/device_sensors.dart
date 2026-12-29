import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import 'models/attendance_models.dart';

/// Error ramah pengguna dari layanan GPS/kamera perangkat.
class DeviceSensorException implements Exception {
  const DeviceSensorException(this.message);

  final String message;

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
}

class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<ClockLocationSnapshot> getCurrentLocation() async {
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
      );
    }

    if (permission == LocationPermission.deniedForever) {
      throw const DeviceSensorException(
        'Izin lokasi ditolak permanen. Aktifkan di Pengaturan aplikasi.',
      );
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );

    return ClockLocationSnapshot(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracyMeters: position.accuracy,
      isMocked: position.isMocked,
    );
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
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      maxWidth: 1080,
      maxHeight: 1080,
      imageQuality: 78,
    );
    return file?.path;
  }
}

final locationServiceProvider = Provider<LocationService>(
  (ref) => const GeolocatorLocationService(),
);

final selfieCaptureServiceProvider = Provider<SelfieCaptureService>(
  (ref) => ImagePickerSelfieService(),
);
