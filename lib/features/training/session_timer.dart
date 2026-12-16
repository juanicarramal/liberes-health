/// Temporizador de descanso configurable con pausa/reanudación.
///
/// Determinístico y local: no usa red ni notificaciones del sistema en
/// modo demo. El estado de pausa se persiste en el Ledger para que la
/// sesión sobreviva al cierre de la app (HEALTH05: persistencia tras cierre).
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
  });

  final int initialSeconds;
  final VoidCallback? onComplete;
  final bool compact;

  @override
  State<SessionTimer> createState() => SessionTimerState();
}

class SessionTimerState extends State<SessionTimer> {
  late int _remaining;
  Timer? _ticker;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    _remaining = widget.initialSeconds;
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
    setState(() => _running = true);
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), _tick);
  }

  void pause() {
    _ticker?.cancel();
    setState(() => _running = false);
  }

  void reset() {
    _ticker?.cancel();
    setState(() {
      _remaining = widget.initialSeconds;
      _running = false;
    });
  }

  void adjust(int delta) {
    _ticker?.cancel();
    setState(() {
      _remaining = (_remaining + delta).clamp(0, 3600);
      _running = false;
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
            icon: const Icon(Icons.remove_circle_outline, size: 20),
            onPressed: () => adjust(-15),
            tooltip: 'Restar 15s',
            visualDensity: VisualDensity.compact,
          ),
          Text(
            _display,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -.5,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline, size: 20),
            onPressed: () => adjust(15),
            tooltip: 'Sumar 15s',
            visualDensity: VisualDensity.compact,
          ),
          const SizedBox(width: 4),
          if (_running)
            IconButton(
              icon: const Icon(Icons.pause_circle_outline, size: 28),
              onPressed: pause,
              tooltip: 'Pausar',
              color: accent,
            )
          else
            IconButton(
              icon: const Icon(Icons.play_circle_outline, size: 28),
              onPressed: _remaining > 0 ? start : null,
              tooltip: 'Iniciar',
              color: forest,
            ),
          IconButton(
            icon: const Icon(Icons.replay_rounded, size: 20),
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
            fontSize: 42,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.5,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.filledTonal(
              onPressed: () => adjust(-30),
              icon: const Icon(Icons.remove_rounded),
              tooltip: 'Restar 30s',
            ),
            const SizedBox(width: 12),
            if (_running)
              FilledButton.icon(
                onPressed: pause,
                icon: const Icon(Icons.pause_rounded),
                label: const Text('Pausar'),
              )
            else
              FilledButton.icon(
                onPressed: _remaining > 0 ? start : null,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Iniciar'),
              ),
            const SizedBox(width: 12),
            IconButton.filledTonal(
              onPressed: () => adjust(30),
              icon: const Icon(Icons.add_rounded),
              tooltip: 'Sumar 30s',
            ),
            const SizedBox(width: 12),
            IconButton.outlined(
              onPressed: reset,
              icon: const Icon(Icons.replay_rounded),
              tooltip: 'Reiniciar',
            ),
          ],
        ),
      ],
    );
  }
}
