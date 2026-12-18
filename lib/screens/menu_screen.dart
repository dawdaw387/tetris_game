import 'package:flutter/material.dart';

import '../game/game_logic.dart';
import '../storage.dart';
import 'game_screen.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  int _unlocked = 1;
  int _best = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final u = await Storage.unlockedLevels();
    final b = await Storage.bestScore();
    if (!mounted) return;
    setState(() {
      _unlocked = u;
      _best = b;
    });
  }

  Future<void> _play(int level) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => GameScreen(startLevel: level)),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 16),
              Text(
                'ТЕТРИС',
                style: Theme.of(context).textTheme.displayMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 6,
                      color: scheme.primary,
                    ),
              ),
              const SizedBox(height: 8),
              Text('Рекорд: $_best', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 24),
              Expanded(
                child: ListView.separated(
                  itemCount: kLevels.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final level = kLevels[i];
                    final locked = i >= _unlocked;
                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        leading: CircleAvatar(
                          child: locked
                              ? const Icon(Icons.lock)
                              : Text('${level.number}'),
                        ),
                        title: Text('Уровень ${level.number}: ${level.name}'),
                        subtitle: Text(level.description),
                        trailing: locked ? null : const Icon(Icons.play_arrow),
                        enabled: !locked,
                        onTap: locked ? null : () => _play(i),
                      ),
                    );
                  },
                ),
              ),
              const Text(
                'Пройдите уровень, чтобы открыть следующий',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
