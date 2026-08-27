# 06. SLAM — 지도 만들기

**SLAM = Simultaneous Localization And Mapping**
"내가 어디 있는지 모르는 상태에서, 지도를 그리면서 동시에 내 위치도 찾는다"

닭이 먼저냐 달걀이 먼저냐 같은 문제입니다. 지도가 있어야 내 위치를 알고, 내 위치를 알아야 지도를 그릴 수 있으니까요. SLAM은 이 둘을 **동시에 조금씩** 풀어나갑니다.

---

## 1. 왜 필요한가 — 오도메트리의 한계

바퀴 회전수로 위치를 계산하는 것이 **오도메트리**입니다. 문제는:

- 바퀴가 미끄러지면 실제보다 많이 갔다고 착각
- 카펫, 문턱, 회전할 때마다 오차 발생
- **오차가 계속 쌓입니다.** 절대 줄어들지 않습니다

[05장 과제 2](05-TurtleBot3-실습.md)에서 정사각형을 반복 주행하면 점점 벗어나는 걸 봤을 겁니다.

SLAM은 **라이다로 본 주변 모양**을 기준점으로 삼아 이 오차를 보정합니다.
"아까 본 그 벽이 여기 있네 → 내 위치를 이만큼 수정해야겠다"

이것이 TF 트리에서 **`map → odom`** 변환입니다. 즉 **누적 오차 보정값**입니다.

---

## 2. slam_toolbox 실행

터미널 4개가 필요합니다.

```bash
# ── 터미널 1: 시뮬레이터
tb3 burger
ros2 launch turtlebot3_gazebo turtlebot3_world.launch.py

# ── 터미널 2: SLAM
ros2 launch slam_toolbox online_async_launch.py use_sim_time:=true

# ── 터미널 3: 시각화
rviz2

# ── 터미널 4: 운전
ros2 run teleop_twist_keyboard teleop_twist_keyboard
```

> 헤드리스로 돌리고 싶다면 [05장 2절](05-TurtleBot3-실습.md#헤드리스로-돌리기-)의 조합을 쓰세요.
> Lyrical 의 `turtlebot3_world.launch.py` 는 `gui` 인자가 없어 `gui:=false` 가 듣지 않습니다.

> **`use_sim_time:=true`를 절대 빠뜨리지 마세요.**
> 이게 없으면 SLAM이 실제 시계를 보고 Gazebo는 시뮬레이션 시계를 봐서
> "extrapolation into the future" 에러가 쏟아지고 지도가 안 만들어집니다.

### Cartographer 는 아직 못 씁니다

Cartographer 는 Google 이 만든 다른 SLAM 구현이고, slam_toolbox 와 결과를 비교해 보는 것이
좋은 실습입니다. 다만 이를 TurtleBot3 에 물려주는 `turtlebot3_cartographer` 가
**Lyrical 에 아직 릴리스되지 않았습니다.**

```bash
apt-cache policy ros-lyrical-turtlebot3-cartographer   # 버전이 잡히면 사용 가능
```

이 장은 `slam_toolbox` 만으로 전부 진행할 수 있습니다.

---

## 3. RViz2 설정

1. `Fixed Frame` = **`map`**
2. `Add` → `Map` → Topic = `/map`
3. `Add` → `LaserScan` → Topic = `/scan`, Reliability = **Best Effort**
4. `Add` → `RobotModel` → `/robot_description`
5. `Add` → `TF`

### 지도 색깔의 의미

| 색 | 값 | 의미 |
|---|---|---|
| 흰색 | 0 | 비어있음 (갈 수 있음) |
| 검정 | 100 | 장애물 |
| 회색 | -1 | **모름** (아직 안 가봄) |

**회색을 없애는 것이 목표**입니다.

---

## 4. 지도를 잘 만드는 요령

이게 실제로 가장 중요합니다.

| 하지 말 것 | 대신 |
|---|---|
| 빠르게 달리기 | **천천히** (0.1~0.15 m/s) |
| 제자리에서 빙글빙글 | 회전은 **아주 천천히** |
| 급회전 | 부드럽게 |
| 한 방향으로만 훑기 | **왔던 길을 다시 지나가기** ← 핵심 |

### 왜 왔던 길을 다시 가야 하나 — 루프 클로저

이미 지나온 곳을 다시 방문하면, SLAM이 "여기 아까 그 자리다!"를 인식하고 **그동안 쌓인 오차를 한 번에 펴줍니다.** 이걸 **루프 클로저(loop closure)** 라고 합니다.

RViz에서 보고 있으면 지도가 **순간적으로 촥 정렬되는 순간**이 있습니다. 그게 루프 클로저입니다.

**권장 주행 패턴:** 방을 한 바퀴 → 반대 방향으로 다시 한 바퀴 → 가운데 가로질러 보기

> 회전이 빠르면 라이다 스캔 매칭이 실패해서 지도가 겹쳐 그려집니다.
> 지도가 이중으로 보이면 십중팔구 너무 빨리 돈 겁니다. 다시 하세요.

---

## 5. 지도 저장

지도가 만족스러우면 **Gazebo와 SLAM을 끄기 전에** 저장하세요.

```bash
mkdir -p ~/ros2_ws/maps
cd ~/ros2_ws/maps

ros2 run nav2_map_server map_saver_cli -f my_map
```

두 파일이 생깁니다:

- **`my_map.pgm`** — 이미지 (회색조 지도)
- **`my_map.yaml`** — 메타데이터

```yaml
image: my_map.pgm
mode: trinary
resolution: 0.05      # 픽셀당 5cm
origin: [-1.5, -2.3, 0]   # 좌하단 모서리의 실제 좌표
negate: 0
occupied_thresh: 0.65
free_thresh: 0.25
```

> **`resolution`과 `origin`이 핵심입니다.** 이게 있어야 이미지의 픽셀을 실제 좌표로 변환할 수 있습니다.
> `.yaml`을 잃어버리면 `.pgm`은 그냥 그림 파일이 됩니다. 둘을 항상 같이 보관하세요.

`.pgm`은 GIMP 같은 이미지 편집기로 열어서 **수동으로 고칠 수 있습니다.**
잘못 찍힌 점을 흰색으로 지우거나, 못 가게 할 곳을 검게 칠하는 식으로요. 실무에서 흔히 합니다.

### slam_toolbox 전용 저장 (재개 가능한 형식)

```bash
ros2 service call /slam_toolbox/save_map slam_toolbox/srv/SaveMap "{name: {data: 'my_map'}}"

# 나중에 이어서 지도를 더 그릴 수 있는 형식
ros2 service call /slam_toolbox/serialize_map slam_toolbox/srv/SerializeMap "{filename: 'my_map_serial'}"
```

---

## 6. 저장한 지도 확인

```bash
ros2 run nav2_map_server map_server --ros-args \
  -p yaml_filename:=$HOME/ros2_ws/maps/my_map.yaml -p use_sim_time:=true

# 다른 터미널에서 활성화
ros2 lifecycle set /map_server configure
ros2 lifecycle set /map_server activate
```

RViz2에서 `/map`을 보면 저장한 지도가 뜹니다.

> **Nav2 노드는 대부분 "lifecycle 노드"입니다.** 실행만 해서는 동작하지 않고
> `configure` → `activate` 단계를 거쳐야 합니다. 처음에 반드시 헷갈리는 부분입니다.
> Nav2를 `bringup_launch`로 띄우면 `lifecycle_manager`가 이걸 자동으로 해줍니다.

---

## 7. SLAM 파라미터 (심화)

`slam_toolbox`의 주요 파라미터입니다. 기본값으로도 잘 되지만, 이해해두면 좋습니다.

| 파라미터 | 의미 | 조정 방향 |
|---|---|---|
| `resolution` | 지도 해상도 (m/픽셀) | 0.05 기본. 작을수록 정밀하지만 무거움 |
| `max_laser_range` | 사용할 최대 라이다 거리 | TB3는 3.5 |
| `minimum_travel_distance` | 이만큼 움직여야 스캔 처리 | 크게 하면 가벼워짐 |
| `minimum_travel_heading` | 이만큼 회전해야 스캔 처리 | 크게 하면 가벼워짐 |
| `loop_search_maximum_distance` | 루프 클로저 탐색 범위 | 크면 정확하나 무거움 |

**CPU 가 버거우면** `minimum_travel_distance`를 0.5 정도로 키우면 부하가 줄어듭니다.

```bash
ros2 param list /slam_toolbox
ros2 param get /slam_toolbox minimum_travel_distance
```

---

## 실습 과제

### 과제 1 — 지도 완성
`turtlebot3_world`의 지도를 회색 영역 없이 완성하고 저장하세요.

### 과제 2 — 루프 클로저 관찰
RViz2를 보면서 한 바퀴 돈 뒤 출발점에 도착하는 순간을 관찰하세요.
지도가 정렬되는 순간을 포착하고, 그 전후를 비교하세요.

### 과제 3 — 나쁜 지도 만들어보기 (중요)
일부러 빠르게, 급회전하며 주행해서 **엉망인 지도**를 만들어 보세요.
좋은 지도와 비교하면 왜 천천히 가야 하는지 몸으로 이해됩니다.

### 과제 4 — 자동 지도 작성
[05장의 장애물 회피 노드](05-TurtleBot3-실습.md)를 켜두고 SLAM을 돌려서, **사람 조작 없이** 지도가 만들어지는지 보세요.
잘 안 될 겁니다. **왜 안 되는지** 생각해 보세요. (힌트: 회피 알고리즘은 탐험을 목표로 하지 않습니다)

### 과제 5 — house 월드
`turtlebot3_house.launch.py`로 더 복잡한 환경의 지도를 만들어 보세요. 시간이 꽤 걸립니다.

---

## 확인 문제

1. SLAM이 하는 일 두 가지는?
2. 지도가 이중으로 겹쳐 보인다. 원인은?
3. `use_sim_time:=true`를 빠뜨리면?
4. `map_saver_cli`가 만드는 파일 2개와 각각의 역할은?
5. TF에서 `map → odom` 변환의 의미는?
6. `map_server`를 실행했는데 `/map` 토픽이 안 나온다. 왜?

<details>
<summary>정답</summary>

1. 지도 작성(Mapping)과 자기 위치 추정(Localization)을 동시에.
2. 너무 빠르게 이동하거나 급회전해서 라이다 스캔 매칭이 실패했다. 천천히 다시 주행.
3. SLAM 노드는 실제 시계, Gazebo는 시뮬레이션 시계를 봐서 TF 시간이 안 맞는다. "extrapolation into the future" 에러가 나고 지도가 생성되지 않는다.
4. `.pgm`(지도 이미지)과 `.yaml`(해상도·원점 등 메타데이터). `.yaml`이 없으면 픽셀을 실제 좌표로 변환할 수 없다.
5. 오도메트리의 누적 오차를 보정하는 값. SLAM/AMCL이 발행한다.
6. lifecycle 노드라서 `configure` → `activate`를 해줘야 한다.

</details>

---

이전: [05. TurtleBot3 실습](05-TurtleBot3-실습.md) · 다음: [07. Navigation2](07-Navigation2.md)
