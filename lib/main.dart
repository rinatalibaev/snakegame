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

class _SnakeGamePageState extends State<SnakeGamePage> {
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

  bool _gameOver = false;
  int _growthPending = 0;

  @override
  void initState() {
    super.initState();
    _startGame();
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    _foodSpawnTimer?.cancel();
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
      setState(() {
        _gameOver = true;
      });
      _gameTimer?.cancel();
      _foodSpawnTimer?.cancel();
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
                    child: Container(
                      color: Colors.black,
                      child: CustomPaint(
                        painter: _SnakePainter(
                          snake: _snake,
                          foodTopLeft: _foodTopLeft,
                          foodSize: foodSize,
                          boardWidth: boardWidth,
                          boardHeight: boardHeight,
                        ),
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
    final foodPaint = Paint()..color = Colors.orangeAccent;

    for (final segment in snake) {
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
