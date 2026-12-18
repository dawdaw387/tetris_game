import 'package:flutter/material.dart';

import '../game/game_logic.dart';
import '../game/pieces.dart';

/// Цвета фигур: индекс = тип (0 не используется, 8 — "мусор").
const List<Color> kPieceColors = [
  Colors.transparent,
  Color(0xFF26C6DA), // I
  Color(0xFFFFD54F), // O
  Color(0xFFAB47BC), // T
  Color(0xFF66BB6A), // S
  Color(0xFFEF5350), // Z
  Color(0xFF5C6BC0), // J
  Color(0xFFFF9800), // L
  Color(0xFF78909C), // мусор
];

void _drawCell(Canvas canvas, double x, double y, double size, Color color) {
  final rect = RRect.fromRectAndRadius(
    Rect.fromLTWH(x + 1, y + 1, size - 2, size - 2),
    Radius.circular(size * 0.15),
  );
  canvas.drawRRect(rect, Paint()..color = color);
  canvas.drawRRect(
    rect,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = Colors.white24,
  );
}

class BoardPainter extends CustomPainter {
  final TetrisGame game;
  BoardPainter(this.game);

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / TetrisGame.cols;

    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF111418));

    final grid = Paint()
      ..color = const Color(0x22FFFFFF)
      ..strokeWidth = 1;
    for (var i = 0; i <= TetrisGame.cols; i++) {
      canvas.drawLine(Offset(i * cell, 0), Offset(i * cell, size.height), grid);
    }
    for (var i = 0; i <= TetrisGame.rows; i++) {
      canvas.drawLine(Offset(0, i * cell), Offset(size.width, i * cell), grid);
    }

    for (var r = 0; r < TetrisGame.rows; r++) {
      for (var c = 0; c < TetrisGame.cols; c++) {
        final v = game.board[r][c];
        if (v != 0) _drawCell(canvas, c * cell, r * cell, cell, kPieceColors[v]);
      }
    }

    final cur = game.current;
    if (cur != null && game.status != GameStatus.gameOver) {
      // "тень" — куда упадёт фигура
      final g = game.ghostOffset;
      final ghostPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = kPieceColors[cur.type].withOpacity(0.6);
      for (final cl in cur.cells) {
        final rr = cl.r + g;
        if (rr >= 0) {
          canvas.drawRect(
            Rect.fromLTWH(cl.c * cell + 2, rr * cell + 2, cell - 4, cell - 4),
            ghostPaint,
          );
        }
      }
      for (final cl in cur.cells) {
        if (cl.r >= 0) {
          _drawCell(canvas, cl.c * cell, cl.r * cell, cell, kPieceColors[cur.type]);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant BoardPainter oldDelegate) => true;
}

/// Превью следующей фигуры.
class NextPiecePainter extends CustomPainter {
  final int type;
  NextPiecePainter(this.type);

  @override
  void paint(Canvas canvas, Size size) {
    final shape = pieceShapes[type - 1];
    final n = shape.length;
    final cell = size.width / 4;
    final offset = (4 - n) / 2 * cell;
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        if (shape[r][c] != 0) {
          _drawCell(canvas, offset + c * cell, offset + r * cell, cell, kPieceColors[type]);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant NextPiecePainter oldDelegate) =>
      oldDelegate.type != type;
}
