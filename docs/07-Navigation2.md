# 07. Navigation2 — 자율주행

> ## ⚠ 이 장은 아직 진행할 수 없습니다
>
> Nav2 **알고리즘 패키지는 전부 설치되어 있지만**, 이를 띄우는 `nav2_bringup` 과
> `turtlebot3_navigation2` 가 Lyrical 에 아직 릴리스되지 않았습니다.
> 아래 내용은 그것들이 올라온 뒤에 쓸 수 있습니다. 개념 설명은 지금 읽어도 유효합니다.
>
> ```bash
> apt-cache policy ros-lyrical-nav2-bringup
> ```
>
> 또한 Lyrical 의 `turtlebot3_world.launch.py` 는 `gui` 인자가 없어
> 아래 `gui:=false` 는 듣지 않습니다. [05장 2절](05-TurtleBot3-실습.md#헤드리스로-돌리기-) 참고.

지도가 있고, 목적지를 찍으면 **알아서 갑니다.** ROS 2에서 가장 화려하고 가장 복잡한 부분입니다.

---

## 1. Nav2가 하는 일

```
"저기로 가줘"  →  [Nav2]  →  /cmd_vel (바퀴 속도)
```

내부에서 벌어지는 일:

| 단계 | 담당 | 설명 |
|---|---|---|
| 1. 내 위치 파악 | **AMCL** | 라이다와 지도를 대조해 현재 위치 추정 |
| 2. 큰 그림 경로 | **Planner** | 지도 전체를 보고 목적지까지 경로 계산 (A*, Dijkstra) |
| 3. 실제 조종 | **Controller** | 경로를 따라가며 실시간 속도 명령 생성 (DWB) |
| 4. 장애물 인식 | **Costmap** | 지도 + 실시간 라이다로 "가면 안 되는 곳" 계산 |
| 5. 막혔을 때 | **Recovery** | 제자리 회전, 후진, 코스트맵 초기화 등 |
| 6. 전체 조율 | **BT Navigator** | 행동 트리로 위 단계를 순서대로 실행 |

---

## 2. 실행

```bash
# ── 터미널 1: 시뮬레이터
tb3 burger
ros2 launch turtlebot3_gazebo turtlebot3_world.launch.py gui:=false

# ── 터미널 2: Nav2 + RViz2
ros2 launch turtlebot3_navigation2 navigation2.launch.py \
  use_sim_time:=true \
  map:=$HOME/ros2_ws/maps/my_map.yaml
```

지도가 없으면 TurtleBot3 패키지에 들어있는 기본 지도를 쓸 수 있습니다:

```bash
ros2 launch turtlebot3_navigation2 navigation2.launch.py use_sim_time:=true
```

### SLAM과 동시에 (지도 없이) 자율주행

```bash
ros2 launch turtlebot3_navigation2 navigation2.launch.py use_sim_time:=true slam:=True
```

---

## 3. 초기 위치 설정 — 반드시 해야 합니다

Nav2를 켜면 **로봇이 자기가 어디 있는지 모릅니다.** 사람이 알려줘야 합니다.

RViz2에서:

1. 상단 툴바 **`2D Pose Estimate`** 클릭
2. 지도에서 로봇의 **실제 위치**를 클릭
3. 클릭한 채로 **로봇이 바라보는 방향**으로 드래그 후 놓기

성공하면:
- 로봇 주변 **초록색 화살표 무리**(파티클)가 나타납니다
- 라이다 점들이 지도의 벽과 **딱 겹칩니다**

> **라이다 점과 지도 벽이 안 겹치면 초기 위치가 틀린 겁니다.** 다시 찍으세요.
> 이걸 안 하면 "로봇이 이상한 데로 간다", "경로를 못 짠다" 문제가 생깁니다.
> **Nav2 문제의 절반은 초기 위치 설정 실수입니다.**

### 파티클이 퍼져 있다가 모이는 이유

AMCL은 **파티클 필터**를 씁니다. "로봇이 여기 있을 수도, 저기 있을 수도" 하는 후보(파티클)를 뿌려놓고, 라이다 관측과 맞는 것만 살려서 점점 좁혀갑니다. 로봇을 조금 움직이면 파티클이 확 모입니다.

---

## 4. 목적지 지정

RViz2 상단 **`Nav2 Goal`** (또는 `2D Goal Pose`) 클릭 → 지도 위 목표 지점 클릭 & 방향 드래그

그러면:
- **초록/노란 선** = 전역 경로 (Planner가 짠 큰 그림)
- **파란 선** = 지역 경로 (Controller가 실제로 따라가는 길)
- 로봇이 움직이기 시작합니다

### 명령줄로 목표 보내기

```bash
ros2 topic pub --once /goal_pose geometry_msgs/msg/PoseStamped \
  "{header: {frame_id: 'map'}, pose: {position: {x: 1.5, y: 0.5, z: 0.0}, \
    orientation: {w: 1.0}}}"
```

### 액션으로 보내기 (피드백 확인 가능)

```bash
ros2 action send_goal /navigate_to_pose nav2_msgs/action/NavigateToPose \
  "{pose: {header: {frame_id: 'map'}, pose: {position: {x: 1.5, y: 0.5}, \
    orientation: {w: 1.0}}}}" --feedback
```

**Nav2는 액션 기반입니다.** [01장](01-ROS2-핵심개념.md)에서 배운 액션이 여기서 쓰입니다 — 오래 걸리고, 진행률(남은 거리)이 오고, 취소할 수 있죠.

---

## 5. 코스트맵 이해하기

Nav2 이해의 핵심입니다.

| 코스트맵 | 범위 | 용도 |
|---|---|---|
| **Global** | 지도 전체 | 전체 경로 계획 |
| **Local** | 로봇 주변 3x3m 정도 | 실시간 장애물 회피 |

### 레이어 구조

```
Static Layer      ← 저장된 지도 (고정 벽)
Obstacle Layer    ← 라이다로 실시간 감지한 장애물
Inflation Layer   ← 장애물 주변으로 "가까이 가지 마" 영역을 부풀림
```

**Inflation이 왜 필요한가:** 로봇은 점이 아니라 크기가 있습니다. 벽에 딱 붙는 경로를 짜면 실제로는 부딪힙니다. 그래서 장애물 주변을 로봇 반지름 + 여유만큼 부풀려서 "여기로는 경로를 짜지 마" 하고 표시합니다.

### RViz2에서 보기

`Add` → `Map` → Topic:
- `/global_costmap/costmap`
- `/local_costmap/costmap`

무지개색으로 보입니다. **빨강/분홍에 가까울수록 위험**, 파랑이 안전.

### 주요 파라미터

```yaml
inflation_layer:
  inflation_radius: 0.55      # 부풀리는 반경 (m)
  cost_scaling_factor: 3.0    # 거리에 따른 비용 감소율
robot_radius: 0.105           # TurtleBot3 burger 반지름
```

- `inflation_radius`가 **너무 크면** → 좁은 통로를 못 지나감
- **너무 작으면** → 벽에 부딪힘

```bash
ros2 param get /global_costmap/global_costmap inflation_layer.inflation_radius
ros2 param set /local_costmap/local_costmap inflation_layer.inflation_radius 0.4
```

**실시간으로 바꿔가며 실험해 보세요.** 이게 Nav2를 익히는 가장 빠른 길입니다.

---

## 6. 웨이포인트 순찰

RViz2 좌측 하단 **`Waypoint / Nav Through Poses`** 모드:

1. `Waypoint mode` 클릭
2. `Nav2 Goal`로 여러 지점을 순서대로 찍기
3. `Start Waypoint Following` 클릭

로봇이 찍은 순서대로 순회합니다.

코드로 하려면 `nav2_simple_commander`를 씁니다 ([08장](08-종합프로젝트.md)에서 다룹니다).

---

## 7. 진단

```bash
# Nav2 노드들 상태 확인
ros2 node list | grep -E 'amcl|planner|controller|bt_navigator'

# lifecycle 상태
ros2 lifecycle get /amcl
ros2 lifecycle get /controller_server

# AMCL 위치 추정 결과
ros2 topic echo /amcl_pose

# 계획된 경로
ros2 topic echo /plan --once

# 실제 나가는 속도 명령
ros2 topic echo /cmd_vel

# 행동 트리 상태
ros2 topic echo /behavior_tree_log
```

### 증상별 원인

| 증상 | 원인 |
|---|---|
| 로봇이 안 움직임 | 초기 위치 미설정 / lifecycle 미활성 / `/cmd_vel` 미발행 |
| 경로를 못 짬 | 목표가 코스트맵상 장애물 위 / 도달 불가 영역 |
| 벽에 부딪힘 | `inflation_radius`나 `robot_radius`가 너무 작음 |
| 좁은 곳을 못 지나감 | `inflation_radius`가 너무 큼 |
| 제자리에서 계속 회전 | Recovery 동작 중. 위치 추정이 틀렸을 가능성 |
| 라이다와 지도가 안 겹침 | 초기 위치 오류 |
| "Timed out waiting for transform" | `use_sim_time` 불일치 |

---

## 실습 과제

### 과제 1 — 기본 자율주행
직접 만든 지도로 Nav2를 띄우고, 방 반대편까지 자율주행시키세요.

### 과제 2 — 동적 장애물
로봇이 이동하는 도중 Gazebo GUI에서 박스를 경로 위에 끌어다 놓으세요.
Local Costmap에 나타나고 로봇이 우회하는지 확인하세요.

> GUI가 필요하므로 이 과제만 `gui:=true`로 실행하세요.

### 과제 3 — 파라미터 실험
`inflation_radius`를 0.2 / 0.55 / 1.0으로 바꿔가며 경로가 어떻게 달라지는지 관찰하세요.
1.0으로 하면 좁은 통로를 못 지나갈 겁니다.

### 과제 4 — 일부러 틀린 초기 위치
초기 위치를 엉뚱한 곳에 찍고 자율주행을 시켜보세요.
**어떻게 실패하는지 보는 것이 목적입니다.** 실무에서 이 증상을 알아보는 게 중요합니다.

### 과제 5 — 명령줄 자율주행
RViz 없이 `ros2 action send_goal`만으로 3개 지점을 순서대로 방문하게 하세요.

---

## 확인 문제

1. Nav2를 켜고 목표를 찍었는데 로봇이 안 움직인다. 가장 먼저 확인할 것은?
2. Global Costmap과 Local Costmap의 차이는?
3. Inflation Layer가 필요한 이유는?
4. AMCL의 초록 화살표(파티클)가 넓게 퍼져 있다가 모이는 이유는?
5. 로봇이 좁은 문을 통과하지 못한다. 조정할 파라미터와 방향은?
6. Nav2가 토픽이 아니라 액션 기반인 이유는?

<details>
<summary>정답</summary>

1. `2D Pose Estimate`로 초기 위치를 설정했는지. 라이다 점과 지도 벽이 겹치는지 확인.
2. Global은 지도 전체를 대상으로 전체 경로를 계획, Local은 로봇 주변 좁은 영역에서 실시간 장애물 회피를 담당.
3. 로봇은 점이 아니라 크기가 있으므로, 장애물 주변에 여유 공간을 두지 않으면 계획된 경로대로 가다 부딪힌다.
4. AMCL은 파티클 필터를 쓴다. 처음엔 여러 위치 후보를 뿌려두고, 라이다 관측과 맞는 것만 남기며 좁혀간다.
5. `inflation_radius`를 줄인다 (예: 0.55 → 0.3). 단, 너무 줄이면 벽에 부딪힌다.
6. 오래 걸리고, 진행 상황(남은 거리)을 알아야 하고, 도중에 취소할 수 있어야 하기 때문. ([01장](01-ROS2-핵심개념.md) 참고)

</details>

---

이전: [06. SLAM 지도 작성](06-SLAM-지도작성.md) · 다음: [08. 종합 프로젝트](08-종합프로젝트.md)
