import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tetris_game/game/game_logic.dart';
import 'package:tetris_game/game/pieces.dart';

TetrisGame newGame({int level = 0}) =>
    TetrisGame(levelIndex: level, rng: Random(1));

void main() {
  group('Позитивные сценарии', () {
    test('Новая игра: поле пустое, есть текущая фигура', () {
      final g = newGame();
      expect(g.status, GameStatus.playing);
      expect(g.current, isNotNull);
      expect(g.board.expand((r) => r).every((v) => v == 0), isTrue);
      expect(g.score, 0);
    });

    test('Движение вниз по таймеру смещает фигуру на 1 строку', () {
      final g = newGame();
      final before = g.current!.row;
      g.tick();
      expect(g.current!.row, before + 1);
    });

    test('Четыре поворота T-фигуры возвращают исходную форму', () {
      final g = newGame();
      final original = pieceShapes[2].map((r) => List<int>.from(r)).toList();
      g.current = Piece(3, original, 5, 3);
      for (var i = 0; i < 4; i++) {
        g.rotate();
      }
      expect(g.current!.shape, original);
    });

    test('Заполненная линия очищается, начисляются очки', () {
      final g = newGame();
      for (var c = 0; c < 9; c++) {
        g.board[19][c] = 1;
      }
      g.current = Piece(2, [[1]], 0, 9);
      g.hardDrop();
      expect(g.board[19].every((v) => v == 0), isTrue);
      expect(g.levelLines, 1);
      expect(g.score, greaterThanOrEqualTo(100));
    });
  });

  group('Граничные и негативные сценарии', () {
    test('Фигура не выходит за левую границу', () {
      final g = newGame();
      for (var i = 0; i < 20; i++) {
        g.moveLeft();
      }
      final minCol = g.current!.cells.map((c) => c.c).reduce(min);
      expect(minCol, 0);
    });

    test('Фигура не выходит за правую границу', () {
      final g = newGame();
      for (var i = 0; i < 20; i++) {
        g.moveRight();
      }
      final maxCol = g.current!.cells.map((c) => c.c).reduce(max);
      expect(maxCol, TetrisGame.cols - 1);
    });

    test('На паузе управление и таймер не работают', () {
      final g = newGame();
      g.togglePause();
      final row = g.current!.row;
      g.tick();
      g.moveLeft();
      g.hardDrop();
      expect(g.current!.row, row);
      expect(g.status, GameStatus.paused);
    });

    test('Переполнение поля приводит к Game Over', () {
      final g = newGame();
      for (var r = 0; r < 2; r++) {
        for (var c = 3; c < 7; c++) {
          g.board[r][c] = 1;
        }
      }
      g.hardDrop();
      expect(g.status, GameStatus.gameOver);
    });
  });

  group('Уровни', () {
    test('Всего три уровня с растущей скоростью и целью', () {
      expect(kLevels.length, 3);
      expect(kLevels[0].tickMs > kLevels[1].tickMs, isTrue);
      expect(kLevels[1].tickMs > kLevels[2].tickMs, isTrue);
      expect(kLevels[0].goalLines < kLevels[2].goalLines, isTrue);
    });

    test('Уровень 3 содержит препятствия, в каждом ряду есть пробел', () {
      final g = newGame(level: 2);
      var filled = 0;
      for (var r = TetrisGame.rows - 4; r < TetrisGame.rows; r++) {
        expect(g.board[r].contains(0), isTrue);
        filled += g.board[r].where((v) => v != 0).length;
      }
      expect(filled, greaterThan(0));
    });

    test('Цель уровня 1 достигнута — уровень пройден, затем уровень 2', () {
      final g = newGame();
      for (var c = 0; c < 9; c++) {
        g.board[19][c] = 1;
      }
      g.levelLines = kLevels[0].goalLines - 1;
      g.current = Piece(2, [[1]], 0, 9);
      g.hardDrop();
      expect(g.status, GameStatus.levelComplete);
      g.nextLevel();
      expect(g.levelIndex, 1);
      expect(g.status, GameStatus.playing);
      expect(g.levelLines, 0);
    });

    test('Цель уровня 3 достигнута — победа', () {
      final g = newGame(level: 2);
      for (var c = 0; c < TetrisGame.cols; c++) {
        g.board[19][c] = 0;
      }
      for (var c = 0; c < 9; c++) {
        g.board[19][c] = 1;
      }
      g.levelLines = kLevels[2].goalLines - 1;
      g.current = Piece(2, [[1]], 0, 9);
      g.hardDrop();
      expect(g.status, GameStatus.victory);
    });
  });
}
