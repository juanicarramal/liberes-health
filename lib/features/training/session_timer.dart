/// Temporizador de descanso configurable con pausa/reanudación.
///
/// Determinístico y local: no usa red ni notificaciones del sistema en
/// modo demo. Persiste timestamps para reconstruir el estado al reabrir.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/design.dart';

class SessionTimer extends StatefulWidget {
  const SessionTimer({
    super.key,
    required this.initialSeconds,
    this.onComplete,
    this.compact = false,
    this.startTimestamp,
    this.pauseTimestamp,
  });

  final int initialSeconds;
  final VoidCallback? onComplete;
  final bool compact;
  final DateTime? startTimestamp;
  final DateTime? pauseTimestamp;

  @override
  State<SessionTimer> createState() => SessionTimerState();
}

class SessionTimerState extends State<SessionTimer> {
  late int _remaining;
  Timer? _ticker;
  bool _running = false;
  DateTime? _lastResume;

  @override
  void initState() {
    super.initState();
    _remaining = widget.initialSeconds;
    _restoreState();
  }

  void _restoreState() {
    // Restaura el estado desde timestamps si existen.
    if (widget.startTimestamp != null && widget.pauseTimestamp == null) {
      final elapsed = DateTime.now().difference(widget.startTimestamp!).inSeconds;
      _remaining = (widget.initialSeconds - elapsed).clamp(0, widget.initialSeconds);
      if (_remaining > 0) {
        _lastResume = widget.startTimestamp;
        _running = true;
        _ticker?.cancel();
        _ticker = Timer.periodic(const Duration(seconds: 1), _tick);
      }
    } else if (widget.startTimestamp != null && widget.pauseTimestamp != null) {
      final elapsed = widget.pauseTimestamp!.difference(widget.startTimestamp!).inSeconds;
      _remaining = (widget.initialSeconds - elapsed).clamp(0, widget.initialSeconds);
      _running = false;
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _tick(Timer timer) {
    if (_remaining <= 1) {
      _ticker?.cancel();
      setState(() {
        _remaining = 0;
        _running = false;
      });
      widget.onComplete?.call();
    } else {
      setState(() => _remaining--);
    }
  }

  void start() {
    if (_running || _remaining == 0) return;
    setState(() {
      _running = true;
      _lastResume = DateTime.now();
    });
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), _tick);
  }

  void pause() {
    _ticker?.cancel();
    setState(() {
      _running = false;
      _lastResume = null;
    });
  }

  void reset() {
    _ticker?.cancel();
    setState(() {
      _remaining = widget.initialSeconds;
      _running = false;
      _lastResume = null;
    });
  }

  void adjust(int delta) {
    _ticker?.cancel();
    setState(() {
      _remaining = (_remaining + delta).clamp(0, 3600);
      _running = false;
      _lastResume = null;
    });
  }

  String get _display {
    final minutes = _remaining ~/ 60;
    final seconds = _remaining % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.remove_circle_outline, size: 24),
            onPressed: () => adjust(-15),
            tooltip: 'Restar 15s',
            visualDensity: VisualDensity.compact,
          ),
          Text(
            _display,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -.5,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline, size: 24),
            onPressed: () => adjust(15),
            tooltip: 'Sumar 15s',
            visualDensity: VisualDensity.compact,
          ),
          const SizedBox(width: 8),
          if (_running)
            IconButton.filled(
              icon: const Icon(Icons.pause_rounded, size: 28),
              onPressed: pause,
              tooltip: 'Pausar',
              style: IconButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
              ),
            )
          else
            IconButton.filled(
              icon: const Icon(Icons.play_arrow_rounded, size: 28),
              onPressed: _remaining > 0 ? start : null,
              tooltip: 'Iniciar',
              style: IconButton.styleFrom(
                backgroundColor: forest,
                foregroundColor: Colors.white,
              ),
            ),
          IconButton(
            icon: const Icon(Icons.replay_rounded, size: 24),
            onPressed: reset,
            tooltip: 'Reiniciar',
            visualDensity: VisualDensity.compact,
          ),
        ],
      );
    }

    return Column(
      children: [
        Text(
          _display,
          style: const TextStyle(
            fontSize: 56,
            fontWeight: FontWeight.w800,
            letterSpacing: -2,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FilledButton.tonalIcon(
              onPressed: () => adjust(-30),
              icon: const Icon(Icons.remove_rounded),
              label: const Text('30s'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              ),
            ),
            const SizedBox(width: 16),
            if (_running)
              FilledButton.icon(
                onPressed: pause,
                icon: const Icon(Icons.pause_rounded, size: 28),
                label: const Text('Pausar'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              )
            else
              FilledButton.icon(
                onPressed: _remaining > 0 ? start : null,
                icon: const Icon(Icons.play_arrow_rounded, size: 28),
                label: const Text('Iniciar'),
                style: FilledButton.styleFrom(
                  backgroundColor: forest,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
            const SizedBox(width: 16),
            FilledButton.tonalIcon(
              onPressed: () => adjust(30),
              icon: const Icon(Icons.add_rounded),
              label: const Text('30s'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: reset,
          icon: const Icon(Icons.replay_rounded),
          label: const Text('Reiniciar'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
        ),
      ],
    );
  }
}
