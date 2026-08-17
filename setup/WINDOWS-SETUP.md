# 새 Windows PC에서 처음부터 세팅하기

이 문서는 **WSL 안에서는 할 수 없는, Windows 쪽 준비 작업**만 다룹니다.
여기까지 끝내면 `setup/install.sh`가 나머지를 전부 처리합니다.

리눅스를 이미 쓰고 있다면 이 문서는 건너뛰고 [install.sh](install.sh)만 실행하세요.

---

## 0. 요구 사항

| 항목 | 최소 |
|---|---|
| Windows | 10 (build 19045+) 또는 11 |
| 디스크 여유 | **25GB** 이상 |
| RAM | 8GB (16GB 권장) |
| GPU 드라이버 | WDDM 2.9+ 이면 3D 가속됨 (아니어도 동작은 함) |

---

## 1. WSL2 + Ubuntu 24.04 설치

PowerShell을 **관리자 권한으로** 열고:

```powershell
wsl --install --no-distribution
```

재부팅이 필요하면 재부팅합니다. 그 다음:

```powershell
wsl --install -d Ubuntu-24.04
```

### `wsl --install -d`가 실패한다면

`Error: 0x801901ad` 또는 "목록 배포를 가져오지 못했습니다"가 뜨면
GitHub rate limit 때문입니다 (WSL이 배포판 목록을 GitHub에서 받아옵니다).

winget으로 우회하세요:

```powershell
winget install --id Canonical.Ubuntu.2404 --accept-package-agreements --accept-source-agreements
```

그 다음 배포판을 등록합니다. 계정을 대화식으로 만들려면:

```powershell
ubuntu2404.exe
```

또는 계정 생성 프롬프트 없이 등록한 뒤 직접 만들려면:

```powershell
ubuntu2404.exe install --root
```

```powershell
wsl -d Ubuntu-24.04 -u root -- bash -c "useradd -m -s /bin/bash <사용자명> && usermod -aG sudo,adm,dialout,plugdev <사용자명> && passwd <사용자명>"
```

그리고 기본 사용자를 지정합니다:

```powershell
wsl -d Ubuntu-24.04 -u root -- bash -c "printf '[boot]\nsystemd=true\n\n[user]\ndefault=<사용자명>\n' > /etc/wsl.conf"
wsl --terminate Ubuntu-24.04
```

---

## 2. 자원 제한 설정 (권장)

`C:\Users\<사용자>\.wslconfig` 파일을 만듭니다.
WSL2는 기본적으로 **호스트 RAM의 50%** 까지 씁니다. 명시해 두는 편이 안전합니다.

```ini
[wsl2]
memory=9GB
processors=4
swap=8GB

[experimental]
autoMemoryReclaim=gradual
sparseVhd=true
```

- `swap` — colcon 빌드가 메모리를 다 먹고 죽는 것(OOM Killed)을 막아줍니다
- `autoMemoryReclaim` — 안 쓰는 메모리를 Windows에 돌려줍니다
- `sparseVhd` — WSL 가상 디스크가 무한정 커지는 것을 억제합니다

RAM이 8GB인 PC라면 `memory=5GB` 정도로 낮추세요.

적용:

```powershell
wsl --shutdown
```

---

## 3. 저장소 클론

Windows 쪽(`C:\`)에 두는 것을 권장합니다. 이유는 [README](../README.md#2-파일이-어디에-있나) 참고.

```powershell
git clone <저장소-URL> C:\Work\ROS2
```

> 다른 경로에 클론해도 됩니다. `install.sh`가 자기 위치를 자동으로 찾습니다.

---

## 4. 설치 실행

```powershell
wsl -d Ubuntu-24.04
```

```bash
cd /mnt/c/Work/ROS2
./setup/install.sh
```

약 25분 걸립니다 (약 8GB 다운로드). 끝나면:

```bash
source ~/.bashrc
ros2 run turtlesim turtlesim_node
```

거북이 창이 뜨면 성공입니다.

---

## 5. GPU 가속 확인 (선택)

```bash
glxinfo -B | grep 'OpenGL renderer'
```

- **`D3D12 (...)`** → GPU 가속됨. 좋습니다.
- **`llvmpipe`** → CPU 소프트웨어 렌더링. 동작하지만 3D가 느립니다.

`llvmpipe`가 나오면 Windows에서 그래픽 드라이버를 최신으로 업데이트해 보세요.
WSLg의 D3D12 패스스루는 **WDDM 2.9 이상**을 요구합니다.

업데이트해도 안 되면 그대로 쓰셔도 됩니다.
Gazebo를 `gui:=false`(헤드리스)로 돌리고 RViz2로 보면 충분히 쾌적합니다.
자세한 내용은 [00-환경-정리](../docs/00-환경-정리.md#7-그래픽-성능--현재-상태와-개선법)를 보세요.

---

## 문제가 생기면

[99-문제해결](../docs/99-문제해결.md)을 먼저 확인하세요.

```bat
REM WSL 전체 재시작
wsl --shutdown

REM 배포판 목록/상태
wsl -l -v

REM 완전히 처음부터 (주의: WSL 안의 데이터가 지워집니다)
wsl --unregister Ubuntu-24.04
```

> `wsl --unregister`를 해도 **이 저장소(`C:\Work\ROS2`)의 소스 코드는 안전합니다.**
> 실습 코드가 Windows 쪽에 있고 WSL은 링크만 걸어 쓰기 때문입니다.
> 지워지는 것은 재생성 가능한 `build/`, `install/`과 시스템 패키지뿐입니다.
