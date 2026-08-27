#!/usr/bin/env bash
#
# ROS 2 학습 환경 설치 스크립트 (Ubuntu 26.04 / WSL2 또는 네이티브)
#
#   git clone <repo> ~/ros2-study
#   cd <repo> && ./setup/install.sh
#
# 하는 일:
#   1) ROS 2 Lyrical apt 저장소 등록
#   2) 필요한 패키지 전부 설치 (약 25분, 약 8GB)
#   3) ~/.bashrc 에 환경 설정 추가
#   4) ~/ros2_ws 생성 후 src 를 이 저장소로 연결
#   5) colcon 빌드
#
# 여러 번 실행해도 안전합니다 (idempotent).
#
# ── Jazzy 판(main 브랜치)과 다른 점 ──────────────────────────────
#  * ROS 2 Lyrical Luth (Ubuntu 26.04 대상). Jazzy 는 24.04 전용이라 여기선 못 씁니다.
#  * Gazebo 를 OSRF 저장소에서 받지 않습니다. 26.04(resolute)용 gz-harmonic 이
#    아예 없고, 대신 ros-lyrical-gz-sim-vendor 가 시뮬레이터를 통째로 제공합니다.
#    그래서 apt 저장소가 ROS 하나로 줄었습니다.
#  * navigation2 / nav2-bringup 메타패키지가 Lyrical 에 아직 없어서
#    Nav2 구성요소를 개별로 설치합니다. 자세한 영향은 맨 아래 안내를 보세요.
#  * turtlebot3 / turtlebot3-cartographer 도 아직 없습니다.
#    turtlebot3-gazebo 는 자기완결형이라 정상 설치되고 05·06 편은 그대로 됩니다.

set -eo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WS="$HOME/ros2_ws"
ROS_DISTRO_NAME=lyrical
LOG=/tmp/ros2-study-install.log

log()  { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m[!] %s\033[0m\n' "$*"; }
die()  { printf '\033[1;31m[X] %s\033[0m\n' "$*" >&2; exit 1; }

# --------------------------------------------------------------------------
log "환경 확인"
# --------------------------------------------------------------------------
[ -f /etc/os-release ] || die "/etc/os-release 없음. Ubuntu 가 아닙니다."
. /etc/os-release
echo "  배포판   : $PRETTY_NAME"
echo "  ROS 2    : $ROS_DISTRO_NAME"
echo "  저장소   : $REPO_DIR"
echo "  워크스페이스: $WS"

if [ "${VERSION_ID:-}" != "26.04" ]; then
  warn "Ubuntu 26.04 가 아닙니다 (현재 ${VERSION_ID:-?}). ROS 2 Lyrical 은 26.04 대상입니다."
  warn "24.04 라면 main 브랜치의 install.sh (Jazzy 판)를 쓰세요."
  read -rp "  그래도 계속할까요? [y/N] " a; [ "$a" = y ] || exit 1
fi

if grep -qi microsoft /proc/version 2>/dev/null; then
  echo "  WSL      : 예"
  IS_WSL=1
else
  echo "  WSL      : 아니오 (네이티브 리눅스)"
  IS_WSL=0
fi

# sudo 확인.
#   sudo -v 는 비밀번호가 필요한데 터미널이 없으면 "영원히" 멈춘다
#   (SIGTERM 도 무시해서 timeout 으로도 안 죽는다). 그래서 -n 으로 먼저 본다.
if ! sudo -n true 2>/dev/null; then
  if [ -t 0 ]; then
    sudo -v || die "sudo 권한이 필요합니다."
  else
    die "sudo 비밀번호가 필요합니다. 이 스크립트를 터미널에서 직접 실행하세요."
  fi
fi

# 설치가 15분 넘게 걸리므로 sudo 자격을 계속 갱신해 둔다
( while sleep 60; do sudo -n true 2>/dev/null || exit; kill -0 "$$" 2>/dev/null || exit; done ) &
SUDO_KEEPALIVE=$!
trap 'kill "$SUDO_KEEPALIVE" 2>/dev/null || true' EXIT

# --------------------------------------------------------------------------
log "1/5  apt 저장소 등록"
# --------------------------------------------------------------------------
export DEBIAN_FRONTEND=noninteractive

sudo apt-get update -qq
sudo apt-get install -y -qq \
  locales curl gnupg ca-certificates software-properties-common apt-transport-https \
  >/dev/null

sudo locale-gen en_US en_US.UTF-8 >/dev/null 2>&1
sudo update-locale LC_ALL=en_US.UTF-8 LANG=en_US.UTF-8
sudo add-apt-repository -y universe >/dev/null 2>&1

# ROS 2 아카이브 키.
# 공식 문서는 raw.githubusercontent.com 에서 받으라고 하지만 rate limit(429)에
# 걸리는 경우가 잦아서, 실패하면 Ubuntu 키서버로 넘어간다.
ROS_KEYRING=/usr/share/keyrings/ros-archive-keyring.gpg
ROS_KEY_ID=C1CF6E31E6BADE8868B172B4F42ED6FBAB17C654
if [ ! -s "$ROS_KEYRING" ]; then
  echo "  ROS 2 키 가져오는 중..."
  if curl -fsSL --max-time 30 https://raw.githubusercontent.com/ros/rosdistro/master/ros.key \
       | sudo gpg --dearmor -o "$ROS_KEYRING" 2>/dev/null && [ -s "$ROS_KEYRING" ]; then
    echo "    GitHub 에서 성공"
  else
    warn "  GitHub 실패 (rate limit 등). Ubuntu 키서버로 재시도."
    curl -fsSL --max-time 30 \
      "https://keyserver.ubuntu.com/pks/lookup?op=get&search=0x${ROS_KEY_ID}" \
      | sudo gpg --dearmor -o "$ROS_KEYRING"
    [ -s "$ROS_KEYRING" ] || die "ROS 2 키를 가져오지 못했습니다."
    echo "    키서버에서 성공"
  fi
  sudo chmod 0644 "$ROS_KEYRING"
fi

echo "deb [arch=$(dpkg --print-architecture) signed-by=$ROS_KEYRING] http://packages.ros.org/ros2/ubuntu $VERSION_CODENAME main" \
  | sudo tee /etc/apt/sources.list.d/ros2.list >/dev/null

# Gazebo(OSRF) 저장소는 등록하지 않는다.
#   26.04(resolute)용 gz-harmonic / gz-*-sim 패키지가 OSRF 쪽에 없고,
#   ros-${DISTRO}-gz-sim-vendor 가 시뮬레이터를 자기완결형으로 제공한다.
#   Jazzy 판을 먼저 돌렸던 머신이면 그때 만든 목록이 남아 있으므로 치운다.
if [ -f /etc/apt/sources.list.d/gazebo-stable.list ]; then
  warn "이전(Jazzy 판) Gazebo 저장소 목록을 제거합니다 — Lyrical 에서는 쓰지 않습니다."
  sudo rm -f /etc/apt/sources.list.d/gazebo-stable.list
fi

sudo apt-get update -qq

# --------------------------------------------------------------------------
log "2/5  패키지 설치 (오래 걸립니다. 로그: $LOG)"
# --------------------------------------------------------------------------
# Lyrical 에 아직 올라오지 않아 일부러 뺀 것들:
#   navigation2, nav2-bringup      → Nav2 구성요소를 아래에서 개별 설치
#   turtlebot3, turtlebot3-cartographer
#   gz-harmonic (OSRF)             → gz-sim-vendor 가 대체
PKGS=(
  ros-${ROS_DISTRO_NAME}-desktop
  ros-dev-tools
  ros-${ROS_DISTRO_NAME}-ros-gz
  ros-${ROS_DISTRO_NAME}-turtlebot3-msgs
  ros-${ROS_DISTRO_NAME}-turtlebot3-gazebo
  ros-${ROS_DISTRO_NAME}-slam-toolbox
  ros-${ROS_DISTRO_NAME}-teleop-twist-keyboard
  ros-${ROS_DISTRO_NAME}-joint-state-publisher-gui
  ros-${ROS_DISTRO_NAME}-xacro
  ros-${ROS_DISTRO_NAME}-rmw-cyclonedds-cpp
  # ── Nav2: 메타패키지가 없어 구성요소를 직접 나열한다 ──
  ros-${ROS_DISTRO_NAME}-nav2-amcl
  ros-${ROS_DISTRO_NAME}-nav2-bt-navigator
  ros-${ROS_DISTRO_NAME}-nav2-controller
  ros-${ROS_DISTRO_NAME}-nav2-planner
  ros-${ROS_DISTRO_NAME}-nav2-behaviors
  ros-${ROS_DISTRO_NAME}-nav2-lifecycle-manager
  ros-${ROS_DISTRO_NAME}-nav2-map-server
  ros-${ROS_DISTRO_NAME}-nav2-costmap-2d
  ros-${ROS_DISTRO_NAME}-nav2-waypoint-follower
  ros-${ROS_DISTRO_NAME}-nav2-velocity-smoother
  ros-${ROS_DISTRO_NAME}-nav2-collision-monitor
  ros-${ROS_DISTRO_NAME}-nav2-rviz-plugins
  ros-${ROS_DISTRO_NAME}-nav2-simple-commander
  python3-argcomplete
  mesa-utils
)

: > "$LOG"
FAILED=()
for p in "${PKGS[@]}"; do
  printf '  %-46s' "$p"
  if sudo apt-get install -y -q "$p" </dev/null >>"$LOG" 2>&1; then
    echo "OK"
  else
    echo "FAILED"
    FAILED+=("$p")
  fi
done

if [ ${#FAILED[@]} -gt 0 ]; then
  warn "설치 실패: ${FAILED[*]}"
  warn "$LOG 를 확인하세요."
fi

# --------------------------------------------------------------------------
log "3/5  ~/.bashrc 환경 설정"
# --------------------------------------------------------------------------
# 기존 블록을 지우고 새로 쓴다 (여러 번 실행해도 중복되지 않음)
sed -i '/# >>> ROS2 STUDY >>>/,/# <<< ROS2 STUDY <<</d' "$HOME/.bashrc" 2>/dev/null || true

cat >> "$HOME/.bashrc" <<BRC
# >>> ROS2 STUDY >>>
source /opt/ros/${ROS_DISTRO_NAME}/setup.bash
[ -f "\$HOME/ros2_ws/install/setup.bash" ] && source "\$HOME/ros2_ws/install/setup.bash"

export ROS2_STUDY_REPO="${REPO_DIR}"

# --- DDS / 탐색 범위 ---
export ROS_DOMAIN_ID=42
export ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST   # 이 PC 안에서만 통신
export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp     # WSL 에서 더 안정적

# --- 시뮬레이터 ---
export TURTLEBOT3_MODEL=burger
export GZ_SIM_RESOURCE_PATH="\$HOME/ros2_ws/src/my_robot_sim/models:\$HOME/ros2_ws/src/my_robot_sim/worlds\${GZ_SIM_RESOURCE_PATH:+:\$GZ_SIM_RESOURCE_PATH}"

# --- 단축 명령 ---
alias roscd='cd \$HOME/ros2_ws'
alias rosrepo='cd \$ROS2_STUDY_REPO'
alias rossrc='source \$HOME/ros2_ws/install/setup.bash && echo "workspace sourced"'
# 워커 수는 CPU 코어 수와 메모리 중 작은 쪽에 맞춘다.
# C++ 컴파일 잡 하나가 대략 2GB 를 쓰므로 코어만 보고 늘리면 OOM 으로 죽는다.
rosbuild() {
  local jobs mem_gb mem_jobs
  jobs=\$(nproc)
  mem_gb=\$(( \$(awk '/MemTotal/{print \$2}' /proc/meminfo) / 1024 / 1024 ))
  mem_jobs=\$(( mem_gb / 2 ))
  [ "\$mem_jobs" -lt 1 ] && mem_jobs=1
  [ "\$jobs" -gt "\$mem_jobs" ] && jobs=\$mem_jobs
  ( cd "\$HOME/ros2_ws" && colcon build --symlink-install --parallel-workers "\$jobs" \\
      --event-handlers console_cohesion+ "\$@" )
}
tb3() {
  case "\${1:-}" in
    burger|waffle|waffle_pi)
      export TURTLEBOT3_MODEL="\$1"
      sed -i "s/^export TURTLEBOT3_MODEL=.*/export TURTLEBOT3_MODEL=\$1/" "\$HOME/.bashrc"
      echo "TURTLEBOT3_MODEL=\$1" ;;
    *) echo "usage: tb3 {burger|waffle|waffle_pi}   (now: \$TURTLEBOT3_MODEL)" ;;
  esac
}
gzsim-headless() { gz sim -v4 -r -s "\$@"; }

[ -f /usr/share/colcon_argcomplete/hook/colcon-argcomplete.bash ] && \\
  source /usr/share/colcon_argcomplete/hook/colcon-argcomplete.bash
# <<< ROS2 STUDY <<<
BRC
echo "  완료"

# --------------------------------------------------------------------------
log "4/5  워크스페이스 연결"
# --------------------------------------------------------------------------
# build/install/log 는 반드시 리눅스 네이티브 파일시스템에 둔다.
# (Windows /mnt/c 에 두면 작은 파일 I/O 가 수십 배 느려져 빌드가 3배 이상 걸린다)
mkdir -p "$WS/maps"

if [ -e "$WS/src" ] && [ ! -L "$WS/src" ]; then
  warn "$WS/src 가 이미 실제 디렉터리로 존재합니다."
  warn "백업 후 링크로 교체합니다: $WS/src.bak.$$"
  mv "$WS/src" "$WS/src.bak.$$"
fi
rm -f "$WS/src"
ln -s "$REPO_DIR/src" "$WS/src"
echo "  $WS/src -> $REPO_DIR/src"

# --------------------------------------------------------------------------
log "5/5  빌드"
# --------------------------------------------------------------------------
# shellcheck disable=SC1090
source "/opt/ros/${ROS_DISTRO_NAME}/setup.bash"
cd "$WS"

# 워커 수: CPU 코어와 메모리 중 작은 쪽. 잡당 2GB 가정.
JOBS=$(nproc)
MEM_JOBS=$(( $(awk '/MemTotal/{print $2}' /proc/meminfo) / 1024 / 1024 / 2 ))
[ "$MEM_JOBS" -lt 1 ] && MEM_JOBS=1
[ "$JOBS" -gt "$MEM_JOBS" ] && JOBS=$MEM_JOBS
echo "  병렬 워커: $JOBS (코어 $(nproc)개, 메모리 기준 상한 ${MEM_JOBS})"

if colcon build --symlink-install --parallel-workers "$JOBS"; then
  echo
  log "설치 완료"
  echo "  새 터미널을 열거나  source ~/.bashrc  를 실행하세요."
  echo
  echo "  확인:"
  echo "    ros2 run demo_nodes_cpp talker"
  echo "    ros2 run study_py listener"
  echo "    gz sim --versions        # gz-sim-vendor 가 제공하는 Gazebo"
  echo
  echo "  커리큘럼: $REPO_DIR/docs/00-환경-정리.md 부터"
  echo
  warn "07·08 편(Nav2)은 아직 진행할 수 없습니다."
  warn "  Nav2 알고리즘은 전부 설치됐지만, 이를 띄우는 nav2-bringup 과"
  warn "  turtlebot3-navigation2 가 Lyrical 에 아직 릴리스되지 않았습니다."
  warn "  01~06 편은 그대로 진행하시면 됩니다. 확인:"
  warn "    apt-cache policy ros-${ROS_DISTRO_NAME}-nav2-bringup"
else
  die "빌드 실패. 위 오류를 확인하세요."
fi
