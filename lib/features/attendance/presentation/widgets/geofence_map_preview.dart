import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Peta mini interaktif radius geofence kantor/cabang menggunakan
/// OpenStreetMap (`flutter_map`) tanpa membutuhkan API key berbayar.
/// Menampilkan marker kantor, lingkaran radius meter, dan titik lokasi user.
class GeofenceMapPreview extends StatelessWidget {
  const GeofenceMapPreview({
    super.key,
    required this.userLat,
    required this.userLng,
    this.branchLat,
    this.branchLng,
    this.radiusMeters,
    this.workMode = 'wfo',
    this.isOutside = false,
    this.branchName,
  });

  final double userLat;
  final double userLng;
  final double? branchLat;
  final double? branchLng;
  final int? radiusMeters;
  final String workMode;
  final bool isOutside;
  final String? branchName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final userPoint = LatLng(userLat, userLng);
    final hasBranch = branchLat != null && branchLng != null;
    final branchPoint = hasBranch ? LatLng(branchLat!, branchLng!) : null;
    final centerPoint = branchPoint ?? userPoint;

    final Color zoneColor;
    if (workMode == 'wfa') {
      zoneColor = colors.infoFg;
    } else if (isOutside) {
      zoneColor = colors.warningFg;
    } else {
      zoneColor = theme.colorScheme.primary;
    }

    final initialZoom = switch (radiusMeters ?? 150) {
      <= 100 => 17.0,
      <= 250 => 16.2,
      <= 500 => 15.3,
      _ => 14.5,
    };

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 176,
        child: Stack(
          children: [
            FlutterMap(
              options: MapOptions(
                initialCenter: hasBranch && isOutside ? userPoint : centerPoint,
                initialZoom: hasBranch && isOutside ? 14.5 : initialZoom,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'id.karyahr.karyahr_mobile',
                  errorTileCallback: (_, _, _) {},
                ),
                if (branchPoint != null && radiusMeters != null)
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: branchPoint,
                        radius: radiusMeters!.toDouble(),
                        useRadiusInMeter: true,
                        color: zoneColor.withValues(alpha: 0.18),
                        borderColor: zoneColor,
                        borderStrokeWidth: 2,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    if (branchPoint != null)
                      Marker(
                        point: branchPoint,
                        width: 36,
                        height: 36,
                        child: Tooltip(
                          message: branchName ?? 'Lokasi Cabang',
                          child: Container(
                            decoration: BoxDecoration(
                              color: zoneColor,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2.5),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.22),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.apartment_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    Marker(
                      point: userPoint,
                      width: 24,
                      height: 24,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF2563EB),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF2563EB)
                                  .withValues(alpha: 0.35),
                              blurRadius: 8,
                              spreadRadius: 3,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Positioned(
              left: 10,
              top: 10,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: colors.card.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 6,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF2563EB),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Anda',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (hasBranch) ...[
                      const SizedBox(width: 8),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: zoneColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Kantor',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Positioned(
              right: 8,
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.card.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '© OSM',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 9.5,
                    color: colors.mutedForeground,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
