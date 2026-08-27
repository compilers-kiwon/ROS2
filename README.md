# ROS 2 학습 환경 (WSL2 + Gazebo 시뮬레이터)

실제 로봇 하드웨어 없이 **시뮬레이터만으로** ROS 2를 처음부터 실습할 수 있는 환경입니다.

> **이 브랜치는 `lyrical` 입니다.** Ubuntu 26.04 + ROS 2 Lyrical 기준입니다.
> Ubuntu 24.04 + Jazzy 구성은 `main` 브랜치에 그대로 남아 있습니다.

---

## 1. 환경 구성

| 항목 | 내용 |
|---|---|
| 리눅스 | WSL2 · Ubuntu 26.04 LTS (`Ubuntu-26.04`, codename `resolute`) |
| ROS 2 | **Lyrical Luth** (Ubuntu 26.04 대상) |
| 시뮬레이터 | **Gazebo Jetty** — `gz sim` 10.5.0 (`ros-lyrical-gz-sim-vendor` 제공) |
| 로봇 모델 | TurtleBot3 (`turtlebot3_gazebo`) |
| SLAM | SLAM Toolbox |
| 자율주행 | Nav2 — **구성요소만 설치됨. 아래 3절 참고** |
| GUI | WSLg (별도 X 서버 설치 불필요) |

작업은 **전부 WSL 안에서** 합니다. Windows 쪽에 두는 파일도, 실행하는 런처도 없습니다.

### 왜 Lyrical인가

선택이라기보다 **Ubuntu 26.04에서 쓸 수 있는 유일한 ROS 2**입니다.

ROS 2는 릴리스마다 Tier 1 플랫폼이 하나로 고정됩니다. Jazzy는 Ubuntu 24.04(`noble`) 전용이라 `packages.ros.org`에 26.04(`resolute`)용 suite 자체가 없습니다. `apt install ros-jazzy-desktop`이 아예 성립하지 않습니다.

대신 치르는 값이 있습니다. Lyrical은 2026년 5월에 나와 아직 릴리스가 진행 중이고, 패키지가 **2,563개**로 Jazzy(3,373개)보다 적습니다. 그 차이가 커리큘럼 07·08편에 걸립니다.

---

## 2. 파일이 어디에 있나

```
~/Github/ROS2/             ← git 저장소. 소스는 여기가 전부입니다
├── README.md
├── docs/                  커리큘럼
├── setup/                 설치 스크립트
└── src/                   ★ 실습 패키지 소스 — 여기만 직접 편집

~/ros2_ws/                 ← 빌드 전용 (git 대상 아님)
├── src -> ~/Github/ROS2/src       (심볼릭 링크)
├── build/  install/  log/         (자동 생성, 언제든 지워도 됨)
└── maps/                          (SLAM 지도 저장 위치)
```

`~/ros2_ws/src/...`와 `~/Github/ROS2/src/...`는 **같은 파일**입니다. 어느 쪽으로 열어도 됩니다.

### 왜 전부 WSL 안에 두나

`/mnt/c`(Windows 드라이브)는 9p 프로토콜로 마운트되는데, **작은 파일을 많이 다루면 극단적으로 느려집니다.** 이 PC에서 실측한 값입니다:

| 작업 | ext4 (WSL 내부) | 9p (`/mnt/c`) |
|---|---|---|
| 작은 파일 600개 쓰기 | 0.01초 | 0.77초 |
| 600개 읽기 | 0.01초 | 1.12초 |
| `stat` 순회 | 0.03초 | 0.34초 |
| 200MB 순차 쓰기 | 0.10초 | 0.52초 |

큰 파일 하나는 5배로 끝나지만 **작은 파일은 100배 가까이 벌어집니다.** colcon 빌드가 정확히 후자의 작업이라, `build/`·`install/`을 `/mnt/c`에 두면 빌드가 3배 이상 걸립니다.

전부 WSL 안에 두면 이 문제가 사라지고, 덤으로 **CRLF 줄바꿈 사고와 파일 권한 문제도 원천 소멸**합니다.

대신 지켜야 할 것이 하나 있습니다 — **`wsl --unregister`를 하면 코드가 사라집니다.** 커밋하고 푸시하는 습관을 들이세요. git 밖에 있는 것(SLAM 지도, rosbag 기록, 실험용 스크래치)은 복구되지 않습니다.

VS Code를 쓴다면 **WSL 확장**을 설치하고 WSL 터미널에서 `code ~/ros2_ws`로 여는 것이 가장 편합니다.

---

## 3. 지금 어디까지 되나 (중요)

**00~06편은 그대로 진행할 수 있습니다. 07·08편은 아직 막혀 있습니다.**

Nav2는 알고리즘 패키지 35개가 전부 설치됩니다 — AMCL, planner, controller, BT navigator, costmap, waypoint follower 다 있습니다. **없는 것은 그걸 띄우는 launch와 파라미터입니다:**

| 없는 패키지 | 무엇이 막히나 |
|---|---|
| `nav2-bringup` | Nav2 전체를 띄우는 표준 launch + params YAML |
| `turtlebot3-navigation2` | TurtleBot3용 Nav2 설정 |
| `turtlebot3-cartographer` | 06편의 Cartographer 비교 실습(선택 항목) |
| `turtlebot3` (메타패키지) | `turtlebot3_teleop` 등. `teleop_twist_keyboard`로 대체 가능 |

`turtlebot3_gazebo`는 `turtlebot3_description`에 의존하지 않는 자기완결형이라 **정상 설치되고, 05·06편은 영향받지 않습니다.**

이 패키지들은 "안 나올 것"이 아니라 **"아직 안 나온 것"** 으로 보입니다. Lyrical 릴리스가 진행 중이고(2026년 8월 중순에도 갱신됨), Nav2는 36개 중 35개가 이미 올라와 있습니다. 확인은 이렇게 합니다:

```bash
apt-cache policy ros-lyrical-nav2-bringup
```

버전이 잡히면 07편을 진행할 수 있습니다.

---

## 4. 설치

```bash
git clone <저장소-URL> ~/Github/ROS2
cd ~/Github/ROS2 && git switch lyrical
./setup/install.sh
```

`install.sh`가 apt 저장소 등록 → 패키지 설치 → `.bashrc` 설정 → 워크스페이스 연결 → 빌드까지 전부 합니다. 약 25분 걸리고, 여러 번 실행해도 안전합니다.

> Gazebo는 OSRF 저장소를 쓰지 않습니다. 26.04용 `gz-harmonic`이 거기에 없고,
> `ros-lyrical-gz-sim-vendor`가 시뮬레이터를 통째로 제공하기 때문입니다.
> 그래서 등록하는 apt 저장소가 ROS 하나뿐입니다.

---

## 5. 시작하기

설치가 끝나면 새 터미널을 열거나 `source ~/.bashrc`를 실행하세요. ROS 2 환경이 자동으로 잡힙니다.

### 잘 깔렸는지 확인

```bash
ros2 doctor --report | head -30
ros2 pkg list | wc -l
gz sim --versions
```

### 첫 실습 — 5분

터미널 3개를 띄워서:

```bash
# 터미널 1
ros2 run turtlesim turtlesim_node

# 터미널 2
ros2 run turtlesim turtle_teleop_key

# 터미널 3
rqt_graph
```

방향키로 거북이가 움직이면 성공입니다.

---

## 6. 커리큘럼

순서대로 따라가세요. 각 문서는 **개념 → 실습 → 확인 문제** 구조입니다.

| # | 문서 | 내용 | 예상 시간 |
|---|---|---|---|
| 00 | [환경 정리](docs/00-환경-정리.md) | WSL/ROS2 구조, 환경변수, 문제 없이 시작하기 | 1시간 |
| 01 | [ROS 2 핵심 개념](docs/01-ROS2-핵심개념.md) | 노드·토픽·서비스·액션·파라미터, CLI 완전 정복 | 4시간 |
| 02 | [내 노드 만들기](docs/02-내-노드-만들기.md) | Python/C++ 패키지, pub/sub, 커스텀 msg, launch | 8시간 |
| 03 | [TF와 로봇 모델](docs/03-TF와-로봇모델.md) | TF2 좌표변환, URDF/Xacro, RViz2 | 6시간 |
| 04 | [Gazebo 시뮬레이션](docs/04-Gazebo-시뮬레이션.md) | gz sim, SDF 월드, ros_gz_bridge, 센서 | 8시간 |
| 05 | [TurtleBot3 실습](docs/05-TurtleBot3-실습.md) | 완성된 로봇으로 주행·센서 다루기 | 4시간 |
| 06 | [SLAM 지도 작성](docs/06-SLAM-지도작성.md) | slam_toolbox로 지도 만들고 저장 | 4시간 |
| 07 | [Navigation2](docs/07-Navigation2.md) | 자율주행, AMCL, 경로계획, 코스트맵 | **보류** (3절 참고) |
| 08 | [종합 프로젝트](docs/08-종합프로젝트.md) | 웨이포인트 순찰 로봇 직접 만들기 | **보류** (07 필요) |
| 99 | [문제 해결](docs/99-문제해결.md) | 자주 터지는 것들 + 해결법 | 참고용 |
| — | [치트시트](docs/치트시트.md) | 명령어 모음. 옆에 띄워두고 보세요 | 참고용 |

지금 진행 가능한 분량은 **00~06편, 약 35시간**입니다.

---

## 7. 이 PC 사양

| 항목 | 값 |
|---|---|
| CPU | Intel Core i7-14700K (14코어 / 28스레드) |
| RAM | 31GB (swap 8GB) |
| 디스크 | ext4 여유 870GB |
| 커널 | 6.18 (WSL2) |
| GUI | WSLg — `DISPLAY=:0`, `WAYLAND_DISPLAY=wayland-0` |
| **렌더러** | **`llvmpipe` — CPU 소프트웨어 렌더링 (실측)** |

`/dev/dxg`와 `libd3d12.so`가 다 있는데도 **GPU 가속이 걸리지 않습니다.** 실측 결과입니다:

```
$ glxinfo -B | grep 'OpenGL renderer'
OpenGL renderer string: llvmpipe (LLVM 21.1.8, 256 bits)
```

CPU 가 강력해도 **3D 렌더링은 소프트웨어로 처리**된다는 뜻입니다. 물리 연산과는 무관합니다.

그래서 **Gazebo를 헤드리스로 돌리고 RViz2로 시각화**하세요. 센서·물리는 100% 동일하게 동작하고 3D 렌더링 부하만 사라집니다.

저장소의 `my_robot_sim` 은 `gui:=false` 를 지원합니다:

```bash
ros2 launch my_robot_sim spawn_robot.launch.py gui:=false
```

TurtleBot3 쪽은 Lyrical 의 launch 에 `gui` 인자가 없어 조합이 조금 다릅니다 —
[05장 2절](docs/05-TurtleBot3-실습.md#헤드리스로-돌리기-)을 보세요.

### 실측 성능

RTF(Real Time Factor)는 시뮬레이션이 실제 시간을 얼마나 따라가는지입니다. `1.00`이 실시간입니다.

| 구성 | RTF | 비고 |
|---|---|---|
| `practice.sdf` 헤드리스 (로봇 없음) | **1.000** | 물리만 |
| `my_robot_sim` 헤드리스 (로봇+라이다+IMU+브리지) | **1.000** (0.995~1.001) | 학습 표준 구성 |
| `turtlebot3_world` 헤드리스 | **1.000** (0.999~1.001) | |
| `my_robot_sim` **GUI** | **0.80** (0.39~1.12) | 심하게 출렁임 |

| 항목 | 실측 |
|---|---|
| 워크스페이스 클린 빌드 | **6.8초** (5개 패키지, 워커 15개) |
| 라이다 `/scan` | 5.0Hz (설정값대로) |
| 오도메트리 `/odom` | 29.4Hz |
| IMU `/imu` | 30.3Hz |
| turtlesim `/turtle1/pose` | 62.5Hz |

**핵심은 헤드리스와 GUI의 차이입니다.** 헤드리스는 어떤 구성에서도 RTF가 1.000으로 붙어 있는데, GUI를 켜면 0.80으로 떨어지고 0.39까지 출렁입니다. CPU 점유를 보면 이유가 분명합니다:

```
gz-sim-gui-client   1142%     ← 소프트웨어 렌더링. 약 11코어
gz-sim-main           56%     ← 물리 엔진. 0.6코어면 충분
```

**물리 연산은 코어 하나로도 남는데, 3D 렌더링이 11코어를 먹습니다.** 14코어 CPU라 그나마 버티는 것이고, `llvmpipe`인 한 GUI는 언제나 이 비용을 치릅니다.

> 그래서 커리큘럼의 헤드리스 우선 전략은 이 PC에서도 **여전히 유효합니다.**
> 반면 `burger` 모델 기본값이나 라이다 5Hz 하향 같은 **CPU 부담 대응은
> 이 사양에서 굳이 필요하지 않습니다** — 물리는 애초에 여유롭습니다.

---

## 8. 자주 쓰는 명령 모음

환경에 등록해 둔 단축 명령입니다:

| 명령 | 하는 일 |
|---|---|
| `rosbuild` | `~/ros2_ws` 빌드 |
| `rossrc` | 워크스페이스 다시 source |
| `roscd` | `~/ros2_ws`로 이동 |
| `rosrepo` | 이 저장소로 이동 |
| `tb3` | TurtleBot3 모델 전환 (`tb3 burger` / `tb3 waffle`) |
| `gzsim-headless` | Gazebo를 GUI 없이 실행 |

---

## 9. 다른 PC에서 이어서 하기 (GitHub)

### 무엇을 올리고 무엇을 안 올리나

무거운 건 ROS 2와 Gazebo 본체인데 이건 애초에 git으로 옮길 물건이 아닙니다. apt로 설치해야 합니다. 반면 정작 아까운 내 코드는 얼마 안 됩니다.

| 대상 | 크기 | git에 올리나 |
|---|---|---|
| `src/` 실습 소스 (35개 파일) | **216KB** | **올린다** — 부담이 전혀 없음 |
| `docs/`, `setup/` | 수백 KB | **올린다** |
| `build/` `install/` `log/` | 수십 MB | 안 올림 — 재빌드하면 생김 |
| `/opt/ros/lyrical` + Gazebo 등 | GB 단위 | **못 올림** — `install.sh`로 재현 |

그래서 정답은 **소스는 전부 올리고, 무거운 건 설치 스크립트로 재현**입니다.
그 스크립트가 [`setup/install.sh`](setup/install.sh)입니다.

### 지도(map) 파일은?

`.pgm` + `.yaml` 한 쌍이 보통 수십~수백 KB라 **올려도 됩니다.**
`~/ros2_ws/maps/`는 git 대상이 아니므로, 보관하고 싶은 지도는 저장소 안으로 옮기세요:

```bash
mkdir -p $ROS2_STUDY_REPO/maps
cp ~/ros2_ws/maps/my_map.* $ROS2_STUDY_REPO/maps/
```

단 **rosbag 기록(`rosbag2_*/`)은 수백 MB~GB라 `.gitignore`에 넣어 두었습니다.**

---

## 10. 참고 링크

- [ROS 2 Lyrical 공식 문서](https://docs.ros.org/en/lyrical/)
- [Gazebo 문서](https://gazebosim.org/docs/)
- [Nav2 문서](https://docs.nav2.org/)
- [TurtleBot3 e-Manual](https://emanual.robotis.com/docs/en/platform/turtlebot3/overview/)

> **검색 요령:** 자료가 대부분 Jazzy/Humble 기준입니다. 개념과 API는 거의 그대로
> 통하지만 패키지 이름과 launch 인자가 다를 수 있습니다. 막히면
> [99. 문제 해결](docs/99-문제해결.md)의 "검색 요령" 절을 보세요.
