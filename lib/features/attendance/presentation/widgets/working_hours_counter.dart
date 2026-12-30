import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Penghitung durasi kerja berjalan (live stopwatch) sejak `clockInAt` yang
/// disinkronkan terhadap offset `server_now` agar akurat di semua perangkat.
class WorkingHoursCounter extends StatefulWidget {
  const WorkingHoursCounter({
    super.key,
    required this.clockInAtRaw,
    required this.serverNowRaw,
    required this.fetchedAtUtc,
  });

  final String clockInAtRaw;
  final String serverNowRaw;
  final DateTime fetchedAtUtc;

  @override
  State<WorkingHoursCounter> createState() => _WorkingHoursCounterState();
}

class _WorkingHoursCounterState extends State<WorkingHoursCounter> {
  Timer? _timer;
  late Duration _elapsed;

  @override
  void initState() {
    super.initState();
    _elapsed = _computeElapsed();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _elapsed = _computeElapsed();
      });
    });
  }

  @override
  void didUpdateWidget(covariant WorkingHoursCounter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.clockInAtRaw != widget.clockInAtRaw ||
        oldWidget.serverNowRaw != widget.serverNowRaw ||
        oldWidget.fetchedAtUtc != widget.fetchedAtUtc) {
      _elapsed = _computeElapsed();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Duration _computeElapsed() {
    final clockInUtc = DateTime.tryParse(widget.clockInAtRaw)?.toUtc();
    final serverUtc = DateTime.tryParse(widget.serverNowRaw)?.toUtc();
    if (clockInUtc == null) return Duration.zero;
    final nowUtc = serverUtc != null
        ? serverUtc.add(DateTime.now().toUtc().difference(widget.fetchedAtUtc))
        : DateTime.now().toUtc();
    final diff = nowUtc.difference(clockInUtc);
    return diff.isNegative ? Duration.zero : diff;
  }

  String _format(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: Color(0xFF7BE0B8),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'Sedang bekerja • ${_format(_elapsed)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
