import 'dart:async';

import 'package:flutter/material.dart';

/// Кнопка управления: при удержании повторяет действие.
class RepeatButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool repeat;

  const RepeatButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.repeat = false,
  });

  @override
  State<RepeatButton> createState() => _RepeatButtonState();
}

class _RepeatButtonState extends State<RepeatButton> {
  Timer? _timer;

  void _start() {
    widget.onPressed();
    if (widget.repeat) {
      _timer?.cancel();
      _timer = Timer.periodic(
        const Duration(milliseconds: 110),
        (_) => widget.onPressed(),
      );
    }
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        onTapDown: (_) => _start(),
        onTapUp: (_) => _stop(),
        onTapCancel: _stop,
        child: Container(
          width: 64,
          height: 64, // >= 48dp — доступная тач-зона
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(widget.icon, size: 32, color: scheme.onPrimaryContainer),
        ),
      ),
    );
  }
}
