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

// 스테이지 목록. 위에서부터 STAGE 1, 2, 3 순서예요. 새 스테이지는 맨 끝에 붙이세요.
const List<Level> levels = [
  // STAGE 1 공원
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
  // STAGE 2 바닷가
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
  // STAGE 3 놀이공원
  Level(
    originalImage: 'assets/images/themepark_a.png',
    changedImage: 'assets/images/themepark_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.258, 0.567, 0.04), // 솜사탕 (추가된 4번째)
      Answer(0.636, 0.090, 0.045), // 회전목마 꼭대기 깃발 (파란색)
      Answer(0.807, 0.564, 0.04), // 보라색 풍선 (추가)
      Answer(0.266, 0.810, 0.04), // 벤치 위 비둘기 (추가)
      Answer(0.760, 0.903, 0.06), // 쓰레기통 (사라진 자리)
    ],
  ),
  // STAGE 4 농장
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
  // STAGE 5 겨울 마을
  Level(
    originalImage: 'assets/images/winter_a.png',
    changedImage: 'assets/images/winter_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.234, 0.362, 0.04), // 현관 리스 (사라진 자리)
      Answer(0.174, 0.069, 0.08), // 굴뚝 연기 (사라진 자리)
      Answer(0.742, 0.553, 0.04), // 새집 위 새 (사라진 자리)
      Answer(0.354, 0.689, 0.045), // 눈사람 목도리 (파란색)
      Answer(0.722, 0.891, 0.04), // 울타리 널빤지 (사라진 자리)
    ],
  ),
  // STAGE 6 캠핑장
  Level(
    originalImage: 'assets/images/camping_a.png',
    changedImage: 'assets/images/camping_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.271, 0.428, 0.05), // 텐트 안 매트 (사라진 자리)
      Answer(0.903, 0.461, 0.05), // 빨랫줄 양말 (세 개로 추가)
      Answer(0.616, 0.608, 0.06), // 도끼 (사라진 자리)
      Answer(0.649, 0.793, 0.05), // 주전자 (파란색)
      Answer(0.230, 0.828, 0.08), // 캠핑 의자 (빨간색)
    ],
  ),
  // STAGE 7 해변 산책로
  Level(
    originalImage: 'assets/images/haeundae_a.png',
    changedImage: 'assets/images/haeundae_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.213, 0.698, 0.055), // 파라솔 밑 줄무늬 수건 (사라진 자리)
      Answer(0.139, 0.461, 0.04), // 매점 판매원 (추가)
      Answer(0.280, 0.098, 0.045), // 등대 옆 갈매기 (사라진 자리)
      Answer(0.430, 0.683, 0.06), // 망원경 (방향 반대)
      Answer(0.846, 0.359, 0.04), // 바다 위 생선 (추가)
    ],
  ),
  // STAGE 8 장난감 가게
  Level(
    originalImage: 'assets/images/toystore_a.png',
    changedImage: 'assets/images/toystore_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.178, 0.755, 0.045), // 목마 위 작은 고양이 (추가)
      Answer(0.892, 0.553, 0.04), // 북 위 태극무늬 (추가)
      Answer(0.165, 0.527, 0.045), // 카운터 앞 포스터 (사라진 자리)
      Answer(0.271, 0.446, 0.06), // 진열장 가운데 서랍 (열림)
      Answer(0.664, 0.909, 0.06), // 팽이 (똑바로 섬)
    ],
  ),
  // STAGE 9 과일 시장
  Level(
    originalImage: 'assets/images/fruitmarket_a.png',
    changedImage: 'assets/images/fruitmarket_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.065, 0.328, 0.04), // 자전거 바구니의 노란 꽃 (추가)
      Answer(0.299, 0.336, 0.065), // 바나나 한 개 (사라짐)
      Answer(0.345, 0.648, 0.075), // 우산 줄무늬 (파란색)
      Answer(0.677, 0.654, 0.045), // 고양이 방울 목걸이 (추가)
      Answer(0.601, 0.818, 0.05), // 가장 오른쪽 수박 (사라진 자리)
    ],
  ),
  // STAGE 10 도서관
  Level(
    originalImage: 'assets/images/library_a.png',
    changedImage: 'assets/images/library_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.627, 0.220, 0.04), // 벽시계 추 (사라진 자리)
      Answer(0.788, 0.463, 0.04), // 촛대 위 초 (사라진 자리)
      Answer(0.974, 0.681, 0.04), // 우산꽂이의 빨간 우산 (추가)
      Answer(0.577, 0.588, 0.045), // 책상 위 안경 (사라진 자리)
      Answer(0.247, 0.830, 0.05), // 책 더미 맨 위 파란 책
    ],
  ),
  // STAGE 11 부엌 (보통)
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
  // STAGE 12 아이 방 (보통)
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
  // STAGE 13 전망 테라스 (보통)
  Level(
    originalImage: 'assets/images/terrace_a.png',
    changedImage: 'assets/images/terrace_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.627, 0.328, 0.035), // 호수 위 세 번째 돛단배 (추가)
      Answer(0.282, 0.575, 0.06), // 벤치 위 밀짚모자 (사라진 자리)
      Answer(0.247, 0.816, 0.07), // 토트백 (등받이에서 아래로)
      Answer(0.039, 0.249, 0.05), // 왼쪽 위 창문 (열림)
      Answer(0.931, 0.691, 0.04), // 자전거 페달 (사라진 자리)
    ],
  ),
  // STAGE 14 겨울 오두막 (보통)
  Level(
    originalImage: 'assets/images/wintercabin_a.png',
    changedImage: 'assets/images/wintercabin_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.569, 0.932, 0.04), // 눈 위 작은 오리 인형 (추가)
      Answer(0.543, 0.793, 0.045), // 강아지 밥그릇 (추가)
      Answer(0.084, 0.382, 0.035), // 트리 리본 (빨강에서 파랑)
      Answer(0.293, 0.729, 0.055), // 벤치 위 비니 (무늬 변경)
      Answer(0.664, 0.885, 0.06), // 바구니 솔방울 (하나 줄어듦)
    ],
  ),
  // STAGE 15 가을 데이트 거리 (보통)
  Level(
    originalImage: 'assets/images/date_a.png',
    changedImage: 'assets/images/date_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.174, 0.492, 0.045), // 자전거 앞 바구니 (사라진 자리)
      Answer(0.928, 0.538, 0.040), // 고양이 꼬리 (말린 방향)
      Answer(0.556, 0.396, 0.035), // 우체통 위 은행잎 더미 (추가)
      Answer(0.805, 0.708, 0.048), // 책 위 펜 및 페이지 (변경)
      Answer(0.583, 0.843, 0.035), // 강아지 스카프 (물방울무늬)
    ],
  ),
  // STAGE 16 동물원 (보통)
  Level(
    originalImage: 'assets/images/zoo_a.png',
    changedImage: 'assets/images/zoo_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.284, 0.476, 0.060), // 원숭이 팔 (한 팔로 매달림)
      Answer(0.694, 0.231, 0.035), // 새집 입구 (하트)
      Answer(0.775, 0.416, 0.048), // 가운데 펭귄 (사라진 자리)
      Answer(0.253, 0.701, 0.060), // 곰과 토끼 모양 풍선 (보라색, 한 영역)
      Answer(0.639, 0.883, 0.040), // 아이스크림 수레 로고 (소프트아이스크림)
    ],
  ),
  // STAGE 17 빵집 (보통)
  Level(
    originalImage: 'assets/images/bakery_a.png',
    changedImage: 'assets/images/bakery_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.219, 0.495, 0.065), // 밀대 (사라진 자리)
      Answer(0.485, 0.545, 0.035), // 컵케이크 포장지 (노란색)
      Answer(0.827, 0.486, 0.035), // 커피 머신 오른쪽 컵 (사라진 자리)
      Answer(0.601, 0.206, 0.040), // 시계 (10시 15분)
      Answer(0.983, 0.109, 0.035), // 맨 오른쪽 노란 삼각 장식 (무늬 제거)
    ],
  ),
  // STAGE 18 꽃집 (보통)
  Level(
    originalImage: 'assets/images/florist_a.png',
    changedImage: 'assets/images/florist_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.920, 0.242, 0.035), // 새장 속 새 (사라진 자리)
      Answer(0.277, 0.484, 0.035), // 자전거 안장 (녹색)
      Answer(0.551, 0.338, 0.058), // 벽 진열대 왼쪽 화분 2개 (갈색 계열, 한 영역)
      Answer(0.327, 0.971, 0.050), // 흙 포대 옆 바닥 흙더미 (사라진 자리)
      Answer(0.424, 0.708, 0.035), // 튤립 꽃잎 (보라색)
    ],
  ),
  // STAGE 19 아쿠아리움 (보통)
  Level(
    originalImage: 'assets/images/aquarium_a.png',
    changedImage: 'assets/images/aquarium_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.831, 0.184, 0.045), // 왼쪽에서 네 번째 천장 전등 (꺼짐)
      Answer(0.151, 0.506, 0.035), // 왼쪽 수조의 오른쪽 물고기 (사라진 자리)
      Answer(0.820, 0.410, 0.040), // 분홍색 타원형 풍선 (사라진 자리)
      Answer(0.340, 0.839, 0.040), // 표지판 두 번째 줄 (물고기와 화살표 반전)
      Answer(0.450, 0.292, 0.035), // 가오리 입 (O자 모양)
    ],
  ),
  // STAGE 20 마법사의 방 (보통)
  Level(
    originalImage: 'assets/images/wizard_a.png',
    changedImage: 'assets/images/wizard_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.297, 0.236, 0.035), // 창밖의 달 (모양 및 방향 변경)
      Answer(0.097, 0.141, 0.040), // 위쪽 진열대 보라색 물약병 (사라진 자리)
      Answer(0.164, 0.397, 0.035), // 촛대 오른쪽 양초 (불 꺼짐)
      Answer(0.600, 0.428, 0.045), // 모래시계 위쪽 모래 (아래로 이동)
      Answer(0.958, 0.727, 0.035), // 바구니 잠금장치 (사라진 자리)
    ],
  ),
  // STAGE 21 우주기지 (어려움)
  Level(
    originalImage: 'assets/images/spacebase_a.png',
    changedImage: 'assets/images/spacebase_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.317, 0.838, 0.040), // 모형 로켓의 가로 띠 (녹색)
      Answer(0.459, 0.166, 0.048), // 작은 갈색 행성 고리와 인접 고리 일부 (한 영역)
      Answer(0.420, 0.461, 0.045), // 보조망원경 (사라진 자리)
      Answer(0.484, 0.735, 0.055), // 보급품 상자의 음료 용기 2개 (색 변경, 한 영역)
      Answer(0.931, 0.836, 0.040), // 암석 표본 상자 오른쪽 위 칸 (암석 제거)
    ],
  ),
  // STAGE 22 기차역 (어려움)
  Level(
    originalImage: 'assets/images/station_a.png',
    changedImage: 'assets/images/station_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.903, 0.177, 0.045), // 벽시계 바늘 방향 변경
      Answer(0.363, 0.168, 0.035), // 기둥 위 원형 철제 장식 내부에 사각형 추가
      Answer(0.262, 0.450, 0.070), // 기차 뒤 배경 전봇대 및 전선 제거
      Answer(0.071, 0.515, 0.100), // 기차 출입문 안쪽 커튼 닫힘
      Answer(0.536, 0.749, 0.032), // 벤치 위 갈색 가방 잠금장치 모양 변경
    ],
  ),
  // STAGE 23 골동품점 (어려움)
  Level(
    originalImage: 'assets/images/antique_a.png',
    changedImage: 'assets/images/antique_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.450, 0.125, 0.035), // 천장 초록색 삼각 깃발의 세로 줄무늬
      Answer(0.696, 0.249, 0.040), // 벽 그림 속 오른쪽 나무 제거
      Answer(0.959, 0.485, 0.035), // 오른쪽 진열장 유리잔 제거
      Answer(0.233, 0.601, 0.045), // 초록색 두루마리가 책으로 변경
      Answer(0.599, 0.785, 0.050), // 바이올린 아래 받침대 제거
    ],
  ),
  // STAGE 24 해적선 (어려움)
  Level(
    originalImage: 'assets/images/pirate_a.png',
    changedImage: 'assets/images/pirate_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.367, 0.179, 0.042), // 해적 깃발의 교차 뼈가 흰색 칼로 변경
      Answer(0.401, 0.282, 0.023), // 섬 왼쪽 야자수 제거
      Answer(0.565, 0.567, 0.065), // 계단 두 칸에서 한 칸으로 변경
      Answer(0.391, 0.861, 0.052), // 의자 등받이 세로 살 개수 변경
      Answer(0.956, 0.764, 0.035), // 낚싯바늘 모양 변경
    ],
  ),
  // STAGE 25 박물관 (어려움)
  Level(
    originalImage: 'assets/images/museum_a.png',
    changedImage: 'assets/images/museum_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.743, 0.044, 0.032), // 천장 창문 밖 천사 추가
      Answer(0.309, 0.341, 0.035), // 나비 표본 가운데 나비 색 변경
      Answer(0.894, 0.451, 0.035), // 안내책자 한 권 제거
      Answer(0.189, 0.670, 0.047), // 노란색 광물 모양 변경
      Answer(0.812, 0.742, 0.035), // 분홍색 산호 표본 이름표 추가
    ],
  ),
  // STAGE 26 발명가의 작업실 (어려움)
  Level(
    originalImage: 'assets/images/inventor_a.png',
    changedImage: 'assets/images/inventor_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.790, 0.316, 0.035), // 빨간 전선 끝이 한 줄로 변경
      Answer(0.364, 0.469, 0.032), // 앞치마 주머니의 펜 제거
      Answer(0.618, 0.549, 0.034), // 펼쳐진 설계도 가운데 막대 제거
      Answer(0.253, 0.839, 0.045), // 스패너 손잡이 홈 제거
      Answer(0.418, 0.829, 0.050), // 원형 줄자가 사각형으로 변경
    ],
  ),
  // STAGE 27 온실 (어려움)
  Level(
    originalImage: 'assets/images/greenhouse_a.png',
    changedImage: 'assets/images/greenhouse_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.128, 0.308, 0.065), // 왼쪽 매달린 화분의 오른쪽 줄기 제거
      Answer(0.658, 0.392, 0.036), // 창밖 집 창문 제거
      Answer(0.069, 0.640, 0.027), // 왼쪽 식물 잎 위 무당벌레 제거
      Answer(0.484, 0.809, 0.030), // 분수 연꽃이 분홍색으로 변경
      Answer(0.968, 0.547, 0.033), // 레몬 오른쪽 아래 열매 색이 초록빛으로 변경
    ],
  ),
  // STAGE 28 중세 시장 (어려움)
  Level(
    originalImage: 'assets/images/medievalmarket_a.png',
    changedImage: 'assets/images/medievalmarket_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.247, 0.111, 0.055), // 왼쪽 건물 지붕 굴뚝 제거
      Answer(0.794, 0.084, 0.035), // 상단 노란색 깃발 끝이 역삼각형으로 변경
      Answer(0.335, 0.321, 0.037), // 건물 발코니 가운데 꽃 상자 제거
      Answer(0.843, 0.591, 0.045), // 오른쪽 걸린 양탄자의 마름모 무늬가 원형으로 변경
      Answer(0.111, 0.657, 0.065), // 왼쪽 과일 상자 영역 (초록색 과일 및 모과 모양 변경)
    ],
  ),
  // STAGE 29 미니어처 도시 (어려움)
  Level(
    originalImage: 'assets/images/miniaturecity_a.png',
    changedImage: 'assets/images/miniaturecity_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.425, 0.098, 0.033), // 가운데 열기구 줄무늬가 가로세로 격자로 변경
      Answer(0.526, 0.282, 0.035), // 교회 뒤 도로의 차량 제거
      Answer(0.076, 0.708, 0.035), // 소방서 옥상 환기구 제거
      Answer(0.812, 0.824, 0.033), // 두 전화부스 중 오른쪽 전화부스 제거
      Answer(0.338, 0.922, 0.033), // 역 앞 자전거 중 오른쪽 자전거 제거
    ],
  ),
  // STAGE 30 궁전 (어려움)
  Level(
    originalImage: 'assets/images/palace_a.png',
    changedImage: 'assets/images/palace_b.png',
    aspectRatio: 1152 / 864,
    answers: [
      Answer(0.372, 0.438, 0.045), // 왼쪽 창밖의 작은 탑 제거
      Answer(0.019, 0.286, 0.038), // 왼쪽 방패 뒤 칼 한 자루 제거
      Answer(0.706, 0.684, 0.040), // 오른쪽 식탁의 접시 한 개 제거
      Answer(0.901, 0.558, 0.032), // 오른쪽 거울에 비친 양초 제거
      Answer(0.242, 0.958, 0.050), // 왼쪽 바닥 붉은 쿠션의 꽃무늬 제거
    ],
  ),
];

// 튜토리얼은 별도의 연습용 레벨이며 30개 정식 스테이지에 포함하지 않아요.
const Level tutorialLevel = Level(
  originalImage: 'assets/images/tutorial_a.png',
  changedImage: 'assets/images/tutorial_b.png',
  aspectRatio: 1152 / 864,
  answers: [
    Answer(0.126, 0.186, 0.062), // 벽시계: 3시 정각
    Answer(0.406, 0.546, 0.064), // 소파 쿠션: 빨간색에서 파란색
    Answer(0.479, 0.684, 0.042), // 파란 머그컵 제거
    Answer(0.906, 0.721, 0.062), // 오른쪽 화분: 갈색에서 초록색
    Answer(0.743, 0.909, 0.124), // 고양이 아래 방석 제거
  ],
);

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

const int easyMemorizeSeconds = 60; // 쉬움 및 튜토리얼
const int normalMemorizeSeconds = 90; // 보통
const int hardMemorizeSeconds = 120; // 어려움
const int findSeconds = 90; // 모든 난이도 및 튜토리얼 (1분 30초)

// levelIndex는 0부터 시작하므로 0~9, 10~19, 20~29에 해당해요.
int memorizeSecondsForStage(int levelIndex) {
  if (levelIndex < sections[0].end) return easyMemorizeSeconds;
  if (levelIndex < sections[1].end) return normalMemorizeSeconds;
  return hardMemorizeSeconds;
}
const int maxMistakes = 5; // 틀릴 수 있는 횟수
const double maxStretch = 1.35; // 그림을 가로로 늘리는 최대 배율 (1.0이면 원래 비율)
const double panelWidth = 100; // 양옆 설명 칸의 기본 너비 (카메라 구멍 여백은 따로 더해져요)
const int stagesPerRow = 10; // 스테이지 선택 화면에서 한 줄에 보여줄 꽃 개수
const bool debugTools = true; // 개발용 버튼 (출시 전에는 false로 바꿔요)

// 찾은 정답 수에 따른 별 개수 (정답 3개부터 클리어)
const int minCorrectToClear = 3;
int starsForFound(int found) {
  if (found >= 5) return 3;
  if (found == 4) return 2;
  if (found == minCorrectToClear) return 1;
  return 0;
}

// 5번째 오답으로 종료된 경우에는 정답 수와 상관없이 실패예요.
enum FinishReason { allFound, timeUp, noLives }

int starsForResult(int found, FinishReason reason) {
  return reason == FinishReason.noLives ? 0 : starsForFound(found);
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
  static const String _tutorialKey = 'tutorial_seen_v3';
  static bool tutorialSeen = false;
  static final Map<int, int> stars = {}; // 스테이지 번호 -> 최고 별 개수

  static bool isCleared(int index) => stars.containsKey(index);

  // 저장된 기록 불러오기
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_key) ?? [];
    tutorialSeen = prefs.getBool(_tutorialKey) ?? false;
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

  // 튜토리얼을 완료하거나 건너뛰면 자동으로 다시 표시하지 않아요.
  static Future<void> markTutorialSeen() async {
    tutorialSeen = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_tutorialKey, true);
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

class TitleScreen extends StatefulWidget {
  const TitleScreen({super.key});

  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends State<TitleScreen> {
  bool _opening = false;

  Future<bool> _showTutorial() async {
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const TutorialScreen()),
    );
    if (completed != true) return false;
    await Progress.markTutorialSeen();
    return true;
  }

  Future<void> _startGame() async {
    if (_opening) return;
    _opening = true;
    try {
      if (!Progress.tutorialSeen) {
        if (!await _showTutorial() || !mounted) return;
      }
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const StageSelectScreen()),
      );
    } finally {
      _opening = false;
    }
  }

  Future<void> _openTutorial() async {
    if (_opening) return;
    _opening = true;
    try {
      await _showTutorial();
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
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
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _startGame,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 32, vertical: 8),
                    child: Text('START', style: TextStyle(fontSize: 20)),
                  ),
                ),
                TextButton(
                  onPressed: _openTutorial,
                  child: const Text('게임 방법'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────── 튜토리얼 ─────────────
// 별도 그림을 실제 게임 화면에 넣어 정식 스테이지와 같은 방식으로 연습해요.
class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key});

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  bool _launching = false;
  bool _completed = false;
  String? _loadError;

  void _finish() => Navigator.of(context).pop(true);

  Future<void> _launchPractice() async {
    if (_launching) return;
    setState(() {
      _launching = true;
      _loadError = null;
    });

    // 그림이 로딩되기 전에 연습 시간이 줄어드는 것을 방지해요.
    bool failed = false;
    try {
      await Future.wait<void>([
        precacheImage(
          const AssetImage('assets/images/tutorial_a.png'),
          context,
          onError: (_, __) { failed = true; },
        ),
        precacheImage(
          const AssetImage('assets/images/tutorial_b.png'),
          context,
          onError: (_, __) { failed = true; },
        ),
      ]);
      if (!mounted) return;
      if (failed) {
        setState(() {
          _loadError = '튜토리얼 이미지 파일을 확인해 주세요.\n'
              'assets/images/tutorial_a.png\n'
              'assets/images/tutorial_b.png';
        });
        return;
      }
      final completed = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => const GameScreen(isTutorial: true),
        ),
      );
      if (mounted && completed == true) {
        setState(() => _completed = true);
      }
    } finally {
      if (mounted) setState(() => _launching = false);
    }
  }

  Widget _ruleLine(String label, int stars) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(label, style: const TextStyle(fontSize: 16))),
          const SizedBox(width: 8),
          buildStars(stars, 22),
        ],
      ),
    );
  }

  // 연습 시작 전과 완료 후 동일한 정식 게임 규칙을 표시해요.
  // 연습을 건너뛰더라도 이 안내 화면은 먼저 표시됩니다.
  Widget _rules(bool wide) {
    final timing = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('그림 기억 시간',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text(
          '튜토리얼 · 쉬움(1~10)  ${easyMemorizeSeconds}초\n'
              '보통(11~20)  ${normalMemorizeSeconds}초\n'
              '어려움(21~30)  ${hardMemorizeSeconds}초',
          style: TextStyle(fontSize: 15, height: 1.45),
        ),
        const SizedBox(height: 8),
        const Text('정답 찾기: 모든 스테이지 ${findSeconds}초',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        const Text('기억을 마쳤다면 SKIP을 눌러 바로 찾을 수 있어요.\n'
            '달라진 곳을 터치하세요. 빨간 원은 정답, X는 오답이에요.',
            style: TextStyle(fontSize: 14, height: 1.4)),
      ],
    );
    final rating = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('변경점 5개 · 오답 기회 ${maxMistakes}번',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        _ruleLine('5개 발견 · 즉시 클리어', 3),
        _ruleLine('4개 발견 · 시간 종료 후 클리어', 2),
        _ruleLine('3개 발견 · 시간 종료 후 클리어', 1),
        _ruleLine('2개 이하 · 실패', 0),
        const SizedBox(height: 5),
        const Text('오답 기회를 모두 소진하면 실패해요.\n'
            '다시 도전해서 최고 별점을 갱신할 수 있어요.',
            style: TextStyle(fontSize: 13, color: Colors.black54, height: 1.35)),
      ],
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 820),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_completed) ...[
            const Text('연습 완료! 이제 도전해 보세요.',
                style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
          ],
          if (wide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: timing),
                const SizedBox(width: 24),
                Expanded(child: rating),
              ],
            )
          else ...[
            timing,
            const SizedBox(height: 12),
            rating,
          ],
          const SizedBox(height: 10),
          const Text('튜토리얼은 쉬움과 동일한 조건이며, 연습 별점은 총 90개에 포함되지 않아요.',
              style: TextStyle(color: Colors.black54, fontSize: 13)),
          if (_loadError != null) ...[
            const SizedBox(height: 6),
            Text(_loadError!, style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 4,
            children: [
              if (_completed)
                ElevatedButton(onPressed: _finish, child: const Text('완료'))
              else ...[
                ElevatedButton(
                  onPressed: _launching ? null : _launchPractice,
                  child: Text(_launching ? '그림 불러오는 중…' : '연습 시작'),
                ),
                TextButton(
                  onPressed: _launching ? null : _finish,
                  child: const Text('연습 건너뛰기'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('게임 방법'),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,

      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: _rules(constraints.maxWidth >= 560),
            ),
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
    // 카메라 구멍이 가리는 좌우 여백 (배경은 끝까지, 내용은 이 여백을 피해요)
    final insets = MediaQuery.of(context).padding;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('스테이지 선택'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        surfaceTintColor: Colors.transparent,
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.star, color: Colors.amber.shade700, size: 19),
                const SizedBox(width: 4),
                Text('${Progress.stars.values.fold<int>(0, (sum, count) => sum + count)} / ${levels.length * 3}'),
              ],
            ),
          ),
          if (debugTools)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: '기록 초기화 (개발용)',
              onPressed: _resetProgress,
            ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.fromLTRB(16 + insets.left, 0, 16 + insets.right, 0),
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
          // 한 줄에 꽃 10개가 항상 들어오도록 개수를 고정해요
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: stagesPerRow,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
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
            child: LayoutBuilder(
              builder: (context, c) {
                // 꽃 크기에 맞춰 번호 글자 크기를 정해요
                final side = math.min(c.maxWidth, c.maxHeight);
                return Stack(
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
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: side * 0.26,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                          : Icon(
                        Icons.lock,
                        color: Colors.white,
                        size: side * 0.24,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          SizedBox(
            height: 16,
            child: cleared ? buildStars(Progress.stars[i] ?? 0, 12) : null,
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
  final bool isTutorial;
  const GameScreen({super.key, this.levelIndex = 0, this.isTutorial = false});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late int _levelIndex;
  Phase _phase = Phase.memorize;
  int _secondsLeft = easyMemorizeSeconds;
  Timer? _timer;
  final Stopwatch _phaseClock = Stopwatch();
  Timer? _wrongTimer;
  final Set<int> _found = {};
  int _mistakes = 0;
  Offset? _wrongTap;
  FinishReason? _finishReason;

  Level get _level => widget.isTutorial ? tutorialLevel : levels[_levelIndex];
  int get _memorizeLimit => widget.isTutorial
      ? easyMemorizeSeconds
      : memorizeSecondsForStage(_levelIndex);
  int get _findLimit => findSeconds;
  bool get _finished => _finishReason != null;
  int get _resultStars => _finishReason == null
      ? 0
      : starsForResult(_found.length, _finishReason!);
  // 튜토리얼도 실제 쉬움 스테이지와 동일한 점수 및 클리어 조건을 사용해요.
  bool get _cleared => _finished && _resultStars > 0;
  bool get _failed => _finished && !_cleared;
  bool get _timedOut => _finishReason == FinishReason.timeUp;
  String get _findTime =>
      '${_secondsLeft ~/ 60}:${(_secondsLeft % 60).toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    _levelIndex = widget.levelIndex;
    _resetStage();
    _startTimer();
  }

  @override
  void dispose() {
    _stopTimer();
    _wrongTimer?.cancel();
    super.dispose();
  }

  void _resetStage() {
    _stopTimer();
    _wrongTimer?.cancel();
    _phase = Phase.memorize;
    _secondsLeft = _memorizeLimit;
    _found.clear();
    _mistakes = 0;
    _wrongTap = null;
    _finishReason = null;
  }

  // 실제 경과 시간을 기준으로 계산하여 타이머 호출이 지연돼도
  // 제한 시간이 늘어나지 않게 해요.
  int _remainingSeconds() {
    final limit = _phase == Phase.memorize ? _memorizeLimit : _findLimit;
    final remainingMs = limit * 1000 - _phaseClock.elapsedMilliseconds;
    return math.max(0, (remainingMs / 1000).ceil());
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
    _phaseClock.stop();
  }

  void _startTimer() {
    _stopTimer();
    _phaseClock
      ..reset()
      ..start();
    _timer = Timer.periodic(const Duration(milliseconds: 200), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final seconds = _remainingSeconds();
      if (seconds == 0) {
        if (_phase == Phase.memorize) {
          _startFind();
        } else {
          _finishStage(FinishReason.timeUp);
        }
        return;
      }
      if (seconds != _secondsLeft) {
        setState(() {
          _secondsLeft = seconds;
        });
      }
    });
  }

  void _startFind() {
    if (_phase != Phase.memorize) return;
    _stopTimer();
    setState(() {
      _phase = Phase.find;
      _secondsLeft = _findLimit;
    });
    _startTimer();
  }

  // 모든 종료 경로를 한곳에서 처리해 별이 두 번 저장되지 않도록 해요.
  void _finishStage(FinishReason reason) {
    if (_phase != Phase.find || _finished) return;
    _stopTimer();
    _wrongTimer?.cancel();
    setState(() {
      _finishReason = reason;
      if (reason != FinishReason.noLives) _wrongTap = null;
      if (reason == FinishReason.timeUp) _secondsLeft = 0;
    });
    if (_cleared && !widget.isTutorial) {
      Progress.saveStars(_levelIndex, _resultStars);
    }
  }

  void _restartStage() {
    setState(_resetStage);
    _startTimer();
  }

  void _nextLevel() {
    if (widget.isTutorial || !_cleared || _levelIndex >= levels.length - 1) return;
    setState(() {
      _levelIndex++;
      _resetStage();
    });
    _startTimer();
  }

  void _goToMenu() {
    _stopTimer();
    Navigator.of(context).pop();
  }

  void _completeTutorial() {
    if (!widget.isTutorial || !_cleared) return;
    _stopTimer();
    Navigator.of(context).pop(true);
  }

  void _onTap(Offset local, Size size) {
    if (_phase != Phase.find || _finished) return;
    // 마지막 터치가 타이머 이벤트보다 먼저 처리돼도 제한 시간을 지켜요.
    if (_remainingSeconds() == 0) {
      _finishStage(FinishReason.timeUp);
      return;
    }

    bool alreadyFound = false;
    for (int i = 0; i < _level.answers.length; i++) {
      final a = _level.answers[i];
      final dx = local.dx - a.x * size.width;
      final dy = local.dy - a.y * size.height;
      final r = a.radius * size.width;
      if (dx * dx + dy * dy <= r * r) {
        if (_found.contains(i)) {
          alreadyFound = true;
          continue;
        }
        setState(() {
          _found.add(i);
          _wrongTap = null;
        });
        if (_found.length == _level.answers.length) {
          _finishStage(FinishReason.allFound);
        }
        return;
      }
    }

    // 이미 찾은 위치를 다시 눌렀을 때는 기회를 차감하지 않아요.
    if (alreadyFound) return;

    // 오답
    _wrongTimer?.cancel();
    setState(() {
      _mistakes++;
      _wrongTap = Offset(local.dx / size.width, local.dy / size.height);
    });
    if (_mistakes >= maxMistakes) {
      _finishStage(FinishReason.noLives);
    }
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
    // 카메라 구멍이 가리는 좌우 여백 (배경은 끝까지, 글자와 버튼은 이 여백을 피해요)
    final insets = MediaQuery.of(context).padding;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        left: false,
        right: false,
        child: Row(
          children: [
            SizedBox(
              width: panelWidth + insets.left,
              child: _buildLeftPanel(isMemorize, insets.left),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // 그림을 화면 높이에 꽉 채우고, 좌우도 허용되는 만큼만 늘려요
                  final availRatio =
                      constraints.maxWidth / constraints.maxHeight;
                  final stretchedRatio = level.aspectRatio * maxStretch;
                  final ratio = math.max(
                    level.aspectRatio,
                    math.min(availRatio, stretchedRatio),
                  );
                  return Center(
                    child: AspectRatio(
                      aspectRatio: ratio,
                      child: isMemorize
                          ? Image.asset(level.originalImage, fit: BoxFit.fill)
                          : _buildFindImage(level),
                    ),
                  );
                },
              ),
            ),
            SizedBox(
              width: panelWidth + insets.right,
              child: _buildRightPanel(isMemorize, insets.right),
            ),
          ],
        ),
      ),
    );
  }

  // 줄마다 칸 너비에 맞춰 글자 크기를 줄여서, 줄이 어색하게 꺾이지 않게 해요
  Widget _messageText(String message) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final line in message.split('\n'))
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              line,
              style: const TextStyle(color: Colors.black87, fontSize: 16),
            ),
          ),
      ],
    );
  }

  Widget _buildLeftPanel(bool isMemorize, double inset) {
    String message;
    if (isMemorize) {
      message = '그림을\n기억하세요!';
    } else if (_cleared) {
      message = widget.isTutorial
          ? (_timedOut ? '연습 성공!\n시간 종료' : '연습 성공!')
          : (_timedOut ? '클리어!\n시간 종료' : '클리어!');
    } else if (_timedOut) {
      message = '시간 초과!\n다시 도전해\n보세요';
    } else if (_failed) {
      message = '기회 소진!\n다시 도전해\n보세요';
    } else {
      message = '바뀐 곳을\n찾아보세요!';
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(8 + inset, 8, 8, 8),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.isTutorial ? '튜토리얼' : 'STAGE ${_levelIndex + 1}',
                    style: const TextStyle(color: Colors.black54, fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  _messageText(message),
                  if (_cleared) ...[
                    const SizedBox(height: 12),
                    buildStars(_resultStars, 22),
                  ],
                  if (isMemorize || (!_cleared && !_failed)) ...[
                    const SizedBox(height: 12),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        isMemorize ? '$_secondsLeft' : _findTime,
                        style: TextStyle(
                          color: !isMemorize && _secondsLeft <= 10
                              ? Colors.red
                              : Colors.deepOrange,
                          fontSize: isMemorize ? 36 : 30,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          _actionButton(_goToMenu, widget.isTutorial ? '게임 방법' : '메뉴'),
        ],
      ),
    );
  }

  Widget _buildRightPanel(bool isMemorize, double inset) {
    final total = _level.answers.length;
    final lives = maxMistakes - _mistakes;
    return Padding(
      padding: EdgeInsets.fromLTRB(8, 8, 8 + inset, 8),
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
                  const SizedBox(height: 12),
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
                        size: 14,
                        color: i < lives ? Colors.red : Colors.black12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_cleared) _actionButton(_restartStage, '다시 도전'),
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
      if (widget.isTutorial) {
        return _actionButton(_completeTutorial, '연습 완료');
      }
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
