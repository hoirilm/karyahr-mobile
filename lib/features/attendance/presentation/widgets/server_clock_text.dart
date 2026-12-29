import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/formatters.dart';

/// Menampilkan jam real-time yang disinkronkan ke `server_now` dan offset
/// timezone cabang dari server (tidak bergantung pada jam/timezone perangkat).
class ServerClockText extends StatefulWidget {
  const ServerClockText({
    super.key,
    required this.serverNowRaw,
    required this.fetchedAtUtc,
    required this.timezone,
    this.timeStyle,
    this.dateStyle,
    this.showDate = true,
  });

  final String serverNowRaw;
  final DateTime fetchedAtUtc;
  final String timezone;
  final TextStyle? timeStyle;
  final TextStyle? dateStyle;
  final bool showDate;

  @override
  State<ServerClockText> createState() => _ServerClockTextState();
}

class _ServerClockTextState extends State<ServerClockText> {
  Timer? _timer;
  late DateTime _nowInBranchTz;

  @override
  void initState() {
    super.initState();
    _nowInBranchTz = _computeBranchNow();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _nowInBranchTz = _computeBranchNow();
      });
    });
  }

  @override
  void didUpdateWidget(covariant ServerClockText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.serverNowRaw != widget.serverNowRaw ||
        oldWidget.fetchedAtUtc != widget.fetchedAtUtc) {
      _nowInBranchTz = _computeBranchNow();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  DateTime _computeBranchNow() {
    final parsedUtc = DateTime.tryParse(widget.serverNowRaw)?.toUtc();
    final offset = AppFormatters.parseIsoOffset(widget.serverNowRaw);
    if (parsedUtc == null) {
      return DateTime.now().toUtc().add(offset);
    }
    final elapsed = DateTime.now().toUtc().difference(widget.fetchedAtUtc);
    return parsedUtc.add(elapsed).add(offset);
  }

  @override
  Widget build(BuildContext context) {
    final tzLabel = AppFormatters.timezoneAbbr(widget.timezone);
    final timeText = '${AppFormatters.clockHms(_nowInBranchTz)} $tzLabel';
    final dateText = AppFormatters.dateFullWithDay(_nowInBranchTz);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          timeText,
          style: widget.timeStyle ??
              Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    letterSpacing: -0.5,
                  ),
        ),
        if (widget.showDate) ...[
          const SizedBox(height: 2),
          Text(
            dateText,
            style: widget.dateStyle ?? Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}
