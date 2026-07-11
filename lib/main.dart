import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

void main() {
  runApp(const SnakeApp());
}

class SnakeApp extends StatelessWidget {
  const SnakeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const SnakeGamePage(),
    );
  }
}

enum Direction { up, down, left, right }

class SnakeGamePage extends StatefulWidget {
  const SnakeGamePage({super.key});

  @override
  State<SnakeGamePage> createState() => _SnakeGamePageState();
}

class _SnakeGamePageState extends State<SnakeGamePage>
    with SingleTickerProviderStateMixin {
  static const int boardWidth = 100;
  static const int boardHeight = 140;
  static const int initialLength = 10;
  static const int foodSize = 3;

  final Random _random = Random();

  late List<Point<int>> _snake;
  late Direction _direction;
  Point<int>? _foodTopLeft;

  Timer? _gameTimer;
  Timer? _foodSpawnTimer;
  late final AnimationController _explosionController;
  Point<double>? _explosionCenter;

  bool _gameOver = false;
  int _growthPending = 0;
  String _gameOverReason = '';

  @override
  void initState() {
    super.initState();
    _explosionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..addListener(() {
        if (mounted) {
          setState(() {});
        }
      });
    _startGame();
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    _foodSpawnTimer?.cancel();
    _explosionController.dispose();
    super.dispose();
  }

  void _startGame() {
    final startX = boardWidth ~/ 2;
    final startY = boardHeight ~/ 2;

    _snake = List.generate(
      initialLength,
      (index) => Point<int>(startX - index, startY),
    );

    _direction = Direction.values[_random.nextInt(Direction.values.length)];
    _foodTopLeft = null;
    _gameOver = false;
    _growthPending = 0;
    _gameOverReason = '';
    _explosionCenter = null;
    _explosionController.stop();
    _explosionController.reset();

    _gameTimer?.cancel();
    _foodSpawnTimer?.cancel();

    _gameTimer = Timer.periodic(const Duration(milliseconds: 80), (_) {
      _tick();
    });

    _foodSpawnTimer = Timer.periodic(const Duration(milliseconds: 1400), (_) {
      if (_foodTopLeft == null && !_gameOver) {
        _spawnFood();
      }
    });

    _spawnFood();
  }

  void _spawnFood() {
    for (int i = 0; i < 250; i++) {
      final x = _random.nextInt(boardWidth - foodSize + 1);
      final y = _random.nextInt(boardHeight - foodSize + 1);
      final topLeft = Point<int>(x, y);

      if (!_isFoodOverSnake(topLeft)) {
        setState(() {
          _foodTopLeft = topLeft;
        });
        return;
      }
    }
  }

  bool _isFoodOverSnake(Point<int> topLeft) {
    for (final segment in _snake) {
      final withinX = segment.x >= topLeft.x && segment.x < topLeft.x + foodSize;
      final withinY = segment.y >= topLeft.y && segment.y < topLeft.y + foodSize;
      if (withinX && withinY) {
        return true;
      }
    }
    return false;
  }

  void _tick() {
    if (_gameOver) {
      return;
    }

    final head = _snake.first;
    final nextHead = switch (_direction) {
      Direction.up => Point<int>(head.x, head.y - 1),
      Direction.down => Point<int>(head.x, head.y + 1),
      Direction.left => Point<int>(head.x - 1, head.y),
      Direction.right => Point<int>(head.x + 1, head.y),
    };

    if (_hitsWall(nextHead)) {
      _triggerWallExplosion(nextHead);
      _stopGame('Столкновение со стеной');
      return;
    }

    if (_hitsSelf(nextHead)) {
      _stopGame('Столкновение с телом змеи');
      return;
    }

    final updatedSnake = <Point<int>>[nextHead, ..._snake];
    if (_growthPending > 0) {
      _growthPending -= 1;
    } else {
      updatedSnake.removeLast();
    }

    final ateFood = _foodContains(nextHead);

    setState(() {
      _snake = updatedSnake;
      if (ateFood) {
        _growthPending += 1;
        _foodTopLeft = null;
      }
    });

    if (ateFood) {
      _spawnFood();
    }
  }

  bool _foodContains(Point<int> p) {
    final food = _foodTopLeft;
    if (food == null) {
      return false;
    }

    final withinX = p.x >= food.x && p.x < food.x + foodSize;
    final withinY = p.y >= food.y && p.y < food.y + foodSize;
    return withinX && withinY;
  }

  bool _hitsWall(Point<int> p) {
    return p.x < 0 || p.y < 0 || p.x >= boardWidth || p.y >= boardHeight;
  }

  bool _hitsSelf(Point<int> nextHead) {
    final body = _growthPending > 0 ? _snake : _snake.take(_snake.length - 1);
    for (final segment in body) {
      if (segment == nextHead) {
        return true;
      }
    }
    return false;
  }

  void _stopGame(String reason) {
    setState(() {
      _gameOver = true;
      _gameOverReason = reason;
    });
    _gameTimer?.cancel();
    _foodSpawnTimer?.cancel();
  }

  void _triggerWallExplosion(Point<int> wallPoint) {
    final clampedX = wallPoint.x.clamp(0, boardWidth - 1).toDouble() + 0.5;
    final clampedY = wallPoint.y.clamp(0, boardHeight - 1).toDouble() + 0.5;
    _explosionCenter = Point<double>(clampedX, clampedY);
    _explosionController
      ..stop()
      ..reset()
      ..forward();
  }

  void _onSwipe(DragUpdateDetails details) {
    final dx = details.delta.dx;
    final dy = details.delta.dy;

    if (dx.abs() > dy.abs()) {
      if (dx > 0) {
        _direction = Direction.right;
      } else if (dx < 0) {
        _direction = Direction.left;
      }
    } else {
      if (dy > 0) {
        _direction = Direction.down;
      } else if (dy < 0) {
        _direction = Direction.up;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Длина змейки: ${_snake.length}'),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 8),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: boardWidth / boardHeight,
                  child: GestureDetector(
                    onPanUpdate: _onSwipe,
                    child: ColoredBox(
                      color: Colors.black,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CustomPaint(
                            painter: _SnakePainter(
                              snake: _snake,
                              foodTopLeft: _foodTopLeft,
                              foodSize: foodSize,
                              boardWidth: boardWidth,
                              boardHeight: boardHeight,
                            ),
                          ),
                          if (_explosionCenter != null &&
                              _explosionController.value < 1)
                            CustomPaint(
                              painter: _ExplosionPainter(
                                center: _explosionCenter!,
                                progress: _explosionController.value,
                                boardWidth: boardWidth,
                                boardHeight: boardHeight,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_gameOver)
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Column(
                  children: [
                    const Text(
                      'Игра окончена',
                      style: TextStyle(fontSize: 20, color: Colors.redAccent),
                    ),
                    if (_gameOverReason.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(_gameOverReason),
                    ],
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () {
                        setState(_startGame);
                      },
                      child: const Text('Начать заново'),
                    ),
                  ],
                ),
              )
            else
              const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _SnakePainter extends CustomPainter {
  _SnakePainter({
    required this.snake,
    required this.foodTopLeft,
    required this.foodSize,
    required this.boardWidth,
    required this.boardHeight,
  });

  final List<Point<int>> snake;
  final Point<int>? foodTopLeft;
  final int foodSize;
  final int boardWidth;
  final int boardHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final pixelWidth = size.width / boardWidth;
    final pixelHeight = size.height / boardHeight;

    final snakePaint = Paint()..color = Colors.greenAccent;
    final snakeHeadPaint = Paint()..color = Colors.yellowAccent;
    final foodPaint = Paint()..color = Colors.orangeAccent;

    for (final segment in snake.skip(1)) {
      canvas.drawRect(
        Rect.fromLTWH(
          segment.x * pixelWidth,
          segment.y * pixelHeight,
          pixelWidth,
          pixelHeight,
        ),
        snakePaint,
      );
    }

    if (snake.isNotEmpty) {
      final head = snake.first;
      canvas.drawRect(
        Rect.fromLTWH(
          (head.x - 1) * pixelWidth,
          (head.y - 1) * pixelHeight,
          pixelWidth * 3,
          pixelHeight * 3,
        ),
        snakeHeadPaint,
      );
    }

    final food = foodTopLeft;
    if (food != null) {
      canvas.drawRect(
        Rect.fromLTWH(
          food.x * pixelWidth,
          food.y * pixelHeight,
          foodSize * pixelWidth,
          foodSize * pixelHeight,
        ),
        foodPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SnakePainter oldDelegate) {
    return oldDelegate.snake != snake || oldDelegate.foodTopLeft != foodTopLeft;
  }
}

class _ExplosionPainter extends CustomPainter {
  _ExplosionPainter({
    required this.center,
    required this.progress,
    required this.boardWidth,
    required this.boardHeight,
  });

  final Point<double> center;
  final double progress;
  final int boardWidth;
  final int boardHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final pixelWidth = size.width / boardWidth;
    final pixelHeight = size.height / boardHeight;
    final centerOffset = Offset(
      center.x * pixelWidth,
      center.y * pixelHeight,
    );

    final mainRadius = (2 + progress * 12) * pixelWidth;
    final alpha = (1 - progress).clamp(0.0, 1.0);
    final corePaint = Paint()
      ..color = Colors.deepOrangeAccent.withValues(alpha: alpha)
      ..style = PaintingStyle.fill;
    final ringPaint = Paint()
      ..color = Colors.amber.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawCircle(centerOffset, mainRadius * 0.7, corePaint);
    canvas.drawCircle(centerOffset, mainRadius, ringPaint);

    final sparkPaint = Paint()..color = Colors.orange.withValues(alpha: alpha);
    const sparks = 10;
    for (int i = 0; i < sparks; i++) {
      final angle = (pi * 2 / sparks) * i;
      final distance = mainRadius + (progress * 5 * pixelWidth);
      final spark = Offset(
        centerOffset.dx + cos(angle) * distance,
        centerOffset.dy + sin(angle) * distance,
      );
      canvas.drawCircle(spark, 1.6 * pixelWidth, sparkPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ExplosionPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.center != center;
  }
}
