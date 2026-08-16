# OrbbecSDK ROS2 Wrapper v2 - development / runtime container
#
# Base image tracks the ROS 2 distribution requested at build time.
# jazzy -> Ubuntu 24.04 (noble)
ARG ROS_DISTRO=jazzy
FROM ros:${ROS_DISTRO}-ros-base

ARG ROS_DISTRO
ARG DEBIAN_FRONTEND=noninteractive
ENV ROS_DISTRO=${ROS_DISTRO}
ENV LANG=C.UTF-8
ENV LC_ALL=C.UTF-8

# ---------------------------------------------------------------------------
# 1. Dependencies listed in README.MD ("Environment configuration")
# ---------------------------------------------------------------------------
RUN apt-get update && apt-get install -y --no-install-recommends \
        libgflags-dev \
        nlohmann-json3-dev \
        ros-${ROS_DISTRO}-image-transport \
        ros-${ROS_DISTRO}-image-transport-plugins \
        ros-${ROS_DISTRO}-compressed-image-transport \
        ros-${ROS_DISTRO}-image-publisher \
        ros-${ROS_DISTRO}-camera-info-manager \
        ros-${ROS_DISTRO}-diagnostic-updater \
        ros-${ROS_DISTRO}-diagnostic-msgs \
        ros-${ROS_DISTRO}-statistics-msgs \
        ros-${ROS_DISTRO}-xacro \
        ros-${ROS_DISTRO}-backward-ros \
        libdw-dev \
        libssl-dev \
        mesa-utils \
        libgl1 \
        libgoogle-glog-dev \
    && rm -rf /var/lib/apt/lists/*

# ---------------------------------------------------------------------------
# 2. Build tooling, visualization and USB/network utilities
# ---------------------------------------------------------------------------
RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential \
        cmake \
        git \
        vim \
        less \
        wget \
        curl \
        python3-argcomplete \
        python3-colcon-common-extensions \
        python3-colcon-mixin \
        python3-rosdep \
        python3-vcstool \
        ros-${ROS_DISTRO}-rviz2 \
        ros-${ROS_DISTRO}-rqt-image-view \
        ros-${ROS_DISTRO}-image-tools \
        udev \
        usbutils \
        libusb-1.0-0-dev \
        iproute2 \
        iputils-ping \
        net-tools \
    && rm -rf /var/lib/apt/lists/*

# ---------------------------------------------------------------------------
# 3. Resolve the package.xml dependencies of this repository with rosdep.
#    Only the manifests are copied so that this layer stays cached when
#    source files change.
# ---------------------------------------------------------------------------
WORKDIR /ros2_ws
COPY orbbec_camera/package.xml       /tmp/deps/orbbec_camera/package.xml
COPY orbbec_camera_msgs/package.xml  /tmp/deps/orbbec_camera_msgs/package.xml
COPY orbbec_description/package.xml  /tmp/deps/orbbec_description/package.xml

RUN apt-get update \
    && (rosdep init 2>/dev/null || true) \
    && rosdep update --rosdistro ${ROS_DISTRO} \
    && rosdep install --from-paths /tmp/deps --ignore-src -r -y --rosdistro ${ROS_DISTRO} \
    && rm -rf /tmp/deps /var/lib/apt/lists/*

# ---------------------------------------------------------------------------
# 4. udev rules (README.MD "Registration Script").
#    udev itself runs on the host, so these rules only take effect for device
#    nodes created inside the container. The container is started with
#    --privileged and /dev bind-mounted, which covers the host-side case.
# ---------------------------------------------------------------------------
COPY orbbec_camera/scripts/99-obsensor-libusb.rules /etc/udev/rules.d/99-obsensor-libusb.rules

# ---------------------------------------------------------------------------
# 5. Shell convenience: ROS environment + argcomplete, as described in README
#    profile.d covers login shells (docker exec -l, ssh), .bashrc covers
#    interactive shells.
# ---------------------------------------------------------------------------
RUN printf '%s\n' \
        'source /opt/ros/'"${ROS_DISTRO}"'/setup.bash' \
        'if [ -f /ros2_ws/install/setup.bash ]; then source /ros2_ws/install/setup.bash; fi' \
        > /etc/profile.d/10-ros-env.sh

RUN printf '%s\n' \
        'source /opt/ros/'"${ROS_DISTRO}"'/setup.bash' \
        '[ -f /ros2_ws/install/setup.bash ] && source /ros2_ws/install/setup.bash' \
        'if command -v register-python-argcomplete3 >/dev/null 2>&1; then' \
        '  eval "$(register-python-argcomplete3 ros2)"' \
        '  eval "$(register-python-argcomplete3 colcon)"' \
        'elif command -v register-python-argcomplete >/dev/null 2>&1; then' \
        '  eval "$(register-python-argcomplete ros2)"' \
        '  eval "$(register-python-argcomplete colcon)"' \
        'fi' \
        'export RCUTILS_COLORIZED_OUTPUT=1' \
        'cd /ros2_ws' \
        >> /root/.bashrc

COPY docker/entrypoint.sh   /usr/local/bin/entrypoint.sh
COPY docker/build_ws.sh     /usr/local/bin/build_ws
RUN chmod +x /usr/local/bin/entrypoint.sh /usr/local/bin/build_ws

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["bash"]
