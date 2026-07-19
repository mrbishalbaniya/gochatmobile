import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import '../../domain/media_url.dart';

/// Hold-to-record / lock / slide-to-cancel voice capture strip.
class VoiceRecorderBar extends StatefulWidget {
  const VoiceRecorderBar({
    super.key,
    required this.onCancel,
    required this.onSend,
  });

  final VoidCallback onCancel;
  final Future<void> Function(File file, int durationMs, String waveform) onSend;

  @override
  State<VoiceRecorderBar> createState() => _VoiceRecorderBarState();
}

class _VoiceRecorderBarState extends State<VoiceRecorderBar> {
  final _recorder = AudioRecorder();
  final _amps = <double>[];
  Timer? _tick;
  Duration _elapsed = Duration.zero;
  bool _locked = false;
  bool _paused = false;
  String? _path;
  bool _starting = true;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final mic = await Permission.microphone.request();
    if (!mic.isGranted) {
      widget.onCancel();
      return;
    }
    final dir = await getTemporaryDirectory();
    final path = p.join(dir.path, 'pulse_voice_${DateTime.now().millisecondsSinceEpoch}.m4a');
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 128000, sampleRate: 44100),
      path: path,
    );
    _path = path;
    _tick = Timer.periodic(const Duration(milliseconds: 80), (_) async {
      if (!mounted || _paused) return;
      final amp = await _recorder.getAmplitude();
      final n = ((amp.current + 50) / 50).clamp(0.08, 1.0);
      setState(() {
        _elapsed += const Duration(milliseconds: 80);
        _amps.add(n.toDouble());
        if (_amps.length > 48) _amps.removeAt(0);
      });
    });
    if (mounted) setState(() => _starting = false);
  }

  Future<void> _togglePause() async {
    if (_paused) {
      await _recorder.resume();
      setState(() => _paused = false);
    } else {
      await _recorder.pause();
      setState(() => _paused = true);
    }
  }

  Future<void> _cancel() async {
    _tick?.cancel();
    try {
      await _recorder.stop();
    } catch (_) {}
    final path = _path;
    if (path != null) {
      try {
        await File(path).delete();
      } catch (_) {}
    }
    widget.onCancel();
  }

  Future<void> _send() async {
    _tick?.cancel();
    final path = await _recorder.stop();
    if (path == null) {
      widget.onCancel();
      return;
    }
    final wave = _amps.map((e) => e.toStringAsFixed(2)).join(',');
    await widget.onSend(File(path), _elapsed.inMilliseconds, wave);
  }

  @override
  void dispose() {
    _tick?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final mm = (_elapsed.inSeconds ~/ 60).toString().padLeft(2, '0');
    final ss = (_elapsed.inSeconds % 60).toString().padLeft(2, '0');

    return Material(
      color: scheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Cancel',
                onPressed: _cancel,
                icon: Icon(Icons.delete_outline_rounded, color: scheme.error),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _starting
                          ? 'Starting…'
                          : _locked
                              ? (_paused ? 'Paused · $mm:$ss' : 'Recording · $mm:$ss')
                              : 'Slide left to cancel · $mm:$ss',
                      style: TextStyle(color: scheme.error, fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 28,
                      child: CustomPaint(
                        painter: _WavePainter(_amps, scheme.primary),
                        size: Size.infinite,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: _locked ? (_paused ? 'Resume' : 'Pause') : 'Lock',
                onPressed: () {
                  if (!_locked) {
                    setState(() => _locked = true);
                  } else {
                    _togglePause();
                  }
                },
                icon: Icon(_locked ? (_paused ? Icons.play_arrow_rounded : Icons.pause_rounded) : Icons.lock_outline_rounded),
              ),
              IconButton.filled(
                onPressed: _starting ? null : _send,
                icon: const Icon(Icons.send_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.amps, this.color);

  final List<double> amps;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (amps.isEmpty) return;
    final paint = Paint()..color = color;
    final w = size.width / math.max(amps.length, 1);
    for (var i = 0; i < amps.length; i++) {
      final h = amps[i] * size.height;
      final x = i * w;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 1, (size.height - h) / 2, math.max(2, w - 2), h),
        const Radius.circular(2),
      );
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) => true;
}

class VoiceNotePlayer extends StatefulWidget {
  const VoiceNotePlayer({
    super.key,
    required this.url,
    required this.mine,
    this.durationMs,
    this.waveform,
  });

  final String url;
  final bool mine;
  final int? durationMs;
  final String? waveform;

  @override
  State<VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends State<VoiceNotePlayer> {
  final _player = AudioPlayer();
  bool _ready = false;
  double _speed = 1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final u = widget.url;
      if (u.startsWith('/') || u.contains(':\\') || u.startsWith('file:')) {
        final path = u.startsWith('file:') ? Uri.parse(u).toFilePath() : u;
        await _player.setFilePath(path);
      } else {
        await _player.setUrl(mediaAbsoluteUrl(u));
      }
      if (mounted) setState(() => _ready = true);
    } catch (_) {}
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.mine ? Colors.white : Theme.of(context).colorScheme.onSurface;
    final bars = (widget.waveform ?? '')
        .split(',')
        .where((e) => e.isNotEmpty)
        .map((e) => double.tryParse(e) ?? 0.3)
        .toList();

    return SizedBox(
      width: 220,
      child: Row(
        children: [
          StreamBuilder<PlayerState>(
            stream: _player.playerStateStream,
            builder: (context, snap) {
              final playing = snap.data?.playing ?? false;
              return IconButton(
                onPressed: !_ready
                    ? null
                    : () async {
                        if (playing) {
                          await _player.pause();
                        } else {
                          await _player.play();
                        }
                      },
                icon: Icon(playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_filled_rounded, color: fg, size: 34),
              );
            },
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 24,
                  child: CustomPaint(
                    painter: _WavePainter(bars.isEmpty ? List.filled(20, 0.35) : bars, fg.withValues(alpha: 0.85)),
                    size: Size.infinite,
                  ),
                ),
                StreamBuilder<Duration>(
                  stream: _player.positionStream,
                  builder: (context, snap) {
                    final pos = snap.data ?? Duration.zero;
                    final total = _player.duration ?? Duration(milliseconds: widget.durationMs ?? 0);
                    String fmt(Duration d) {
                      final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
                      final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
                      return '$m:$s';
                    }
                    return Text('${fmt(pos)} / ${fmt(total)}', style: TextStyle(fontSize: 10, color: fg.withValues(alpha: 0.8)));
                  },
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: !_ready
                ? null
                : () async {
                    final next = _speed >= 2 ? 1.0 : _speed + 0.5;
                    await _player.setSpeed(next);
                    setState(() => _speed = next);
                  },
            child: Text('${_speed}x', style: TextStyle(fontSize: 11, color: fg)),
          ),
        ],
      ),
    );
  }
}
