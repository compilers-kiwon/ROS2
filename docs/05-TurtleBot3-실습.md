# 05. TurtleBot3 실습 — 완성된 로봇 다뤄보기

지금까지 로봇을 직접 만들었습니다. 이제 **잘 만들어진 로봇**을 써봅니다.
TurtleBot3는 ROS 학습의 사실상 표준 플랫폼이라, 자료가 압도적으로 많습니다.

> **Lyrical 에서의 가용성:** `turtlebot3_gazebo` 는 자기완결형이라 정상 설치되고
> 이 장은 그대로 진행할 수 있습니다. 다만 `turtlebot3_teleop` 과
> `turtlebot3_bringup` 은 아직 릴리스되지 않아 **대체 명령을 씁니다.**
> 아래에서 해당 지점마다 표시해 두었습니다.

---

## 1. 모델 고르기

| 모델 | 센서 | 비고 |
|---|---|---|
| `burger` | 라이다만 | **권장.** 가장 가벼움 |
| `waffle` | 라이다 + 카메라 | 무거움. 카메라 실습할 때만 |
| `waffle_pi` | 라이다 + 카메라(광각) | 무거움 |

```bash
tb3 burger        # 단축 명령 (= export TURTLEBOT3_MODEL=burger + .bashrc 반영)
echo $TURTLEBOT3_MODEL
```

> **`TURTLEBOT3_MODEL`을 설정하지 않으면 launch가 실패합니다.**
> `.bashrc`에 `burger`가 기본으로 들어가 있습니다.
> **터미널마다 설정되어 있어야 합니다** — 새 터미널을 열면 `.bashrc`가 자동 적용되지만,
> `tb3 waffle`로 바꿨다면 이미 열려 있는 다른 터미널에는 반영되지 않습니다.

---

## 2. 실행하기

### 기본 월드

```bash
ros2 launch turtlebot3_gazebo turtlebot3_world.launch.py
```

원통 장애물이 둘러싼 방이 뜹니다. SLAM 실습에 딱 좋은 구조입니다.

### 다른 월드들

```bash
ros2 launch turtlebot3_gazebo empty_world.launch.py       # 빈 공간
ros2 launch turtlebot3_gazebo turtlebot3_house.launch.py  # 집 (무거움)
```

> `turtlebot3_house`는 상당히 무겁습니다. 처음엔 `turtlebot3_world`로 하세요.

### 헤드리스로 돌리기 ★

> **주의 — Lyrical 에서는 `gui:=false` 가 듣지 않습니다.**
> `turtlebot3_world.launch.py` 가 `gui` 인자를 선언하지 않고 Gazebo GUI(`-g`)를
> 무조건 함께 띄웁니다. 인자를 줘도 아무 효과가 없습니다. 게다가 GUI 창을 그냥 닫으면
> `on_exit_shutdown` 때문에 시뮬레이터 전체가 같이 종료됩니다.
>
> 헤드리스가 필요하면 launch 가 하는 일을 **직접 조합**해야 합니다. 아래가 그 방법입니다.

먼저 경로를 잡습니다 (터미널마다):

```bash
export TB3_SHARE=$(ros2 pkg prefix turtlebot3_gazebo)/share/turtlebot3_gazebo
export GZ_SIM_RESOURCE_PATH="$TB3_SHARE/models:$GZ_SIM_RESOURCE_PATH"
```

터미널 3개로 나눠 실행합니다:

```bash
# 터미널 1 — Gazebo 서버만 (-s = 서버, GUI 없음)
ros2 launch ros_gz_sim gz_sim.launch.py \
  gz_args:="-r -s -v2 $TB3_SHARE/worlds/turtlebot3_world.world"

# 터미널 2 — URDF -> TF (계속 떠 있어야 함)
ros2 launch turtlebot3_gazebo robot_state_publisher.launch.py use_sim_time:=true

# 터미널 3 — 로봇 스폰 + ROS 브리지 (계속 떠 있어야 함)
ros2 launch turtlebot3_gazebo spawn_turtlebot3.launch.py
```

> **터미널 3 을 끄지 마세요.** 이름은 "스폰"이지만 이 launch 안에
> `ros_gz_bridge` 가 함께 들어 있습니다. 끄면 스폰된 로봇은 남아도
> **`/scan`, `/odom`, `/cmd_vel` 이 전부 사라집니다.** Gazebo 와 ROS 2 는
> 별개의 통신 시스템이라 브리지가 죽으면 ROS 쪽에서 아무것도 안 보입니다.

시각화는 별도 터미널에서 `rviz2` 로 합니다.

> **`turtlebot3_bringup` 이 Lyrical 에 아직 없습니다.** 미리 만들어진 RViz2 설정
> (`rviz2.launch.py`)을 쓸 수 없으므로 `rviz2` 를 그냥 띄우고 **아래 5절대로 직접
> 설정**하세요. 한 번 잡아두고 `File → Save Config As` 로 저장하면
> 다음부터 `rviz2 -d 내설정.rviz` 로 바로 띄울 수 있습니다.

### 그냥 GUI 로 돌려도 됩니다

헤드리스는 **3D 렌더링이 병목일 때** 의미가 있습니다. GPU 가속이 걸려 있고 CPU 여유가
있다면 기본 launch 를 그대로 쓰는 편이 훨씬 간단합니다:

```bash
ros2 launch turtlebot3_gazebo turtlebot3_world.launch.py
```

`glxinfo -B | grep 'OpenGL renderer'` 가 `llvmpipe` 를 뱉거나 RTF 가 눈에 띄게
떨어질 때만 위의 헤드리스 조합으로 가세요.

> launch 인자 이름은 패키지 버전에 따라 다를 수 있습니다. 확인하려면:
> ```bash
> ros2 launch turtlebot3_gazebo turtlebot3_world.launch.py --show-args
> ```

---

## 3. 운전하기

```bash
ros2 run teleop_twist_keyboard teleop_twist_keyboard
```

키 배치가 3x3 블록입니다:

```
u  i  o        i : 전진        , : 후진
j  k  l        j : 좌회전      l : 우회전
m  ,  .        k : 정지        u/o/m/. : 전진·후진하며 회전

q/z : 최대 속도 전체 증감
w/x : 직진 속도만 증감
e/c : 회전 속도만 증감
```

> **`turtlebot3_teleop` 은 Lyrical 에 아직 없습니다.** 인터넷 자료에 나오는
> `ros2 run turtlebot3_teleop teleop_keyboard` (w/x/a/d/s 배치)는 지금 쓸 수 없습니다.
> 위 `teleop_twist_keyboard` 가 같은 `/cmd_vel` 로 같은 `Twist` 를 발행하므로
> **로봇 동작은 완전히 같습니다.** 키 배치만 다릅니다.

> **주의:** teleop은 **터미널 창에 포커스가 있어야** 키를 받습니다.
> 다른 창을 클릭하면 로봇이 안 움직입니다.

---

## 4. 로봇 들여다보기

이제까지 배운 진단 명령을 전부 써볼 차례입니다.

```bash
ros2 node list
ros2 topic list
ros2 topic list -t | column -t

# 라이다
ros2 topic echo /scan --once
ros2 topic hz /scan
ros2 interface show sensor_msgs/msg/LaserScan

# 오도메트리
ros2 topic echo /odom --once
ros2 topic hz /odom

# IMU
ros2 topic echo /imu --once

# TF 트리
ros2 run tf2_tools view_frames
ros2 run tf2_tools tf2_echo odom base_footprint
```

### LaserScan 읽는 법

```
angle_min: -3.14      # 시작 각도 (rad)
angle_max:  3.14      # 끝 각도
angle_increment: 0.0175  # 한 칸당 각도 (= 1도)
range_min: 0.12       # 최소 측정 거리 (m)
range_max: 3.5        # 최대 측정 거리
ranges: [1.2, 1.3, inf, ...]   # 실제 거리 배열
```

- `ranges[i]`의 각도 = `angle_min + i * angle_increment`
- **`inf`는 "측정 범위 밖" 입니다.** 코드에서 반드시 걸러야 합니다.
- TurtleBot3 라이다는 최대 **3.5m** 입니다. 그보다 먼 벽은 `inf`로 나옵니다.

---

## 5. RViz2로 센서 보기

```bash
rviz2
```

설정:
1. `Global Options` → `Fixed Frame` = **`odom`**
2. `Add` → `LaserScan` → Topic = `/scan`
   - **`Reliability Policy`를 `Best Effort`로** ← 안 보이면 이것부터
   - `Size` = 0.05 정도로 키우면 잘 보임
3. `Add` → `RobotModel` → Description Topic = `/robot_description`
4. `Add` → `TF`
5. `Add` → `Odometry` → Topic = `/odom`

teleop으로 운전하면서 라이다 점들이 벽을 따라 움직이는 걸 보세요.

---

## 6. 코드로 로봇 제어하기

### 예제: 장애물 회피

`~/ros2_ws/src/study_py/study_py/tb3_avoid.py`

```python
import rclpy
from rclpy.node import Node
from geometry_msgs.msg import Twist
from sensor_msgs.msg import LaserScan
from rclpy.qos import qos_profile_sensor_data
import math


class Avoider(Node):
    def __init__(self):
        super().__init__('avoider')
        self.pub = self.create_publisher(Twist, '/cmd_vel', 10)
        self.sub = self.create_subscription(
            LaserScan, '/scan', self.on_scan,
            qos_profile_sensor_data)      # ★ 센서용 QoS 프로파일

    def on_scan(self, scan):
        # 전방 ±30도 범위의 최소 거리
        n = len(scan.ranges)
        span = int(math.radians(30) / scan.angle_increment)
        front = [scan.ranges[i % n] for i in range(-span, span + 1)]
        valid = [r for r in front if math.isfinite(r) and r > scan.range_min]
        d = min(valid) if valid else float('inf')

        cmd = Twist()
        if d < 0.5:
            cmd.angular.z = 0.6       # 막혔으면 제자리 회전
        else:
            cmd.linear.x = 0.15       # 아니면 전진
        self.pub.publish(cmd)


def main():
    rclpy.init()
    node = Avoider()
    try:
        rclpy.spin(node)
    except KeyboardInterrupt:
        pass
    finally:
        node.pub.publish(Twist())      # ★ 종료 시 정지 명령
        node.destroy_node()
        rclpy.try_shutdown()
```

**포인트 3가지:**

1. **`qos_profile_sensor_data`** — 센서 토픽은 이걸 써야 합니다. 기본 QoS로는 데이터가 안 옵니다.
2. **`inf` 필터링** — `min(scan.ranges)`를 그냥 하면 `inf` 때문에 엉뚱한 결과가 나옵니다.
3. **종료 시 정지 명령** — 안 보내면 마지막 속도로 계속 달립니다.

```bash
rosbuild && rossrc
ros2 run study_py tb3_avoid
```

---

## 실습 과제

### 과제 1 — 벽 따라가기
왼쪽 벽과 0.4m 거리를 유지하며 주행하는 노드를 만드세요.
(힌트: 왼쪽 90도 방향 거리를 읽고, 목표 거리와의 차이에 비례해 회전 — P 제어)

### 과제 2 — 사각형 주행
오도메트리(`/odom`)를 읽어서 1m x 1m 정사각형을 그리며 돌아오게 하세요.
출발점으로 얼마나 정확히 돌아오는지 확인하세요. **오차가 쌓이는 걸 직접 보는 게 목적입니다.**

### 과제 3 — 가장 가까운 장애물
라이다 데이터에서 가장 가까운 장애물의 **거리와 방향(도)** 을 1초마다 출력하는 노드를 만드세요.

### 과제 4 — 기록과 재생
```bash
ros2 bag record /scan /odom /tf /tf_static /cmd_vel -o tb3_run
```
로 주행을 기록하고, Gazebo를 끈 상태에서 재생하며 RViz2로 보세요.
**시뮬레이터 없이 데이터만으로 알고리즘을 테스트하는 방법**입니다.

> 재생 시에는 `use_sim_time`을 맞춰야 합니다:
> `ros2 bag play tb3_run --clock` 그리고 RViz2는 `--ros-args -p use_sim_time:=true`

---

## 확인 문제

1. `/scan`을 구독했는데 콜백이 안 불린다. 노드도 떠 있고 `ros2 topic hz /scan`은 잘 나온다. 원인은?
2. `min(scan.ranges)`로 최근접 거리를 구했더니 이상한 값이 나온다. 왜?
3. teleop을 켰는데 로봇이 안 움직인다. 확인할 것은?
4. TurtleBot3 실습 시 부하를 줄이는 권장 설정 두 가지는?
5. 정사각형 주행을 반복하면 출발점에서 점점 멀어진다. 이 현상의 이름과 해결 방향은?

<details>
<summary>정답</summary>

1. QoS 불일치. 센서 토픽은 `BEST_EFFORT`로 발행되므로 `qos_profile_sensor_data`를 써야 한다.
2. `ranges`에 `inf`(범위 밖)와 `0`/`nan`이 섞여 있다. `math.isfinite()`로 걸러야 한다.
3. (1) teleop 터미널에 포커스가 있는지, (2) `TURTLEBOT3_MODEL`이 설정됐는지, (3) `ros2 topic echo /cmd_vel`로 명령이 실제 나가는지. `teleop_twist_keyboard`는 `i` 가 전진이다 — `w` 를 누르면 속도만 올라가고 안 움직인다.
4. (1) `burger` 모델 사용, (2) Gazebo 를 헤드리스로 돌리고 RViz2 로 시각화. 단 Lyrical 의 `turtlebot3_world.launch.py` 는 `gui` 인자가 없어 `gui:=false` 가 듣지 않는다. 2절의 조합 방식을 써야 한다.
5. **오도메트리 누적 오차(odometry drift).** 바퀴 미끄러짐 등이 쌓인다. 라이다로 외부 기준을 잡아 보정하는 것이 SLAM/AMCL이며, 다음 장의 주제다.

</details>

---

이전: [04. Gazebo 시뮬레이션](04-Gazebo-시뮬레이션.md) · 다음: [06. SLAM 지도 작성](06-SLAM-지도작성.md)
