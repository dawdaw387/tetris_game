import 'dart:async';

import 'package:flutter/material.dart';

import '../game/game_logic.dart';
import '../storage.dart';
import '../widgets/board_painter.dart';
import '../widgets/repeat_button.dart';

class GameScreen extends StatefulWidget {
  final int startLevel;
  const GameScreen({super.key, required this.startLevel});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late TetrisGame game;
  Timer? _timer;
  bool _dialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    game = TetrisGame(levelIndex: widget.startLevel);
    _startTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // авто-пауза при сворачивании приложения
    if (state != AppLifecycleState.resumed &&
        game.status == GameStatus.playing) {
      setState(game.pause);
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(
      Duration(milliseconds: game.config.tickMs),
      (_) => _act(game.tick),
    );
  }

  void _act(VoidCallback action) {
    if (!mounted) return;
    setState(action);
    _checkEnd();
  }

  void _checkEnd() {
    if (_dialogOpen) return;
    final s = game.status;
    if (s == GameStatus.levelComplete ||
        s == GameStatus.victory ||
        s == GameStatus.gameOver) {
      _dialogOpen = true;
      _timer?.cancel();
      _saveProgress();
      WidgetsBinding.instance.addPostFrameCallback((_) => _showEndDialog());
    }
  }

  Future<void> _saveProgress() async {
    if (game.status == GameStatus.levelComplete) {
      await Storage.unlock(game.levelIndex + 2);
    }
    await Storage.saveBest(game.score);
  }

  void _showEndDialog() {
    if (!mounted) return;
    final s = game.status;
    void toMenu(BuildContext ctx) {
      Navigator.of(ctx).pop();
      Navigator.of(context).pop();
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final String title;
        final String text;
        final actions = <Widget>[];
        if (s == GameStatus.levelComplete) {
          title = 'Уровень пройден!';
          text = 'Счёт: ${game.score}\nСледующий уровень открыт.';
          actions.addAll([
            TextButton(onPressed: () => toMenu(ctx), child: const Text('В меню')),
            FilledButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                setState(game.nextLevel);
                _dialogOpen = false;
                _startTimer();
              },
              child: const Text('Дальше'),
            ),
          ]);
        } else if (s == GameStatus.victory) {
          title = 'Победа!';
          text = 'Вы прошли все три уровня.\nИтоговый счёт: ${game.score}';
          actions.add(FilledButton(
            onPressed: () => toMenu(ctx),
            child: const Text('В меню'),
          ));
        } else {
          title = 'Игра окончена';
          text = 'Поле заполнено.\nСчёт: ${game.score}';
          actions.addAll([
            TextButton(onPressed: () => toMenu(ctx), child: const Text('В меню')),
            FilledButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                setState(() => game = TetrisGame(levelIndex: game.levelIndex));
                _dialogOpen = false;
                _startTimer();
              },
              child: const Text('Заново'),
            ),
          ]);
        }
        return AlertDialog(title: Text(title), content: Text(text), actions: actions);
      },
    );
  }

  Widget _stat(String label, String value) {
    return Column(
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        Text(value, style: Theme.of(context).textTheme.titleLarge),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final paused = game.status == GameStatus.paused;
    return Scaffold(
      appBar: AppBar(
        title: Text('Уровень ${game.config.number}: ${game.config.name}'),
        actions: [
          IconButton(
            tooltip: paused ? 'Продолжить' : 'Пауза',
            icon: Icon(paused ? Icons.play_arrow : Icons.pause),
            onPressed: () => _act(game.togglePause),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _stat('Счёт', '${game.score}'),
                  _stat('Линии', '${game.levelLines}/${game.config.goalLines}'),
                  Column(
                    children: [
                      Text('Далее', style: Theme.of(context).textTheme.labelMedium),
                      SizedBox(
                        width: 48,
                        height: 48,
                        child: CustomPaint(painter: NextPiecePainter(game.nextType)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: TetrisGame.cols / TetrisGame.rows,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(painter: BoardPainter(game)),
                      if (paused)
                        Container(
                          color: Colors.black54,
                          alignment: Alignment.center,
                          child: Text('Пауза',
                              style: Theme.of(context).textTheme.headlineMedium),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  RepeatButton(
                    icon: Icons.arrow_back,
                    label: 'Влево',
                    repeat: true,
                    onPressed: () => _act(game.moveLeft),
                  ),
                  RepeatButton(
                    icon: Icons.arrow_downward,
                    label: 'Вниз',
                    repeat: true,
                    onPressed: () => _act(game.softDrop),
                  ),
                  RepeatButton(
                    icon: Icons.rotate_right,
                    label: 'Повернуть',
                    onPressed: () => _act(game.rotate),
                  ),
                  RepeatButton(
                    icon: Icons.arrow_forward,
                    label: 'Вправо',
                    repeat: true,
                    onPressed: () => _act(game.moveRight),
                  ),
                  RepeatButton(
                    icon: Icons.vertical_align_bottom,
                    label: 'Сбросить',
                    onPressed: () => _act(game.hardDrop),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
