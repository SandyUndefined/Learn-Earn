import 'dart:math';

import 'package:app_core/app_core.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

typedef GameComplete = void Function(int score, int durationSeconds);

abstract class LearnEarnMiniGame extends FlameGame with TapCallbacks {
  LearnEarnMiniGame({
    required this.gameType,
    required this.onComplete,
    this.roundSeconds = 30,
  });

  final MiniGameType gameType;
  final GameComplete onComplete;
  final int roundSeconds;
  final _rng = Random();
  final _titlePaint = TextPaint(
    style: const TextStyle(
      color: Colors.white,
      fontSize: 22,
      fontWeight: FontWeight.w800,
    ),
  );
  final _bodyPaint = TextPaint(
    style: const TextStyle(
      color: Colors.white70,
      fontSize: 14,
      fontWeight: FontWeight.w600,
    ),
  );
  final _darkPaint = TextPaint(
    style: const TextStyle(
      color: Color(0xFF172033),
      fontSize: 14,
      fontWeight: FontWeight.w800,
    ),
  );
  var elapsed = 0.0;
  var score = 0;
  var isComplete = false;

  int get remainingSeconds => max(0, roundSeconds - elapsed.floor());

  @override
  Color backgroundColor() => const Color(0xFF172033);

  @override
  void update(double dt) {
    super.update(dt);
    if (isComplete) {
      return;
    }

    elapsed += dt;
    if (elapsed >= roundSeconds) {
      complete();
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final bg = Paint()..color = const Color(0xFF172033);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), bg);
    _titlePaint.render(canvas, title, Vector2(18, 16));
    _bodyPaint.render(
      canvas,
      'Score $score   Time ${remainingSeconds}s',
      Vector2(18, 48),
    );
  }

  String get title;

  void complete() {
    if (isComplete) {
      return;
    }
    isComplete = true;
    SystemSound.play(SystemSoundType.alert);
    onComplete(score, elapsed.round().clamp(1, roundSeconds));
  }

  Rect buttonRect(double x, double y, double width, double height) {
    return Rect.fromLTWH(x, y, width, height);
  }

  void drawButton(
    Canvas canvas,
    Rect rect,
    String label, {
    Color color = const Color(0xFFFACC15),
  }) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(8)),
      Paint()..color = color,
    );
    _darkPaint.render(canvas, label, Vector2(rect.left + 12, rect.top + 12));
  }

  bool hit(Rect rect, Vector2 position) {
    return rect.contains(Offset(position.x, position.y));
  }

  double randomX(double padding) {
    return padding + _rng.nextDouble() * max(0, size.x - padding * 2);
  }
}

class SavingChallengeGame extends LearnEarnMiniGame {
  SavingChallengeGame({required super.onComplete})
    : super(gameType: MiniGameType.savingChallenge, roundSeconds: 25);

  final _items = <_FallingItem>[];
  var _spawnTimer = 0.0;

  @override
  String get title => 'Saving Challenge';

  @override
  void update(double dt) {
    super.update(dt);
    if (isComplete) {
      return;
    }

    _spawnTimer -= dt;
    if (_spawnTimer <= 0) {
      _spawnTimer = 0.55;
      _items.add(
        _FallingItem(
          position: Vector2(randomX(28), 82),
          velocity: 70 + _rng.nextDouble() * 90,
          isCoin: _rng.nextDouble() > 0.28,
        ),
      );
    }

    for (final item in _items) {
      item.position.y += item.velocity * dt;
    }
    _items.removeWhere((item) => item.position.y > size.y + 40);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    _bodyPaint.render(
      canvas,
      'Tap coins. Avoid impulse buys.',
      Vector2(18, 70),
    );

    for (final item in _items) {
      final paint = Paint()
        ..color = item.isCoin
            ? const Color(0xFFFACC15)
            : const Color(0xFFFF6B6B);
      canvas.drawCircle(Offset(item.position.x, item.position.y), 18, paint);
      _darkPaint.render(
        canvas,
        item.isCoin ? r'$' : '!',
        Vector2(item.position.x - 5, item.position.y - 10),
      );
    }
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (isComplete) {
      return;
    }

    final tapped = _items.where((item) {
      return item.position.distanceTo(event.canvasPosition) <= 24;
    }).toList();
    if (tapped.isEmpty) {
      return;
    }

    final item = tapped.first;
    _items.remove(item);
    score = max(0, score + (item.isCoin ? 20 : -15));
    SystemSound.play(SystemSoundType.click);
  }
}

class BudgetSimulatorGame extends LearnEarnMiniGame {
  BudgetSimulatorGame({required super.onComplete})
    : super(gameType: MiniGameType.budgetSimulator, roundSeconds: 40);

  final _items = <_BudgetItem>[
    _BudgetItem('Lunch', 120, true),
    _BudgetItem('Notebook', 90, true),
    _BudgetItem('Bus pass', 80, true),
    _BudgetItem('Sticker pack', 70, false),
    _BudgetItem('Game skin', 150, false),
    _BudgetItem('Headphones', 220, false),
  ];
  var budget = 500;
  var savings = 0;

  @override
  String get title => 'Budget Simulator';

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    _bodyPaint.render(
      canvas,
      'Buy needs first. Keep savings above Rs. 100.',
      Vector2(18, 70),
    );
    _bodyPaint.render(
      canvas,
      'Budget Rs. $budget   Savings Rs. $savings',
      Vector2(18, 92),
    );

    for (var index = 0; index < _items.length; index += 1) {
      final item = _items[index];
      final rect = _itemRect(index);
      drawButton(
        canvas,
        rect,
        '${item.name} Rs.${item.cost}',
        color: item.bought
            ? const Color(0xFF10B981)
            : item.isNeed
            ? const Color(0xFF38BDF8)
            : const Color(0xFFFACC15),
      );
    }

    drawButton(
      canvas,
      _finishRect,
      'Finish budget',
      color: const Color(0xFF8B5CF6),
    );
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (isComplete) {
      return;
    }

    if (hit(_finishRect, event.canvasPosition)) {
      final needsBought = _items
          .where((item) => item.isNeed && item.bought)
          .length;
      savings = budget;
      score = needsBought * 70 + max(0, savings - 100);
      complete();
      return;
    }

    for (var index = 0; index < _items.length; index += 1) {
      final item = _items[index];
      if (!item.bought && hit(_itemRect(index), event.canvasPosition)) {
        if (budget >= item.cost) {
          item.bought = true;
          budget -= item.cost;
          score += item.isNeed ? 45 : 12;
          SystemSound.play(SystemSoundType.click);
        }
      }
    }
  }

  Rect _itemRect(int index) {
    final column = index % 2;
    final row = index ~/ 2;
    final width = (size.x - 48) / 2;
    return Rect.fromLTWH(16 + column * (width + 16), 130 + row * 66, width, 50);
  }

  Rect get _finishRect => Rect.fromLTWH(16, size.y - 74, size.x - 32, 52);
}

class InvestmentSimulatorGame extends LearnEarnMiniGame {
  InvestmentSimulatorGame({required super.onComplete})
    : super(gameType: MiniGameType.investmentSimulator, roundSeconds: 35);

  final _assets = <_InvestmentAsset>[
    _InvestmentAsset('Savings', 1.02, const Color(0xFF38BDF8)),
    _InvestmentAsset('Stocks', 1.14, const Color(0xFFFACC15)),
    _InvestmentAsset('Gold', 1.08, const Color(0xFF10B981)),
  ];
  var cash = 10;
  var portfolio = 100;
  var round = 1;
  var _roundTimer = 0.0;

  @override
  String get title => 'Investment Simulator';

  @override
  void update(double dt) {
    super.update(dt);
    if (isComplete) {
      return;
    }

    _roundTimer += dt;
    if (_roundTimer >= 6) {
      _advanceRound();
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    _bodyPaint.render(
      canvas,
      'Tap an asset to invest tokens. Diversify risk.',
      Vector2(18, 70),
    );
    _bodyPaint.render(
      canvas,
      'Portfolio $portfolio   Tokens $cash   Round $round/5',
      Vector2(18, 92),
    );

    for (var index = 0; index < _assets.length; index += 1) {
      final asset = _assets[index];
      final rect = _assetRect(index);
      drawButton(canvas, rect, asset.name, color: asset.color);
      final barHeight = min(90.0, asset.units * 10.0);
      canvas.drawRect(
        Rect.fromLTWH(
          rect.center.dx - 14,
          rect.top - barHeight - 12,
          28,
          barHeight,
        ),
        Paint()..color = asset.color.withValues(alpha: 0.75),
      );
    }

    drawButton(
      canvas,
      Rect.fromLTWH(16, size.y - 74, size.x - 32, 52),
      'Next market day',
      color: const Color(0xFF8B5CF6),
    );
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (isComplete) {
      return;
    }

    final nextRect = Rect.fromLTWH(16, size.y - 74, size.x - 32, 52);
    if (hit(nextRect, event.canvasPosition)) {
      _advanceRound();
      return;
    }

    for (var index = 0; index < _assets.length; index += 1) {
      final asset = _assets[index];
      if (cash > 0 && hit(_assetRect(index), event.canvasPosition)) {
        asset.units += 1;
        cash -= 1;
        SystemSound.play(SystemSoundType.click);
      }
    }
  }

  void _advanceRound() {
    _roundTimer = 0;
    var value = 100.0;
    for (final asset in _assets) {
      final volatility = asset.name == 'Stocks' ? 0.28 : 0.12;
      final market = asset.baseReturn + (_rng.nextDouble() - 0.42) * volatility;
      value += asset.units * 12 * market;
    }
    portfolio = value.round();
    score = max(
      score,
      portfolio + _assets.where((asset) => asset.units > 0).length * 30,
    );
    cash = 10;
    round += 1;
    SystemSound.play(SystemSoundType.click);
    if (round > 5) {
      complete();
    }
  }

  Rect _assetRect(int index) {
    final width = (size.x - 64) / 3;
    return Rect.fromLTWH(16 + index * (width + 16), size.y * 0.55, width, 58);
  }
}

class _FallingItem {
  _FallingItem({
    required this.position,
    required this.velocity,
    required this.isCoin,
  });

  final Vector2 position;
  final double velocity;
  final bool isCoin;
}

class _BudgetItem {
  _BudgetItem(this.name, this.cost, this.isNeed);

  final String name;
  final int cost;
  final bool isNeed;
  var bought = false;
}

class _InvestmentAsset {
  _InvestmentAsset(this.name, this.baseReturn, this.color);

  final String name;
  final double baseReturn;
  final Color color;
  var units = 0;
}
