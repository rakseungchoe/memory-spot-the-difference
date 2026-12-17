import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  await Progress.load();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: TitleScreen(),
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

// 스테이지 목록. 위에서부터 STAGE 1, 2, 3 순서예요.
const List<Level> levels = [
  // 공원
  Level(
    originalImage: 'assets/images/park_a.png',
    changedImage: 'assets/images/park_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.155, 0.650, 0.10), // 벤치 (사라진 자리)
      Answer(0.427, 0.536, 0.045), // 오른쪽 오리 (사라진 자리)
      Answer(0.777, 0.123, 0.09), // 오른쪽 위 구름 (사라진 자리)
      Answer(0.877, 0.515, 0.09), // 미끄럼틀 (사라진 자리)
      Answer(0.629, 0.741, 0.07), // 세발자전거
    ],
  ),
  // 바닷가
  Level(
    originalImage: 'assets/images/beach_a.png',
    changedImage: 'assets/images/beach_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.193, 0.300, 0.12), // 파라솔
      Answer(0.573, 0.475, 0.08), // 서핑보드 (사라진 자리)
      Answer(0.903, 0.451, 0.06), // 바다 위 튜브 (사라진 자리)
      Answer(0.502, 0.877, 0.06), // 비치볼 (사라진 자리)
      Answer(0.293, 0.866, 0.05), // 양동이
    ],
  ),
  // 부엌
  Level(
    originalImage: 'assets/images/kitchen_a.png',
    changedImage: 'assets/images/kitchen_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.260, 0.799, 0.07), // 고양이 (사라진 자리)
      Answer(0.890, 0.197, 0.05), // 시계 (사라진 자리)
      Answer(0.777, 0.237, 0.05), // 창틀 위쪽 새
      Answer(0.437, 0.150, 0.05), // 선반 위 주전자
      Answer(0.326, 0.926, 0.05), // 강아지 밥그릇 (사라진 자리)
    ],
  ),
  // 아이 방
  Level(
    originalImage: 'assets/images/kidsroom_a.png',
    changedImage: 'assets/images/kidsroom_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.577, 0.731, 0.05), // 오리
      Answer(0.260, 0.399, 0.05), // 창가의 새
      Answer(0.178, 0.535, 0.05), // 연필꽂이
      Answer(0.775, 0.295, 0.05), // 지구본 (사라진 자리)
      Answer(0.514, 0.110, 0.05), // 깃발
    ],
  ),
  // 농장
  Level(
    originalImage: 'assets/images/farm_a.png',
    changedImage: 'assets/images/farm_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.835, 0.634, 0.09), // 손수레의 넘치는 짚
      Answer(0.428, 0.922, 0.04), // 닭 아래 달걀
      Answer(0.143, 0.446, 0.05), // 트랙터 운전석의 사람
      Answer(0.159, 0.076, 0.055), // 왼쪽 위 작은 구름
      Answer(0.965, 0.536, 0.04), // 세 번째 흰 꽃
    ],
  ),
];

// 스테이지 선택 화면의 구간 제목
class Section {
  final String title;
  final int start; // 시작 스테이지 (0부터 센 번호)
  final int end; // 끝 스테이지 (이 번호는 포함하지 않아요)
  const Section(this.title, this.start, this.end);
}

const List<Section> sections = [
  Section('쉬움', 0, 10), // STAGE 1 ~ 10
  Section('보통', 10, 20), // STAGE 11 ~ 20
  Section('어려움', 20, 30), // STAGE 21 ~ 30
];

const int memorizeSeconds = 30; // 원본을 보여주는 시간
const int maxMistakes = 5; // 틀릴 수 있는 횟수
const bool debugTools = true; // 개발용 버튼 (출시 전에는 false로 바꿔요)

// 틀린 횟수에 따른 별 개수
int starsForMistakes(int mistakes) {
  if (mistakes <= 1) return 3;
  if (mistakes <= 3) return 2;
  return 1;
}

// 별 3칸을 그려요 (채워진 별 개수만큼 노란색)
Widget buildStars(int count, double size) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: List.generate(
      3,
          (i) => Icon(
        i < count ? Icons.star : Icons.star_border,
        size: size,
        color: i < count ? Colors.amber.shade700 : Colors.black26,
      ),
    ),
  );
}

// 클리어 기록 (폰에 저장돼서 앱을 껐다 켜도 남아요)
class Progress {
  static const String _key = 'stage_stars';
  static final Map<int, int> stars = {}; // 스테이지 번호 -> 최고 별 개수

  static bool isCleared(int index) => stars.containsKey(index);

  // 저장된 기록 불러오기
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_key) ?? [];
    stars.clear();
    for (final item in saved) {
      final parts = item.split(':');
      if (parts.length == 2) {
        final index = int.tryParse(parts[0]);
        final count = int.tryParse(parts[1]);
        if (index != null && count != null) {
          stars[index] = count;
        }
      }
    }
  }

  // 클리어 기록 저장하기 (더 좋은 기록일 때만 바꿔요)
  static Future<void> saveStars(int index, int count) async {
    if (count > (stars[index] ?? 0)) {
      stars[index] = count;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _key,
      stars.entries.map((e) => '${e.key}:${e.value}').toList(),
    );
  }

  // 기록 전체 지우기 (개발용)
  static Future<void> reset() async {
    stars.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  // 첫 스테이지이거나, 바로 앞 스테이지를 클리어했으면 열려 있어요
  static bool isUnlocked(int index) {
    return index == 0 || isCleared(index - 1);
  }
}

// ───────────── 무궁화 그리기 ─────────────

class FlowerPainter extends CustomPainter {
  final Color petalColor;
  final Color centerColor;
  const FlowerPainter({required this.petalColor, required this.centerColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2;
    final petalRadius = radius * 0.42;
    final distance = radius * 0.55;

    final petalPaint = Paint()..color = petalColor;
    final edgePaint = Paint()
      ..color = Color.lerp(petalColor, Colors.black, 0.15)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // 꽃잎 5장
    for (int i = 0; i < 5; i++) {
      final angle = -math.pi / 2 + i * 2 * math.pi / 5;
      final petalCenter = Offset(
        center.dx + math.cos(angle) * distance,
        center.dy + math.sin(angle) * distance,
      );
      canvas.drawCircle(petalCenter, petalRadius, petalPaint);
      canvas.drawCircle(petalCenter, petalRadius, edgePaint);
    }

    // 꽃심
    canvas.drawCircle(center, radius * 0.34, Paint()..color = centerColor);
  }

  @override
  bool shouldRepaint(covariant FlowerPainter oldDelegate) {
    return oldDelegate.petalColor != petalColor ||
        oldDelegate.centerColor != centerColor;
  }
}

// ───────────── 메인 화면 ─────────────

class TitleScreen extends StatelessWidget {
  const TitleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 70,
                height: 70,
                child: CustomPaint(
                  painter: FlowerPainter(
                    petalColor: const Color(0xFFF48FB1),
                    centerColor: const Color(0xFF8E1B4B),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                '달라진 그림 찾기',
                style: TextStyle(
                  color: Colors.black87,
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                '그림을 기억하고, 바뀐 곳을 찾아보세요',
                style: TextStyle(color: Colors.black54, fontSize: 16),
              ),
              const SizedBox(height: 28),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const StageSelectScreen(),
                    ),
                  );
                },
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32, vertical: 8),
                  child: Text('START', style: TextStyle(fontSize: 20)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ───────────── 스테이지 선택 화면 ─────────────

class StageSelectScreen extends StatefulWidget {
  const StageSelectScreen({super.key});

  @override
  State<StageSelectScreen> createState() => _StageSelectScreenState();
}

class _StageSelectScreenState extends State<StageSelectScreen> {
  Future<void> _openStage(int index) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => GameScreen(levelIndex: index)),
    );
    // 게임에서 돌아오면 클리어 표시를 새로 그려요
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _resetProgress() async {
    await Progress.reset();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('스테이지 선택'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        surfaceTintColor: Colors.transparent,
        actions: [
          if (debugTools)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: '기록 초기화 (개발용)',
              onPressed: _resetProgress,
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: CustomScrollView(slivers: _buildSlivers()),
      ),
    );
  }

  // 구간 제목 + 스테이지 칸을 구간마다 이어 붙여요
  List<Widget> _buildSlivers() {
    final slivers = <Widget>[];
    for (final section in sections) {
      if (section.start >= levels.length) break;
      final end = math.min(section.end, levels.length);

      slivers.add(
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 8),
            child: Text(
              section.title,
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      );
      slivers.add(
        SliverGrid(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 90,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
          ),
          delegate: SliverChildBuilderDelegate(
                (context, i) => _buildTile(section.start + i),
            childCount: end - section.start,
          ),
        ),
      );
    }
    slivers.add(const SliverToBoxAdapter(child: SizedBox(height: 16)));
    return slivers;
  }

  Widget _buildTile(int i) {
    final unlocked = Progress.isUnlocked(i);
    final cleared = Progress.isCleared(i);

    Color petalColor;
    Color centerColor;
    if (!unlocked) {
      petalColor = const Color(0xFFE0E0E0);
      centerColor = const Color(0xFFBDBDBD);
    } else if (cleared) {
      petalColor = const Color(0xFFF06292);
      centerColor = const Color(0xFF8E1B4B);
    } else {
      petalColor = const Color(0xFFF8BBD0);
      centerColor = const Color(0xFF8E1B4B);
    }

    return GestureDetector(
      onTap: unlocked ? () => _openStage(i) : null,
      child: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: FlowerPainter(
                      petalColor: petalColor,
                      centerColor: centerColor,
                    ),
                  ),
                ),
                Center(
                  child: unlocked
                      ? Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                      : const Icon(Icons.lock, color: Colors.white, size: 16),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 18,
            child: cleared ? buildStars(Progress.stars[i] ?? 0, 14) : null,
          ),
        ],
      ),
    );
  }
}

// ───────────── 게임 화면 ─────────────

enum Phase { memorize, find }

class GameScreen extends StatefulWidget {
  final int levelIndex;
  const GameScreen({super.key, this.levelIndex = 0});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late int _levelIndex;
  Phase _phase = Phase.memorize;
  int _secondsLeft = memorizeSeconds;
  Timer? _timer;
  Timer? _wrongTimer;
  final Set<int> _found = {};
  int _mistakes = 0;
  Offset? _wrongTap;

  Level get _level => levels[_levelIndex];
  bool get _cleared => _found.length == _level.answers.length;
  bool get _failed => _mistakes >= maxMistakes && !_cleared;

  @override
  void initState() {
    super.initState();
    _levelIndex = widget.levelIndex;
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

  void _goToMenu() {
    Navigator.of(context).pop();
  }

  void _onTap(Offset local, Size size) {
    if (_phase != Phase.find || _cleared || _failed) return;

    for (int i = 0; i < _level.answers.length; i++) {
      if (_found.contains(i)) continue;
      final a = _level.answers[i];
      final dx = local.dx - a.x * size.width;
      final dy = local.dy - a.y * size.height;
      final r = a.radius * size.width;
      if (dx * dx + dy * dy <= r * r) {
        setState(() {
          _found.add(i);
          if (_cleared) {
            Progress.saveStars(_levelIndex, starsForMistakes(_mistakes));
          }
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
      backgroundColor: Colors.white,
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
    } else if (_failed) {
      message = '실패!\n다시 도전해\n보세요';
    } else {
      message = '바뀐 곳을\n찾아보세요!';
    }
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'STAGE ${_levelIndex + 1}',
                    style: const TextStyle(color: Colors.black54, fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.black87, fontSize: 16),
                  ),
                  if (_cleared) ...[
                    const SizedBox(height: 12),
                    buildStars(starsForMistakes(_mistakes), 22),
                  ],
                  if (isMemorize) ...[
                    const SizedBox(height: 12),
                    Text(
                      '$_secondsLeft',
                      style: const TextStyle(
                        color: Colors.deepOrange,
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          _actionButton(_goToMenu, '메뉴'),
        ],
      ),
    );
  }

  Widget _buildRightPanel(bool isMemorize) {
    final total = _level.answers.length;
    final lives = maxMistakes - _mistakes;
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
                    style: TextStyle(color: Colors.black54, fontSize: 14),
                  ),
                  Text(
                    '${_found.length} / $total',
                    style: const TextStyle(
                      color: Colors.black87,
                      fontSize: 24,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    '남은 기회',
                    style: TextStyle(color: Colors.black54, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(
                      maxMistakes,
                          (i) => Icon(
                        Icons.favorite,
                        size: 16,
                        color: i < lives ? Colors.red : Colors.black12,
                      ),
                    ),
                  ),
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
          : _actionButton(_goToMenu, '스테이지 목록');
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