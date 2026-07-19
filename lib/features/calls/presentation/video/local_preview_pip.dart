import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import 'video_call_theme.dart';

/// Floating local preview — drag, snap-to-corners, double-tap enlarge, hide.
class LocalPreviewPip extends StatefulWidget {
  const LocalPreviewPip({
    super.key,
    required this.renderer,
    required this.mirror,
    required this.screenShare,
    required this.visible,
    required this.bottomInset,
    required this.topInset,
  });

  final RTCVideoRenderer renderer;
  final bool mirror;
  final bool screenShare;
  final bool visible;
  final double bottomInset;
  final double topInset;

  @override
  State<LocalPreviewPip> createState() => _LocalPreviewPipState();
}

class _LocalPreviewPipState extends State<LocalPreviewPip> with SingleTickerProviderStateMixin {
  Offset _pos = const Offset(16, 140);
  bool _expanded = false;
  bool _dragging = false;
  late final AnimationController _flip;

  Size get _pipSize => _expanded ? const Size(168, 236) : const Size(108, 152);

  @override
  void initState() {
    super.initState();
    _flip = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));
  }

  @override
  void dispose() {
    _flip.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant LocalPreviewPip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.screenShare != widget.screenShare) {
      _flip.forward(from: 0);
    }
  }

  void _snap(Size screen) {
    final size = _pipSize;
    final corners = <Offset>[
      Offset(12, widget.topInset + 12),
      Offset(screen.width - size.width - 12, widget.topInset + 12),
      Offset(12, screen.height - size.height - widget.bottomInset),
      Offset(screen.width - size.width - 12, screen.height - size.height - widget.bottomInset),
    ];
    Offset best = corners.first;
    var bestDist = double.infinity;
    for (final c in corners) {
      final d = (c - _pos).distance;
      if (d < bestDist) {
        bestDist = d;
        best = c;
      }
    }
    setState(() => _pos = best);
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final size = _pipSize;

    return AnimatedOpacity(
      opacity: widget.visible ? 1 : 0,
      duration: const Duration(milliseconds: 220),
      child: IgnorePointer(
        ignoring: !widget.visible,
        child: AnimatedPositioned(
          duration: _dragging ? Duration.zero : const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          left: _pos.dx.clamp(8, math.max(8, screen.width - size.width - 8)),
          top: _pos.dy.clamp(widget.topInset, math.max(widget.topInset, screen.height - size.height - widget.bottomInset)),
          width: size.width,
          height: size.height,
          child: GestureDetector(
            onDoubleTap: () {
              HapticFeedback.selectionClick();
              setState(() => _expanded = !_expanded);
            },
            onPanStart: (_) => setState(() => _dragging = true),
            onPanUpdate: (d) => setState(() => _pos += d.delta),
            onPanEnd: (_) {
              setState(() => _dragging = false);
              _snap(screen);
            },
            child: AnimatedBuilder(
              animation: _flip,
              builder: (context, child) {
                final t = Curves.easeInOut.transform(_flip.value);
                final angle = t < 0.5 ? t * math.pi : (1 - t) * math.pi;
                return Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.001)
                    ..rotateY(angle),
                  child: child,
                );
              },
              child: Semantics(
                label: widget.screenShare ? 'Screen share preview' : 'Local camera preview',
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(VideoCallTheme.pipRadius),
                    boxShadow: VideoCallTheme.softShadow,
                    border: Border.all(color: Colors.white.withValues(alpha: 0.28), width: 1.2),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(VideoCallTheme.pipRadius - 1),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (widget.renderer.srcObject != null)
                          RTCVideoView(
                            widget.renderer,
                            key: ValueKey('local-${widget.renderer.srcObject?.id}-${widget.screenShare}'),
                            mirror: widget.mirror,
                            objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                          )
                        else
                          const ColoredBox(color: Colors.black54),
                        if (widget.screenShare)
                          const Positioned(
                            left: 8,
                            top: 8,
                            child: _PipBadge(icon: Icons.present_to_all_rounded, label: 'Sharing'),
                          ),
                        Positioned(
                          right: 6,
                          bottom: 6,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                color: Colors.black38,
                                child: Icon(
                                  _expanded ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded,
                                  color: Colors.white70,
                                  size: 14,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PipBadge extends StatelessWidget {
  const _PipBadge({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.white),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
