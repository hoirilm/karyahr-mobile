import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Bar geser konfirmasi akhir (**slide-to-confirm**) bergaya kapsul konsentris
/// untuk mencegah ketukan tidak sengaja saat `Clock-In` / `Clock-Out`.
///
/// Mendukung arah maju (Clock-In: kiri → kanan) maupun mundur (Clock-Out:
/// kanan → kiri), shimmer finite 2×, *tap nudge*, haptic, serta reset otomatis
/// apabila aksi gagal atau dibatalkan.
class SlideToConfirmBar extends StatefulWidget {
  const SlideToConfirmBar({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onConfirmed,
    this.isReverse = false,
    this.isLoading = false,
    this.enabled = true,
  });

  final String title;
  final String subtitle;
  final Future<void> Function() onConfirmed;
  final bool isReverse;
  final bool isLoading;
  final bool enabled;

  @override
  State<SlideToConfirmBar> createState() => _SlideToConfirmBarState();
}

class _SlideToConfirmBarState extends State<SlideToConfirmBar>
    with TickerProviderStateMixin {
  static const double _trackHeight = 60;
  static const double _trackPadding = 5;
  static const double _knobSize = 50;
  static const double _threshold = 0.72;

  late final AnimationController _slideController;
  late final AnimationController _shimmerController;
  late final AnimationController _nudgeController;

  bool _thresholdReached = false;
  bool _isDragging = false;
  int _shimmerRuns = 0;

  bool get _canInteract => widget.enabled && !widget.isLoading;

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed &&
            mounted &&
            _canInteract &&
            _shimmerRuns < 2) {
          _shimmerRuns++;
          _shimmerController.forward(from: 0);
        }
      });
    _nudgeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (!disableAnim && _canInteract && _shimmerRuns == 0) {
      _shimmerRuns = 1;
      _shimmerController.forward(from: 0);
    } else if (disableAnim) {
      _shimmerController.stop();
    }
  }

  @override
  void didUpdateWidget(covariant SlideToConfirmBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isLoading && !widget.isLoading) {
      _thresholdReached = false;
      _isDragging = false;
      _slideController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _slideController.dispose();
    _shimmerController.dispose();
    _nudgeController.dispose();
    super.dispose();
  }

  void _triggerNudge() {
    if (!_canInteract) return;
    HapticFeedback.selectionClick();
    _nudgeController.forward(from: 0);
  }

  Future<void> _completeSlide() async {
    HapticFeedback.mediumImpact();
    await _slideController.animateTo(
      1.0,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
    );
    if (!mounted) return;
    await widget.onConfirmed();
    if (mounted && !widget.isLoading) {
      _thresholdReached = false;
      await _slideController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _onDragStart(DragStartDetails details) {
    if (!_canInteract) return;
    _isDragging = true;
    _slideController.stop();
  }

  void _onDragUpdate(DragUpdateDetails details, double maxSlide) {
    if (!_canInteract || maxSlide <= 0) return;
    final signedDelta =
        widget.isReverse ? -details.delta.dx : details.delta.dx;
    final next =
        (_slideController.value + signedDelta / maxSlide).clamp(0.0, 1.0);
    _slideController.value = next;

    final reached = next >= _threshold;
    if (reached && !_thresholdReached) {
      HapticFeedback.selectionClick();
    }
    _thresholdReached = reached;
  }

  void _onDragEnd(DragEndDetails details) {
    if (!_canInteract) return;
    _isDragging = false;
    final vx = details.primaryVelocity ?? 0;
    final flickedForward = widget.isReverse ? vx < -550 : vx > 550;

    if (_slideController.value >= _threshold ||
        (flickedForward && _slideController.value >= 0.35)) {
      _completeSlide();
    } else {
      _thresholdReached = false;
      _slideController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isActive = widget.isReverse;

    final trackGradient = isActive
        ? LinearGradient(
            colors: isDark
                ? const [Color(0xFF145249), Color(0xFF1A3A40)]
                : const [Color(0xFF00695C), Color(0xFF004D40)],
          )
        : LinearGradient(
            colors: isDark
                ? const [Color(0xFF164F4B), Color(0xFF0F3138)]
                : const [Color(0xFF00897B), Color(0xFF00695C)],
          );

    final fillColor = isActive
        ? const Color(0xFF7BE0B8).withValues(alpha: 0.36)
        : Colors.white.withValues(alpha: 0.24);

    final labelText = widget.isLoading ? 'Mengirim…' : widget.title;

    return Semantics(
      key: const ValueKey('attendance-confirm-slider'),
      slider: _canInteract,
      button: _canInteract,
      label: labelText,
      onTap: _canInteract ? () => _completeSlide() : null,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxSlide = (constraints.maxWidth -
                  (_trackPadding * 2) -
                  _knobSize)
              .clamp(1.0, double.infinity);

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _triggerNudge,
            onHorizontalDragStart: _onDragStart,
            onHorizontalDragUpdate: (d) => _onDragUpdate(d, maxSlide),
            onHorizontalDragEnd: _onDragEnd,
            child: AnimatedBuilder(
              animation: Listenable.merge([
                _slideController,
                _shimmerController,
                _nudgeController,
              ]),
              builder: (context, _) {
                final progress = widget.isLoading ? 1.0 : _slideController.value;
                final nudgeT = _nudgeController.value;
                final nudgeOffset =
                    (nudgeT < 0.5 ? nudgeT * 2 : (1 - nudgeT) * 2) * 16.0;
                final slidePx = (progress * maxSlide) +
                    (_isDragging || !_canInteract ? 0.0 : nudgeOffset);

                final knobLeft = isActive
                    ? (_trackPadding + maxSlide - slidePx)
                        .clamp(_trackPadding, _trackPadding + maxSlide)
                    : (_trackPadding + slidePx)
                        .clamp(_trackPadding, _trackPadding + maxSlide);

                final innerTrackWidth =
                    (constraints.maxWidth - 2.0).clamp(1.0, double.infinity);
                final fillWidth = (_trackHeight - 2.0 + slidePx)
                    .clamp(_trackHeight - 2.0, innerTrackWidth);
                final fillOpacity = (slidePx / 18.0).clamp(0.0, 1.0);
                final labelOpacity = widget.isLoading
                    ? 1.0
                    : (1.0 - (progress * 1.45)).clamp(0.0, 1.0);

                final shimmerPos = isActive
                    ? 1.2 - (_shimmerController.value * 2.4)
                    : -1.2 + (_shimmerController.value * 2.4);

                final labelContent = Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: widget.isLoading
                      ? CrossAxisAlignment.center
                      : (isActive
                          ? CrossAxisAlignment.end
                          : CrossAxisAlignment.start),
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isActive && _canInteract) ...[
                          Icon(
                            Icons.keyboard_double_arrow_left_rounded,
                            size: 16,
                            color: Colors.white.withValues(alpha: 0.90),
                          ),
                          const SizedBox(width: 2),
                        ],
                        Flexible(
                          child: Text(
                            labelText,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.1,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (!isActive && _canInteract) ...[
                          const SizedBox(width: 2),
                          Icon(
                            Icons.keyboard_double_arrow_right_rounded,
                            size: 16,
                            color: Colors.white.withValues(alpha: 0.90),
                          ),
                        ],
                      ],
                    ),
                    if (!widget.isLoading)
                      Text(
                        widget.subtitle,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.80),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                );

                return Opacity(
                  opacity: widget.enabled || widget.isLoading ? 1.0 : 0.62,
                  child: Container(
                    height: _trackHeight,
                    decoration: BoxDecoration(
                      gradient: trackGradient,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.22),
                        width: 1.0,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (fillOpacity > 0.001)
                            Positioned(
                              top: 0,
                              bottom: 0,
                              left: isActive ? null : 0,
                              right: isActive ? 0 : null,
                              width: fillWidth,
                              child: Opacity(
                                opacity: fillOpacity,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: fillColor,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              ),
                            ),
                          Positioned.fill(
                            child: Padding(
                              padding: EdgeInsets.only(
                                left: isActive ? 20 : 66,
                                right: isActive ? 66 : 20,
                              ),
                              child: Align(
                                alignment: widget.isLoading
                                    ? Alignment.center
                                    : (isActive
                                        ? Alignment.centerRight
                                        : Alignment.centerLeft),
                                child: Opacity(
                                  opacity: labelOpacity,
                                  child: _canInteract
                                      ? ShaderMask(
                                          blendMode: BlendMode.srcIn,
                                          shaderCallback: (bounds) =>
                                              LinearGradient(
                                            begin: Alignment(
                                              shimmerPos - 0.55,
                                              0,
                                            ),
                                            end: Alignment(
                                              shimmerPos + 0.55,
                                              0,
                                            ),
                                            colors: [
                                              Colors.white
                                                  .withValues(alpha: 0.74),
                                              Colors.white,
                                              Colors.white
                                                  .withValues(alpha: 0.74),
                                            ],
                                          ).createShader(bounds),
                                          child: labelContent,
                                        )
                                      : labelContent,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: knobLeft,
                            top: _trackPadding,
                            child: Container(
                              width: _knobSize,
                              height: _knobSize,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isActive
                                    ? const Color(0xFFD3F1EC)
                                    : Colors.white,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.18),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: widget.isLoading
                                  ? const Padding(
                                      padding: EdgeInsets.all(14),
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.3,
                                        color: Color(0xFF005A50),
                                      ),
                                    )
                                  : Icon(
                                      isActive
                                          ? Icons.logout_rounded
                                          : Icons.login_rounded,
                                      size: 22,
                                      color: isActive
                                          ? const Color(0xFF003B34)
                                          : const Color(0xFF005A50),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
