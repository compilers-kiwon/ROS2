# 04. Gazebo 시뮬레이션 — gz sim, SDF, 센서, 브리지

드디어 3D 물리 시뮬레이터입니다. 여기서부터 **하드웨어 없이 진짜 로봇 개발**이 가능해집니다.

---

## 0. 먼저 — 이름이 헷갈리는 문제

Gazebo는 역사가 복잡해서 **인터넷 자료의 절반이 지금은 안 맞습니다.** 정리하고 갑니다.

| 시기 | 이름 | 명령어 | 상태 |
|---|---|---|---|
| ~2022 | Gazebo Classic (11) | `gazebo`, `rosrun gazebo_ros` | **2025년 1월 EOL** |
| 2022~2023 | Ignition Gazebo | `ign gazebo` | 이름만 바뀜 |
| 2023~ | **Gazebo (신형)** | **`gz sim`** | ← **우리가 쓰는 것** |

신형 Gazebo 안에서도 릴리스마다 이름과 내부 버전이 다릅니다:

| 릴리스 | `gz sim` 버전 | 짝이 되는 ROS 2 |
|---|---|---|
| Harmonic | 8 | Jazzy |
| Ionic | 9 | Kilted |
| **Jetty** | **10** | **Lyrical ← 우리가 쓰는 것** |

확인은 이렇게 합니다:

```bash
gz sim --versions
```

> **이 환경에서 Gazebo는 OSRF 저장소가 아니라 `ros-lyrical-gz-sim-vendor` 가 제공합니다.**
> 그래서 `gz` 명령은 **ROS 2 를 source 한 뒤에야** `PATH` 에 잡힙니다.
> `command not found: gz` 가 뜨면 `source /opt/ros/lyrical/setup.bash` 부터 하세요.

> **검색할 때 요령:** `gazebo ros2` 로 검색하면 옛날 Classic 자료가 나옵니다.
> **`gz sim jetty`** 또는 **`ros_gz`** 로 검색하세요. Harmonic 기준 자료도 대부분
> 그대로 통합니다 — SDF 문법과 시스템 플러그인 이름이 거의 바뀌지 않았습니다.
> 자료에 `ign gazebo`나 `<gazebo>` 태그 안에 `libgazebo_ros_*.so`가 보이면 **옛날 자료입니다.**

---

## 1. 실행 모드 고르기 (중요)

Gazebo 3D GUI는 무겁습니다. **물리와 렌더링을 분리해서 생각하세요.**

### 세 가지 실행 모드

```bash
# (A) GUI 포함 — 처음 배울 때, 구조를 눈으로 봐야 할 때
gz sim -v4 -r shapes.sdf

# (B) 헤드리스 (서버만) — SLAM/Nav2 실습에 권장 ★
gz sim -v4 -r -s shapes.sdf
#   → 물리·센서는 100% 동일하게 동작. 화면만 없음
#   → 시각화는 RViz2로 (훨씬 가벼움)

# (C) GUI만 나중에 붙이기
gz sim -g
```

**핵심: `-s`(server) 와 `-g`(GUI)는 분리되어 있습니다.**
헤드리스로 돌리다가 필요할 때만 `gz sim -g`로 GUI를 붙일 수 있습니다.

단축 명령을 만들어 두었습니다:
```bash
gzsim-headless shapes.sdf     # = gz sim -v4 -r -s shapes.sdf
```

### 렌더링이 너무 느릴 때

먼저 GPU 가속이 걸려 있는지 봅니다:

```bash
glxinfo -B | grep 'OpenGL renderer'   # D3D12=가속됨 / llvmpipe=소프트웨어 렌더링
```

`llvmpipe` 라면 **헤드리스(`-s`)가 가장 확실한 해법**입니다.
구형 렌더링 엔진을 시도해 볼 수도 있습니다:

```bash
gz sim --render-engine ogre -r my_world.sdf
```

> 다만 OGRE 1 은 vendor 빌드에 포함되지 않았을 수 있습니다. 안 되면 헤드리스를 쓰세요.

### 성능 확인

GUI 하단 상태바의 **RTF (Real Time Factor)** 를 보세요.
- `1.00` = 실시간
- `0.30` = 실제보다 3배 느리게 진행

**RTF가 낮아도 시뮬레이션 결과는 정확합니다.** 그냥 느릴 뿐입니다.
SLAM/Nav2를 돌릴 때 `use_sim_time:=true`를 주면 모든 노드가 시뮬레이션 시계를 따라가므로 **결과에는 영향이 없습니다.**

---

## 2. gz sim 기본 조작

```bash
gz sim -v4 -r shapes.sdf
```

- `-v4` — 로그 상세도 (문제 생기면 필수)
- `-r` — 시작하자마자 물리 시뮬레이션 실행. **없으면 일시정지 상태로 뜹니다** (좌하단 ▶ 눌러야 시작)

### 내장 예제 월드

```bash
gz sim shapes.sdf              # 도형 3개
gz sim empty.sdf               # 빈 공간 + 바닥
gz sim visualize_lidar.sdf     # 라이다 시각화 예제
gz sim sensors_demo.sdf        # 각종 센서
gz sim diff_drive.sdf          # 차동구동 로봇
```

### GUI 조작

| 조작 | 방법 |
|---|---|
| 회전 | 좌클릭 드래그 |
| 이동 | 휠 클릭 드래그 (또는 Shift + 좌클릭) |
| 확대/축소 | 휠 스크롤 |
| 물체 정보 | 우클릭 → View |

우측 상단 **⋮ 메뉴**에서 플러그인을 추가할 수 있습니다 (Component Inspector, Topic Echo 등).

---

## 3. gz 명령줄 도구

Gazebo는 **ROS 2와 별개의 자체 통신 시스템**을 씁니다. 이걸 이해해야 브리지가 이해됩니다.

```bash
gz topic -l                          # Gazebo 토픽 목록
gz topic -e -t /clock                # 내용 보기
gz topic -i -t /world/shapes/clock   # 정보

gz service -l                        # 서비스 목록
gz model --list                      # 월드의 모델 목록
gz sdf -p my_world.sdf                # SDF 문법 검사 ★
```

> `gz sdf -p`로 **SDF 파일을 먼저 검증하세요.** 문법 오류면 Gazebo가 조용히 빈 월드를 띄웁니다.

---

## 4. SDF — 월드 만들기

URDF는 로봇을, **SDF는 월드 전체**(로봇 + 환경 + 조명 + 물리설정)를 기술합니다.

`my_world.sdf`:

```xml
<?xml version="1.0" ?>
<sdf version="1.9">
  <world name="my_world">

    <!-- 물리 엔진 -->
    <physics name="1ms" type="ignored">
      <max_step_size>0.001</max_step_size>
      <real_time_factor>1.0</real_time_factor>
    </physics>

    <!-- 필수 플러그인들 -->
    <plugin filename="gz-sim-physics-system"
            name="gz::sim::systems::Physics"/>
    <plugin filename="gz-sim-user-commands-system"
            name="gz::sim::systems::UserCommands"/>
    <plugin filename="gz-sim-scene-broadcaster-system"
            name="gz::sim::systems::SceneBroadcaster"/>
    <plugin filename="gz-sim-sensors-system"
            name="gz::sim::systems::Sensors">
      <render_engine>ogre2</render_engine>
    </plugin>

    <light type="directional" name="sun">
      <cast_shadows>true</cast_shadows>
      <pose>0 0 10 0 0 0</pose>
      <diffuse>0.8 0.8 0.8 1</diffuse>
      <direction>-0.5 0.1 -0.9</direction>
    </light>

    <!-- 바닥 -->
    <model name="ground_plane">
      <static>true</static>
      <link name="link">
        <collision name="collision">
          <geometry><plane><normal>0 0 1</normal></plane></geometry>
        </collision>
        <visual name="visual">
          <geometry><plane><normal>0 0 1</normal><size>50 50</size></plane></geometry>
          <material><ambient>0.8 0.8 0.8 1</ambient></material>
        </visual>
      </link>
    </model>

    <!-- 장애물 -->
    <model name="box1">
      <pose>2 0 0.5 0 0 0</pose>
      <link name="link">
        <inertial><mass>1.0</mass>
          <inertia><ixx>0.17</ixx><iyy>0.17</iyy><izz>0.17</izz>
                   <ixy>0</ixy><ixz>0</ixz><iyz>0</iyz></inertia>
        </inertial>
        <collision name="c"><geometry><box><size>1 1 1</size></box></geometry></collision>
        <visual name="v"><geometry><box><size>1 1 1</size></box></geometry>
          <material><ambient>0.8 0.2 0.2 1</ambient></material>
        </visual>
      </link>
    </model>

  </world>
</sdf>
```

> **플러그인을 빼먹으면 아무것도 안 움직입니다.**
> - `Physics` 없으면 → 중력도 충돌도 없음
> - `SceneBroadcaster` 없으면 → GUI에 아무것도 안 보임
> - `Sensors` 없으면 → 카메라/라이다가 데이터를 안 냄

```bash
gz sdf -p my_world.sdf      # 먼저 검증
gz sim -v4 -r my_world.sdf
```

---

## 5. 센서 붙이기

### 라이다 (2D)

```xml
<link name="laser_link">
  <sensor name="lidar" type="gpu_lidar">
    <topic>scan</topic>
    <update_rate>10</update_rate>
    <always_on>true</always_on>
    <visualize>true</visualize>
    <lidar>
      <scan>
        <horizontal>
          <samples>360</samples>
          <resolution>1</resolution>
          <min_angle>-3.14159</min_angle>
          <max_angle>3.14159</max_angle>
        </horizontal>
      </scan>
      <range>
        <min>0.12</min>
        <max>10.0</max>
        <resolution>0.01</resolution>
      </range>
    </lidar>
  </sensor>
</link>
```

> `update_rate`를 낮추면(예: 5) 부하가 크게 줄어듭니다. 학습용으로는 5~10Hz 로 충분합니다.
> 저장소의 `my_robot` 라이다도 5Hz 로 잡혀 있습니다.

### 카메라

```xml
<sensor name="camera" type="camera">
  <topic>camera</topic>
  <update_rate>10</update_rate>
  <camera>
    <horizontal_fov>1.047</horizontal_fov>
    <image><width>320</width><height>240</height></image>
    <clip><near>0.1</near><far>100</far></clip>
  </camera>
</sensor>
```

> **해상도를 올릴수록 급격히 무거워집니다.** 카메라는 브리지 대역폭까지 함께 먹습니다.
> 320x240 으로도 학습에는 전혀 지장 없습니다. GPU 가속이 안 걸린 환경이면 특히 그렇습니다.

### IMU

```xml
<sensor name="imu" type="imu">
  <topic>imu</topic>
  <update_rate>50</update_rate>
</sensor>
```

---

## 6. ros_gz_bridge — Gazebo와 ROS 2 연결

**가장 중요한 부분입니다.** Gazebo 토픽과 ROS 2 토픽은 서로 다른 세계라 다리를 놓아야 합니다.

### 문법

```
/토픽이름@ROS타입@GZ타입
```

가운데 기호가 방향을 결정합니다:

| 기호 | 방향 |
|---|---|
| `@` | 양방향 |
| `[` | Gazebo → ROS (센서 데이터) |
| `]` | ROS → Gazebo (제어 명령) |

### 예시

```bash
ros2 run ros_gz_bridge parameter_bridge \
  /clock@rosgraph_msgs/msg/Clock[gz.msgs.Clock \
  /scan@sensor_msgs/msg/LaserScan[gz.msgs.LaserScan \
  /cmd_vel@geometry_msgs/msg/Twist]gz.msgs.Twist \
  /odom@nav_msgs/msg/Odometry[gz.msgs.Odometry \
  /imu@sensor_msgs/msg/Imu[gz.msgs.IMU
```

> **`/clock` 브리지는 거의 항상 필요합니다.** 이게 있어야 ROS 2 노드들이
> `use_sim_time:=true`로 시뮬레이션 시계를 따라갈 수 있습니다. 빠뜨리면 TF가 전부 깨집니다.

### YAML로 관리하기 (권장)

`bridge.yaml`:
```yaml
- ros_topic_name: "/scan"
  gz_topic_name: "/scan"
  ros_type_name: "sensor_msgs/msg/LaserScan"
  gz_type_name: "gz.msgs.LaserScan"
  direction: GZ_TO_ROS

- ros_topic_name: "/cmd_vel"
  gz_topic_name: "/cmd_vel"
  ros_type_name: "geometry_msgs/msg/Twist"
  gz_type_name: "gz.msgs.Twist"
  direction: ROS_TO_GZ
```

```bash
ros2 run ros_gz_bridge parameter_bridge --ros-args -p config_file:=bridge.yaml
```

### 타입 대응표 (자주 쓰는 것)

| ROS 2 | Gazebo |
|---|---|
| `rosgraph_msgs/msg/Clock` | `gz.msgs.Clock` |
| `sensor_msgs/msg/LaserScan` | `gz.msgs.LaserScan` |
| `sensor_msgs/msg/Image` | `gz.msgs.Image` |
| `sensor_msgs/msg/Imu` | `gz.msgs.IMU` |
| `geometry_msgs/msg/Twist` | `gz.msgs.Twist` |
| `nav_msgs/msg/Odometry` | `gz.msgs.Odometry` |
| `tf2_msgs/msg/TFMessage` | `gz.msgs.Pose_V` |

> 카메라 이미지는 브리지가 무겁습니다. `ros_gz_image`의 `image_bridge`를 쓰면 더 효율적입니다.

---

## 7. 내 로봇을 Gazebo에 넣기

```bash
# 방법 1: URDF 토픽에서 스폰
ros2 run ros_gz_sim create -topic robot_description -name my_robot -z 0.1

# 방법 2: 파일에서 직접
ros2 run ros_gz_sim create -file my_robot.sdf -name my_robot -x 1 -y 2 -z 0.1
```

### 구동 플러그인 (차동구동)

URDF/SDF에 추가하면 `/cmd_vel`로 움직일 수 있습니다:

```xml
<gazebo>
  <plugin filename="gz-sim-diff-drive-system"
          name="gz::sim::systems::DiffDrive">
    <left_joint>left_wheel_joint</left_joint>
    <right_joint>right_wheel_joint</right_joint>
    <wheel_separation>0.3</wheel_separation>
    <wheel_radius>0.05</wheel_radius>
    <odom_publish_frequency>30</odom_publish_frequency>
    <topic>cmd_vel</topic>
    <odom_topic>odom</odom_topic>
    <frame_id>odom</frame_id>
    <child_frame_id>base_link</child_frame_id>
  </plugin>
</gazebo>
```

### 전체 실행 (launch로 묶는 게 정석)

```bash
ros2 launch my_robot_sim spawn_robot.launch.py
```

이 launch가 하는 일:
1. `gz sim` 실행
2. `robot_state_publisher` 실행 (URDF → TF)
3. `ros_gz_bridge` 실행
4. `create`로 로봇 스폰
5. RViz2 실행

---

## 8. 리소스 경로

모델/월드 파일을 찾는 경로입니다.

```bash
export GZ_SIM_RESOURCE_PATH=$HOME/ros2_ws/src/my_robot_sim/models:$GZ_SIM_RESOURCE_PATH
```

> 모델이 안 보이고 콘솔에 `Unable to find file` 이 뜨면 이 변수를 확인하세요.
> `.bashrc`에 워크스페이스 모델 경로를 미리 넣어 두었습니다.

---

## 실습 과제

### 과제 1 — 나만의 월드
장애물 5개(박스, 원기둥 섞어서)가 있는 월드를 만들고 `gz sdf -p`로 검증 후 실행하세요.

### 과제 2 — 로봇 주행
`my_robot_sim`의 로봇을 스폰하고 `teleop_twist_keyboard`로 운전하세요.

```bash
ros2 run teleop_twist_keyboard teleop_twist_keyboard
```

### 과제 3 — 라이다 확인
라이다를 붙이고 RViz2에서 `LaserScan`을 시각화하세요.
장애물 앞으로 가면 점들이 벽 모양으로 찍혀야 합니다.

> **안 보이면 QoS를 의심하세요.** RViz의 LaserScan 디스플레이에서
> `Reliability Policy`를 `Best Effort`로 바꿔보세요. ([02장 QoS 절](02-내-노드-만들기.md) 참고)

### 과제 4 — 헤드리스 비교
같은 월드를 GUI 모드와 `-s` 헤드리스 모드로 각각 돌리고,
`ros2 topic hz /scan`으로 센서 발행 주기를 비교해 보세요.
헤드리스가 얼마나 빠른지 체감할 수 있습니다.

---

## 확인 문제

1. 인터넷 예제에 `<plugin filename="libgazebo_ros_diff_drive.so">`가 있다. 우리 환경에서 쓸 수 있나?
2. Gazebo에서 라이다가 도는데 `ros2 topic list`에 `/scan`이 없다. 원인은?
3. `/clock` 브리지를 빠뜨리면 무슨 일이 생기나?
4. SLAM 실습을 할 때 권장하는 Gazebo 실행 방식은?
5. RTF가 0.3이면 시뮬레이션 결과가 부정확해지나?

<details>
<summary>정답</summary>

1. 없다. Gazebo Classic용 플러그인이다. 신형(Jetty 포함)에서는 `gz-sim-diff-drive-system`을 쓴다.
2. 브리지(`ros_gz_bridge`)를 안 띄웠다. Gazebo 토픽과 ROS 2 토픽은 별개의 시스템이다. `gz topic -l`에는 보일 것이다.
3. ROS 2 노드들이 시뮬레이션 시계를 못 받아서, `use_sim_time:=true`를 줘도 시간이 안 흐른다. TF 조회가 전부 실패하고 Nav2/SLAM이 동작하지 않는다.
4. `-s` 헤드리스로 물리만 돌리고, 시각화는 RViz2로 한다. 훨씬 가볍고 센서/물리 동작은 동일하다.
5. 아니다. 정확도는 그대로고 진행 속도만 느리다. `use_sim_time:=true`를 쓰면 모든 노드가 같은 시뮬레이션 시계를 보므로 결과에 영향이 없다.

</details>

---

이전: [03. TF와 로봇 모델](03-TF와-로봇모델.md) · 다음: [05. TurtleBot3 실습](05-TurtleBot3-실습.md)
