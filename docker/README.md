# OrbbecSDK ROS2 Wrapper — Docker (ROS 2 Jazzy)

루트 `README.MD`에 적힌 설치·실행 절차를 그대로 재현하는 컨테이너 환경입니다.
호스트에는 아무것도 설치하지 않고, 모든 빌드와 실행이 컨테이너 안에서 이루어집니다.

## 구성

| 파일 | 역할 |
| --- | --- |
| `Dockerfile` | `ros:jazzy-ros-base` (Ubuntu 24.04) 기반. README의 apt 의존성 + rosdep + rviz2 + 빌드 도구 |
| `docker-compose.yml` | 디바이스/네트워크/GUI 연결, 소스 bind mount, 빌드 산출물 named volume |
| `entrypoint.sh` | ROS 2 환경 및 워크스페이스 오버레이 source |
| `build_ws.sh` | 컨테이너 안에서 `build_ws` 명령으로 사용 (README의 colcon build와 동일) |

주요 설계 결정:

- 소스 트리는 `..` → `/ros2_ws/src/OrbbecSDK_ROS2` 로 마운트되어 README가 가정하는 경로와 같습니다.
- `build/`, `install/`, `log/` 는 named volume이라 **호스트 소스 트리가 오염되지 않습니다.**
- `privileged: true` + `/dev` 마운트 → USB 카메라 hot-plug 접근.
- `network_mode: host` → 이더넷 모델(Gemini 335Le/435Le/338Le) 디스커버리와 DDS 통신.
- WSLg 소켓(`/tmp/.X11-unix`, `/mnt/wslg`) 마운트 → `rviz2`, `rqt` 실행 가능.

## 사용법

### 1. 이미지 빌드

```bash
docker compose -f docker/docker-compose.yml build
```

### 2. 컨테이너 기동

```bash
docker compose -f docker/docker-compose.yml up -d
```

### 3. 워크스페이스 빌드 (최초 1회 / 소스 변경 시)

```bash
docker compose -f docker/docker-compose.yml exec orbbec build_ws
```

`build_ws` 는 README의 아래 명령과 동일합니다.

```bash
colcon build --event-handlers console_direct+ --cmake-args -DCMAKE_BUILD_TYPE=Release
```

특정 패키지만 빌드하려면 colcon 인자를 그대로 넘길 수 있습니다.

```bash
docker compose -f docker/docker-compose.yml exec orbbec build_ws --packages-select orbbec_camera
```

### 4. 셸 접속 후 README 절차 실행

터미널 1 — 카메라 노드:

```bash
docker compose -f docker/docker-compose.yml exec orbbec bash
ros2 run orbbec_camera list_devices_node          # 카메라 연결 확인
ros2 launch orbbec_camera gemini_330_series.launch.py
```

터미널 2 — 시각화:

```bash
docker compose -f docker/docker-compose.yml exec orbbec bash
rviz2
```

터미널 3 — 토픽/서비스 확인:

```bash
docker compose -f docker/docker-compose.yml exec orbbec bash
ros2 topic list
ros2 topic echo /camera/depth/camera_info
ros2 service call /camera/get_sdk_version orbbec_camera_msgs/srv/GetString '{}'
```

셸 접속 시 ROS 2 환경과 워크스페이스 오버레이가 자동으로 source 되고,
`ros2` / `colcon` 자동완성도 활성화됩니다.

### 5. 정리

```bash
docker compose -f docker/docker-compose.yml down            # 컨테이너 종료
docker compose -f docker/docker-compose.yml down -v         # 빌드 산출물 volume까지 삭제
```

## USB 카메라 연결 (WSL2)

WSL2는 기본적으로 USB 장치가 보이지 않습니다. Windows 측에서 `usbipd-win` 으로 장치를
WSL에 붙여야 컨테이너에서도 `/dev/bus/usb` 를 통해 인식됩니다.

Windows PowerShell (관리자):

```powershell
winget install usbipd
usbipd list
usbipd bind   --busid <BUSID>
usbipd attach --wsl --busid <BUSID>
```

WSL 쪽에서 확인:

```bash
lsusb | grep -i orbbec        # 2bc5:xxxx 로 표시됨
```

연결 후에는 컨테이너 안에서도 바로 보입니다 (`/dev` 를 마운트했기 때문에 재기동 불필요).

```bash
docker compose -f docker/docker-compose.yml exec orbbec lsusb
```

## udev 규칙

컨테이너는 root + `privileged` 로 동작하므로 컨테이너 내부에서는 별도 udev 설정 없이
장치에 접근할 수 있습니다. 이미지에도 `99-obsensor-libusb.rules` 가 포함되어 있습니다.

다만 udev 데몬 자체는 호스트에서 동작하므로, 호스트(WSL 배포판)에서 비root 사용자로도
장치를 다루고 싶다면 호스트에서 한 번 규칙을 설치해 두는 편이 좋습니다.

```bash
sudo bash orbbec_camera/scripts/install_udev_rules.sh
sudo udevadm control --reload-rules && sudo udevadm trigger
```

## 참고 사항

- `LIBGL_ALWAYS_SOFTWARE=1` 이 기본값입니다. WSLg에서 컨테이너는 GPU 가속 GL을 쓰지
  못해 llvmpipe(소프트웨어 렌더링)로 동작하며, 이 설정이 rviz2를 가장 안정적으로 만듭니다.
  네이티브 Linux + GPU 환경이라면 `LIBGL_ALWAYS_SOFTWARE=0` 으로 실행하세요.
- 네이티브 Linux 호스트에서는 `docker-compose.yml` 의 `/mnt/wslg` 마운트 줄을 제거하고,
  호스트에서 `xhost +local:docker` 를 한 번 실행하면 GUI가 동작합니다.
- 다른 ROS 2 배포판이 필요하면 `ROS_DISTRO` 를 바꿔 빌드하면 됩니다
  (`ROS_DISTRO=humble docker compose -f docker/docker-compose.yml build`).
- 여러 대의 카메라를 쓰거나 DDS 도메인을 분리하려면 `ROS_DOMAIN_ID` 환경변수를 지정하세요.

## 검증된 동작

ROS 2 Jazzy / Ubuntu 24.04 / WSL2 환경에서 확인한 항목:

- `orbbec_camera`, `orbbec_camera_msgs`, `orbbec_description` 3개 패키지 colcon 빌드 성공
- `ros2 run orbbec_camera list_devices_node` 실행 (카메라 미연결 시 출력 없음, 정상)
- `ros2 launch orbbec_camera gemini_330_series.launch.py` 컴포넌트 컨테이너 기동
- `rviz2` GUI 표시 (OpenGL 4.5 / llvmpipe)
