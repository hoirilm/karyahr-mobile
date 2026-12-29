import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

/// Mengambil nama perangkat ramah pengguna untuk field `device_name` saat login
/// Laravel Sanctum (`max:100`).
abstract final class DeviceInfoHelper {
  static Future<String> getDeviceName() async {
    try {
      final plugin = DeviceInfoPlugin();
      if (kIsWeb) {
        final info = await plugin.webBrowserInfo;
        return _truncate('Web ${info.browserName.name}');
      }

      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          final info = await plugin.androidInfo;
          final brand = info.manufacturer.trim();
          final model = info.model.trim();
          final combined = [
            if (brand.isNotEmpty) brand,
            if (model.isNotEmpty && !model.toLowerCase().contains(brand.toLowerCase()))
              model,
          ].join(' ');
          return _truncate(combined.isEmpty ? 'Android Device' : combined);
        case TargetPlatform.iOS:
          final info = await plugin.iosInfo;
          final name = info.utsname.machine.trim();
          return _truncate(name.isEmpty ? 'iPhone' : 'iOS $name');
        case TargetPlatform.macOS:
          final info = await plugin.macOsInfo;
          return _truncate('macOS ${info.model}');
        case TargetPlatform.windows:
          final info = await plugin.windowsInfo;
          return _truncate('Windows ${info.productName}');
        case TargetPlatform.linux:
          final info = await plugin.linuxInfo;
          return _truncate('Linux ${info.name}');
        case TargetPlatform.fuchsia:
          return 'Fuchsia Device';
      }
    } catch (_) {
      return 'KaryaHR Mobile';
    }
  }

  static String _truncate(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 'KaryaHR Mobile';
    return trimmed.length <= 100 ? trimmed : trimmed.substring(0, 100);
  }
}
