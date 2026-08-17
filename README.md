# ROS 2 학습 환경 (WSL2 + Gazebo 시뮬레이터)

실제 로봇 하드웨어 없이 **시뮬레이터만으로** ROS 2를 처음부터 실습할 수 있는 환경입니다.

---

## 1. 환경 구성

| 항목 | 내용 |
|---|---|
| 호스트 | Windows 11 (build 26100) |
| 리눅스 | WSL2 · Ubuntu 24.04 LTS (`Ubuntu-24.04`) |
| ROS 2 | **Jazzy Jalisco** (LTS, 2029년 5월까지 지원) |
| 시뮬레이터 | **Gazebo Harmonic** (`gz sim`) |
| 로봇 모델 | TurtleBot3 (burger / waffle / waffle_pi) |
| 자율주행 | Nav2 + SLAM Toolbox + Cartographer |
| GUI | WSLg (별도 X 서버 설치 불필요) |

기존 `Ubuntu-20.04` 배포판은 **건드리지 않았습니다.** 그대로 남아 있습니다.

### 왜 Jazzy인가?

2026년 8월 현재 최신은 Lyrical Luth(2026년 5월, Ubuntu 26.04)지만, 학습용으로는 Jazzy가 낫습니다:

- 나온 지 2년 넘어 **튜토리얼·교재·StackOverflow 답변이 압도적으로 많음**
- TurtleBot3 / Nav2 / SLAM Toolbox 등 서드파티 패키지가 전부 안정화됨
- LTS라 **2029년 5월까지** 지원 — 공부 끝낼 때까지 충분

Lyrical은 나온 지 3개월이라 주변 패키지가 아직 따라오는 중이라, 입문자가 쓰면 "튜토리얼대로 했는데 안 되는" 상황을 자주 만납니다.

---

## 2. 파일이 어디에 있나

가장 헷갈리기 쉬운 부분이라 먼저 짚고 갑니다.

```
C:\Work\ROS2\              ← git 저장소. 여기가 전부입니다
├── README.md
├── docs/                  커리큘럼
├── scripts/               Windows 런처 (.bat)
├── setup/                 새 PC 설치 스크립트
└── src/                   ★ 실습 패키지 소스 — 여기만 직접 편집

~/ros2_ws/                 ← WSL 안. 빌드 전용 (git 대상 아님)
├── src -> /mnt/c/Work/ROS2/src    (심볼릭 링크)
├── build/  install/  log/         (자동 생성, 언제든 지워도 됨)
└── maps/                          (SLAM 지도 저장 위치)
```

**소스는 Windows에, 빌드 산출물은 WSL에** 두는 구조입니다. 이유는 실측 때문입니다:

| 구성 | 클린 빌드 시간 |
|---|---|
| 소스도 빌드도 WSL 안 | 52초 |
| **소스는 `C:\`, 빌드는 WSL** ← 채택 | **57초** |
| 소스도 빌드도 `C:\` | 181초 |

`build/`, `install/`이 `/mnt/c`에 있으면 9p 파일시스템 위에서 수만 개의 작은 파일을 쓰느라 3배 이상 느려집니다. 반면 **소스만 `C:\`에 두는 건 사실상 공짜(+10%)** 입니다.

그래서 소스를 Windows 쪽에 둬서 얻는 이점을 그대로 챙깁니다:
- Windows용 Git 도구(GitHub Desktop, Fork 등)를 그대로 사용
- 아무 Windows 편집기로 바로 열기
- **`wsl --unregister`로 WSL을 날려도 코드는 안전**

VS Code를 쓴다면 **WSL 확장**을 설치하고 WSL 터미널에서 `code ~/ros2_ws`로 여는 것이 가장 편합니다 (심볼릭 링크를 따라가서 소스가 그대로 보입니다).

---

## 3. 시작하기

### 터미널 열기

```bat
scripts\ros2-shell.bat
```

또는 직접:

```bash
wsl -d Ubuntu-24.04
```

셸이 열리면 ROS 2 환경이 **자동으로 잡혀 있습니다** (`.bashrc`에서 source 처리됨).

### 잘 깔렸는지 확인

```bash
ros2 doctor --report | head -30
ros2 pkg list | wc -l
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

## 4. 커리큘럼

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
| 07 | [Navigation2](docs/07-Navigation2.md) | 자율주행, AMCL, 경로계획, 코스트맵 | 8시간 |
| 08 | [종합 프로젝트](docs/08-종합프로젝트.md) | 웨이포인트 순찰 로봇 직접 만들기 | 8시간 |
| 99 | [문제 해결](docs/99-문제해결.md) | 자주 터지는 것들 + 해결법 | 참고용 |
| — | [치트시트](docs/치트시트.md) | 명령어 모음. 옆에 띄워두고 보세요 | 참고용 |

---

## 5. 이 PC의 성능 (실측값)

이 컴퓨터는 **i5-7200U (2코어/4스레드) + Intel HD 620** 입니다.
그래픽은 현재 **GPU 가속 없이 소프트웨어 렌더링(`llvmpipe`)** 으로 동작합니다
(2020년판 Intel 드라이버가 WSLg의 WDDM 2.9+ 요구를 못 맞춤 — [원인과 개선법](docs/00-환경-정리.md#7-그래픽-성능--현재-상태와-개선법)).

**그런데 실제로 재보니 학습에는 전혀 문제가 없습니다:**

| 항목 | 실측 |
|---|---|
| **Gazebo 헤드리스 RTF** | **0.98 ~ 1.03 (완전 실시간)** |
| Gazebo GUI RTF | 기동 직후 0.07 → 안정화되며 회복 |
| RViz2 / rqt / rqt_graph | 정상 동작 |
| 라이다 발행 (`/scan`) | 4Hz 안정 |
| 워크스페이스 클린 빌드 | 52초 (5개 패키지) |

핵심은 **3D 렌더링만 느리고 물리 연산은 멀쩡하다**는 점입니다.
GPU가 없어도 CPU 2코어로 이 정도 월드의 물리·센서 시뮬레이션은 실시간으로 돌아갑니다.

### 그래서 이렇게 씁니다

**Gazebo는 화면 없이(`gui:=false`) 돌리고, 시각화는 RViz2로 봅니다.**
센서·물리는 100% 동일하게 동작하고 3D 렌더링 부하만 사라집니다.

```bash
# SLAM / Nav2 실습은 이 방식으로
ros2 launch turtlebot3_gazebo turtlebot3_world.launch.py gui:=false
rviz2   # 다른 터미널에서
```

이미 반영된 것들:

1. **헤드리스 우선** — `scripts\*.bat` 런처와 커리큘럼이 전부 이 방식 기준입니다. `gzsim-headless` 단축 명령도 있습니다.
2. **`burger` 모델 기본값** — waffle(카메라 포함)보다 가볍습니다. 카메라 실습 때만 바꾸세요.
3. **센서 주기 하향** — 직접 만든 로봇의 라이다는 5Hz로 설정했습니다 (학습엔 충분).
4. **빌드 워커 2개 제한** — `rosbuild`가 메모리 부족으로 죽지 않도록.

Gazebo GUI를 켜는 건 월드 구조를 눈으로 확인할 때만 잠깐 쓰세요.
**느린 것이지 고장난 게 아닙니다.** 자세한 대처는 [99-문제해결](docs/99-문제해결.md)에 있습니다.

---

## 6. 자주 쓰는 명령 모음

환경에 등록해 둔 단축 명령입니다:

| 명령 | 하는 일 |
|---|---|
| `rosbuild` | `~/ros2_ws` 빌드 (메모리 안전 옵션 적용) |
| `rossrc` | 워크스페이스 다시 source |
| `roscd` | `~/ros2_ws`로 이동 |
| `tb3` | TurtleBot3 모델 전환 (`tb3 burger` / `tb3 waffle`) |
| `gzsim-headless` | Gazebo를 GUI 없이 실행 |

---

## 7. 다른 PC에서 이어서 하기 (GitHub)

### 무엇을 올리고 무엇을 안 올리나

"워크스페이스까지 올릴까, 설정 방법만 올릴까"는 사실 **양자택일이 아닙니다.**
실제 크기를 재보면 답이 나옵니다:

| 대상 | 크기 | git에 올리나 |
|---|---|---|
| `src/` 실습 소스 (40개 파일) | **240KB** | **올린다** — 부담이 전혀 없음 |
| `docs/`, `scripts/`, `setup/` | 수백 KB | **올린다** |
| `build/` `install/` `log/` | 22MB | 안 올림 — 재빌드하면 생김 |
| `/opt/ros/jazzy` (ROS 2 본체) | 841MB | **못 올림** |
| Gazebo 등 시스템 패키지 포함 전체 | **7.1GB** | **못 올림** |

**핵심:** 무거운 건 ROS 2와 Gazebo 본체(7GB+)인데, 이건 애초에 git으로 옮길 수 있는 물건이 아닙니다. apt로 설치해야 합니다. 반면 정작 아까운 내 코드는 240KB밖에 안 됩니다.

그래서 정답은 **소스는 전부 올리고, 무거운 건 설치 스크립트로 재현**입니다.
그 스크립트가 [`setup/install.sh`](setup/install.sh)입니다.

### 처음 올리기

```bash
cd C:\Work\ROS2
git init -b main
git add -A
git commit -m "ROS 2 학습 환경 초기 구성"
git remote add origin <저장소-URL>
git push -u origin main
```

### 다른 PC에서 받아서 시작

Windows라면 [`setup/WINDOWS-SETUP.md`](setup/WINDOWS-SETUP.md)의 1~3단계(WSL2 + Ubuntu 24.04 설치)를 먼저 하고:

```powershell
git clone <저장소-URL> C:\Work\ROS2
wsl -d Ubuntu-24.04
```
```bash
cd /mnt/c/Work/ROS2 && ./setup/install.sh
```

리눅스라면 바로:

```bash
git clone <저장소-URL> ~/ros2-study
cd ~/ros2-study && ./setup/install.sh
```

`install.sh`가 apt 저장소 등록 → 패키지 설치 → `.bashrc` 설정 → 워크스페이스 연결 → 빌드까지 전부 합니다. 약 25분 걸립니다. 여러 번 실행해도 안전합니다.

### 줄바꿈 주의 (Windows ↔ Linux)

`.gitattributes`에 `*.sh`, `*.py` 등을 **LF 고정**으로 지정해 두었습니다.
이게 없으면 Windows에서 체크아웃할 때 CRLF로 바뀌어 WSL에서 이런 오류가 납니다:

```
bad interpreter: /usr/bin/env bash^M: no such file or directory
```

### 지도(map) 파일은?

`.pgm` + `.yaml` 한 쌍이 보통 수십~수백 KB라 **올려도 됩니다.**
`~/ros2_ws/maps/`는 git 대상이 아니므로, 보관하고 싶은 지도는 저장소 안으로 옮기세요:

```bash
mkdir -p $ROS2_STUDY_REPO/maps
cp ~/ros2_ws/maps/my_map.* $ROS2_STUDY_REPO/maps/
```

단 **rosbag 기록(`rosbag2_*/`)은 수백 MB~GB라 `.gitignore`에 넣어 두었습니다.**

---

## 8. 참고 링크

- [ROS 2 Jazzy 공식 문서](https://docs.ros.org/en/jazzy/)
- [Gazebo Harmonic 문서](https://gazebosim.org/docs/harmonic/)
- [Nav2 문서](https://docs.nav2.org/)
- [TurtleBot3 e-Manual](https://emanual.robotis.com/docs/en/platform/turtlebot3/overview/)
