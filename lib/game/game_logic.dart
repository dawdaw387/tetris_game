import 'dart:math';

import 'pieces.dart';

enum GameStatus { playing, paused, levelComplete, gameOver, victory }

/// Настройки уровня.
class LevelConfig {
  final int number;
  final String name;
  final String description;
  final int tickMs; // интервал автоматического падения
  final int goalLines; // сколько линий нужно собрать
  final int garbageRows; // сколько "мусорных" рядов в начале уровня

  const LevelConfig({
    required this.number,
    required this.name,
    required this.description,
    required this.tickMs,
    required this.goalLines,
    required this.garbageRows,
  });
}

const List<LevelConfig> kLevels = [
  LevelConfig(
    number: 1,
    name: 'Разминка',
    description: 'Медленная скорость, цель — 10 линий',
    tickMs: 800,
    goalLines: 10,
    garbageRows: 0,
  ),
  LevelConfig(
    number: 2,
    name: 'Скорость',
    description: 'Фигуры падают быстрее, цель — 15 линий',
    tickMs: 500,
    goalLines: 15,
    garbageRows: 0,
  ),
  LevelConfig(
    number: 3,
    name: 'Хаос',
    description: 'Быстро и с препятствиями на поле, цель — 20 линий',
    tickMs: 300,
    goalLines: 20,
    garbageRows: 4,
  ),
];

class Cell {
  final int r;
  final int c;
  const Cell(this.r, this.c);
}

/// Падающая фигура (неизменяемая: каждое движение создаёт новый объект).
class Piece {
  final int type;
  final List<List<int>> shape;
  final int row;
  final int col;

  const Piece(this.type, this.shape, this.row, this.col);

  Piece moved(int dr, int dc) => Piece(type, shape, row + dr, col + dc);

  /// Поворот по часовой стрелке.
  Piece rotated() {
    final n = shape.length;
    final rot = List.generate(
      n,
      (r) => List.generate(n, (c) => shape[n - 1 - c][r]),
    );
    return Piece(type, rot, row, col);
  }

  List<Cell> get cells {
    final result = <Cell>[];
    for (var r = 0; r < shape.length; r++) {
      for (var c = 0; c < shape[r].length; c++) {
        if (shape[r][c] != 0) result.add(Cell(row + r, col + c));
      }
    }
    return result;
  }
}

class TetrisGame {
  static const int rows = 20;
  static const int cols = 10;
  static const List<int> _lineScores = [0, 100, 300, 500, 800];

  final Random _rng;
  final List<int> _bag = [];

  /// Поле: 0 — пусто, 1..7 — тип фигуры, 8 — "мусор".
  late List<List<int>> board;
  Piece? current;
  int nextType = 1;

  int levelIndex;
  int score;
  int levelLines = 0;
  int totalLines = 0;
  GameStatus status = GameStatus.playing;

  TetrisGame({this.levelIndex = 0, this.score = 0, Random? rng})
      : _rng = rng ?? Random() {
    _startLevel();
  }

  LevelConfig get config => kLevels[levelIndex];

  // ---------- управление уровнями ----------

  void _startLevel() {
    board = List.generate(rows, (_) => List.filled(cols, 0));
    levelLines = 0;
    _addGarbage(config.garbageRows);
    _bag.clear();
    nextType = _drawType();
    status = GameStatus.playing;
    _spawn();
  }

  void nextLevel() {
    if (status != GameStatus.levelComplete) return;
    if (levelIndex < kLevels.length - 1) {
      levelIndex++;
      _startLevel();
    }
  }

  void _addGarbage(int count) {
    for (var i = 0; i < count; i++) {
      final row = rows - 1 - i;
      for (var c = 0; c < cols; c++) {
        board[row][c] = _rng.nextDouble() < 0.7 ? 8 : 0;
      }
      // гарантируем хотя бы одну дыру, чтобы ряд не был полным
      board[row][_rng.nextInt(cols)] = 0;
    }
  }

  // ---------- генерация фигур (мешок из 7) ----------

  int _drawType() {
    if (_bag.isEmpty) {
      _bag.addAll([1, 2, 3, 4, 5, 6, 7]);
      _bag.shuffle(_rng);
    }
    return _bag.removeLast();
  }

  void _spawn() {
    final type = nextType;
    nextType = _drawType();
    final shape = pieceShapes[type - 1].map((r) => List<int>.from(r)).toList();
    final piece = Piece(type, shape, 0, (cols - shape.length) ~/ 2);
    if (_collides(piece)) {
      current = piece;
      status = GameStatus.gameOver;
    } else {
      current = piece;
    }
  }

  // ---------- проверки ----------

  bool _collides(Piece p) {
    for (final cell in p.cells) {
      if (cell.c < 0 || cell.c >= cols || cell.r >= rows) return true;
      if (cell.r >= 0 && board[cell.r][cell.c] != 0) return true;
    }
    return false;
  }

  bool _tryMove(int dr, int dc) {
    final p = current;
    if (p == null) return false;
    final moved = p.moved(dr, dc);
    if (_collides(moved)) return false;
    current = moved;
    return true;
  }

  /// На сколько строк фигура может упасть (для "тени").
  int get ghostOffset {
    final p = current;
    if (p == null) return 0;
    var d = 0;
    while (!_collides(p.moved(d + 1, 0))) {
      d++;
    }
    return d;
  }

  // ---------- действия игрока ----------

  bool get _active => status == GameStatus.playing && current != null;

  void moveLeft() {
    if (_active) _tryMove(0, -1);
  }

  void moveRight() {
    if (_active) _tryMove(0, 1);
  }

  void rotate() {
    if (!_active) return;
    final rotated = current!.rotated();
    // простые "wall kicks": пробуем сдвиг в стороны
    for (final kick in const [0, -1, 1, -2, 2]) {
      final candidate = rotated.moved(0, kick);
      if (!_collides(candidate)) {
        current = candidate;
        return;
      }
    }
  }

  void softDrop() {
    if (!_active) return;
    if (_tryMove(1, 0)) {
      score += 1;
    } else {
      _lock();
    }
  }

  void hardDrop() {
    if (!_active) return;
    while (_tryMove(1, 0)) {
      score += 2;
    }
    _lock();
  }

  /// Автоматическое падение по таймеру.
  void tick() {
    if (!_active) return;
    if (!_tryMove(1, 0)) _lock();
  }

  void pause() {
    if (status == GameStatus.playing) status = GameStatus.paused;
  }

  void togglePause() {
    if (status == GameStatus.playing) {
      status = GameStatus.paused;
    } else if (status == GameStatus.paused) {
      status = GameStatus.playing;
    }
  }

  // ---------- фиксация фигуры и очистка линий ----------

  void _lock() {
    final p = current;
    if (p == null) return;
    for (final cell in p.cells) {
      if (cell.r >= 0 && cell.r < rows) board[cell.r][cell.c] = p.type;
    }
    final cleared = _clearLines();
    if (cleared > 0) {
      levelLines += cleared;
      totalLines += cleared;
      score += _lineScores[cleared] * (levelIndex + 1);
      if (levelLines >= config.goalLines) {
        status = levelIndex == kLevels.length - 1
            ? GameStatus.victory
            : GameStatus.levelComplete;
        return;
      }
    }
    _spawn();
  }

  int _clearLines() {
    var cleared = 0;
    for (var r = rows - 1; r >= 0; r--) {
      if (board[r].every((v) => v != 0)) {
        board.removeAt(r);
        board.insert(0, List.filled(cols, 0));
        cleared++;
        r++; // перепроверить ту же позицию после сдвига
      }
    }
    return cleared;
  }
}
