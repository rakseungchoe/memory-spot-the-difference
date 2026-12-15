import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: GameScreen(),
    );
  }
}

// 정답 하나의 위치 (그림 전체 크기에 대한 비율, 0.0 ~ 1.0)
class Answer {
  final double x; // 가로 위치
  final double y; // 세로 위치
  final double radius; // 반지름 (그림 가로 길이에 대한 비율)
  const Answer(this.x, this.y, this.radius);
}

class Level {
  final String originalImage;
  final String changedImage;
  final double aspectRatio; // 가로 / 세로
  final List<Answer> answers;
  const Level({
    required this.originalImage,
    required this.changedImage,
    required this.aspectRatio,
    required this.answers,
  });
}

// 스테이지 목록. 새 스테이지는 여기에 추가하면 돼요.
const List<Level> levels = [
  Level(
    originalImage: 'assets/images/level01_a.png',
    changedImage: 'assets/images/level01_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.577, 0.731, 0.05), // 오리
      Answer(0.260, 0.399, 0.05), // 창가의 새
      Answer(0.178, 0.535, 0.05), // 연필꽂이
      Answer(0.775, 0.295, 0.05), // 지구본 (사라진 자리)
      Answer(0.514, 0.110, 0.05), // 깃발
    ],
  ),
];

const int memorizeSeconds = 30;
const bool showDebug = false; // 정답 위치를 맞출 때만 true, 나중에 false로 바꿔요

enum Phase { memorize, find }

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  int _levelIndex = 0;
  Phase _phase = Phase.memorize;
  int _secondsLeft = memorizeSeconds;
  Timer? _timer;
  Timer? _wrongTimer;
  final Set<int> _found = {};
  int _mistakes = 0;
  Offset? _wrongTap;
  Offset? _lastTap;

  Level get _level => levels[_levelIndex];
  bool get _cleared => _found.length == _level.answers.length;

  @override
  void initState() {
    super.initState();
    _resetStage();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _wrongTimer?.cancel();
    super.dispose();
  }

  void _resetStage() {
    _phase = Phase.memorize;
    _secondsLeft = memorizeSeconds;
    _found.clear();
    _mistakes = 0;
    _wrongTap = null;
    _lastTap = null;
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft <= 1) {
        _startFind();
      } else {
        setState(() {
          _secondsLeft--;
        });
      }
    });
  }

  void _startFind() {
    _timer?.cancel();
    setState(() {
      _phase = Phase.find;
    });
  }

  void _restartStage() {
    setState(_resetStage);
    _startTimer();
  }

  void _nextLevel() {
    setState(() {
      _levelIndex++;
      _resetStage();
    });
    _startTimer();
  }

  void _restartAll() {
    setState(() {
      _levelIndex = 0;
      _resetStage();
    });
    _startTimer();
  }

  void _onTap(Offset local, Size size) {
    if (_phase != Phase.find || _cleared) return;

    setState(() {
      _lastTap = Offset(local.dx / size.width, local.dy / size.height);
    });

    for (int i = 0; i < _level.answers.length; i++) {
      if (_found.contains(i)) continue;
      final a = _level.answers[i];
      final dx = local.dx - a.x * size.width;
      final dy = local.dy - a.y * size.height;
      final r = a.radius * size.width;
      if (dx * dx + dy * dy <= r * r) {
        setState(() {
          _found.add(i);
        });
        return;
      }
    }

    // 오답
    _wrongTimer?.cancel();
    setState(() {
      _mistakes++;
      _wrongTap = Offset(local.dx / size.width, local.dy / size.height);
    });
    _wrongTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) {
        setState(() {
          _wrongTap = null;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isMemorize = _phase == Phase.memorize;
    final level = _level;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Row(
          children: [
            SizedBox(width: 120, child: _buildLeftPanel(isMemorize)),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: level.aspectRatio,
                  child: isMemorize
                      ? Image.asset(level.originalImage, fit: BoxFit.fill)
                      : _buildFindImage(level),
                ),
              ),
            ),
            SizedBox(width: 120, child: _buildRightPanel(isMemorize)),
          ],
        ),
      ),
    );
  }

  Widget _buildLeftPanel(bool isMemorize) {
    final hasNext = _levelIndex < levels.length - 1;
    String message;
    if (isMemorize) {
      message = '그림을\n기억하세요!';
    } else if (_cleared) {
      message = hasNext ? '클리어!' : '모든 스테이지\n클리어!';
    } else {
      message = '바뀐 곳을\n찾아보세요!';
    }
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'STAGE ${_levelIndex + 1}',
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 16),
          ),
          if (isMemorize) ...[
            const SizedBox(height: 12),
            Text(
              '$_secondsLeft',
              style: const TextStyle(
                color: Colors.amber,
                fontSize: 36,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRightPanel(bool isMemorize) {
    final total = _level.answers.length;
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: isMemorize
                  ? const SizedBox.shrink()
                  : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    '찾은 곳',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  Text(
                    '${_found.length} / $total',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    '틀린 횟수',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  Text(
                    '$_mistakes',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                    ),
                  ),
                  if (showDebug && _lastTap != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      'x ${_lastTap!.dx.toStringAsFixed(2)}\n'
                          'y ${_lastTap!.dy.toStringAsFixed(2)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.amber,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          _buildActionButton(isMemorize),
        ],
      ),
    );
  }

  Widget _buildActionButton(bool isMemorize) {
    final hasNext = _levelIndex < levels.length - 1;
    if (isMemorize) {
      return _actionButton(_startFind, 'SKIP');
    } else if (_cleared) {
      return hasNext
          ? _actionButton(_nextLevel, '다음 스테이지')
          : _actionButton(_restartAll, '처음부터 다시');
    } else {
      return _actionButton(_restartStage, '다시 도전');
    }
  }

  Widget _actionButton(VoidCallback onPressed, String label) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 4),
        ),
        child: FittedBox(child: Text(label)),
      ),
    );
  }

  Widget _buildFindImage(Level level) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) => _onTap(details.localPosition, size),
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(level.changedImage, fit: BoxFit.fill),
              ),
              for (final i in _found) _buildCircle(level.answers[i], size),
              if (_wrongTap != null)
                Positioned(
                  left: _wrongTap!.dx * size.width - 20,
                  top: _wrongTap!.dy * size.height - 20,
                  child: const Icon(Icons.close, color: Colors.red, size: 40),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCircle(Answer a, Size size) {
    final r = a.radius * size.width;
    return Positioned(
      left: a.x * size.width - r,
      top: a.y * size.height - r,
      width: r * 2,
      height: r * 2,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.red, width: 4),
        ),
      ),
    );
  }
}