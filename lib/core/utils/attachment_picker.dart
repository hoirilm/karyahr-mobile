import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

class PickedAttachment {
  const PickedAttachment({
    required this.path,
    required this.name,
    required this.sizeBytes,
  });

  final String path;
  final String name;
  final int sizeBytes;

  String get sizeLabel {
    if (sizeBytes >= 1024 * 1024) {
      return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    final kb = (sizeBytes / 1024).ceil();
    return '$kb KB';
  }
}

/// Kontrak pemilihan lampiran PDF/gambar agar mudah di-mock dalam pengujian.
abstract interface class AttachmentPickerService {
  Future<PickedAttachment?> pickFromCamera();
  Future<PickedAttachment?> pickDocument();
}

class DeviceAttachmentPickerService implements AttachmentPickerService {
  DeviceAttachmentPickerService({ImagePicker? imagePicker})
      : _imagePicker = imagePicker ?? ImagePicker();

  final ImagePicker _imagePicker;

  static const List<String> allowedExtensions = [
    'pdf',
    'jpg',
    'jpeg',
    'png',
    'webp',
  ];

  @override
  Future<PickedAttachment?> pickFromCamera() async {
    final file = await _imagePicker.pickImage(
      source: ImageSource.camera,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    if (file == null) return null;
    final length = await file.length();
    return PickedAttachment(
      path: file.path,
      name: file.name.isEmpty ? 'foto_lampiran.jpg' : file.name,
      sizeBytes: length,
    );
  }

  @override
  Future<PickedAttachment?> pickDocument() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
    );
    if (files.isEmpty) return null;
    final picked = files.first;
    final path = picked.path;
    if (path == null || path.isEmpty) return null;
    final size = await File(path).length();
    return PickedAttachment(
      path: path,
      name: picked.name,
      sizeBytes: size,
    );
  }
}

final attachmentPickerServiceProvider = Provider<AttachmentPickerService>(
  (ref) => DeviceAttachmentPickerService(),
);
