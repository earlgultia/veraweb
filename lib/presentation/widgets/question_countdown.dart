import 'dart:async';

import 'package:flutter/material.dart';

class QuestionCountdown extends StatefulWidget {
  const QuestionCountdown({
    super.key,
    required this.seconds,
    required this.onExpired,
    this.accent,
  });

  final int seconds;
  final VoidCallback onExpired;
  final Color? accent;

  @override
  State<QuestionCountdown> createState() => _QuestionCountdownState();
}

class _QuestionCountdownState extends State<QuestionCountdown> {
  late final Stopwatch _stopwatch;
  Timer? _timer;
  late int _remaining;
  bool _expired = false;

  @override
  void initState() {
    super.initState();
    _remaining = widget.seconds;
    _stopwatch = Stopwatch()..start();
    _timer = Timer.periodic(const Duration(seconds: 1), _onTick);
  }

  void _onTick(Timer timer) {
    if (_expired || !mounted) return;
    final remaining = widget.seconds - _stopwatch.elapsed.inSeconds;
    if (remaining <= 0) {
      _expired = true;
      timer.cancel();
      setState(() => _remaining = 0);
      widget.onExpired();
      return;
    }
    if (remaining != _remaining) setState(() => _remaining = remaining);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _stopwatch.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accent ?? Theme.of(context).colorScheme.primary;
    final fraction = _remaining / widget.seconds;
    final urgent = _remaining <= 5;
    final color = urgent ? Theme.of(context).colorScheme.error : accent;
    return Semantics(
      liveRegion: true,
      label: '$_remaining seconds remaining',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: color.withValues(alpha: .28)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.timer_outlined, size: 18, color: color),
            const SizedBox(width: 7),
            Text(
              '$_remaining s',
              style: TextStyle(fontWeight: FontWeight.w800, color: color),
            ),
            const SizedBox(width: 9),
            SizedBox(
              width: 48,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  minHeight: 5,
                  value: fraction.clamp(0.0, 1.0),
                  color: color,
                  backgroundColor: color.withValues(alpha: .15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
