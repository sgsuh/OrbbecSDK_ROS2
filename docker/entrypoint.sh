#!/usr/bin/env bash
# Container entrypoint: set up the ROS 2 environment, then exec the command.
set -e

source "/opt/ros/${ROS_DISTRO}/setup.bash"

# Overlay the colcon workspace once it has been built.
if [ -f /ros2_ws/install/setup.bash ]; then
    source /ros2_ws/install/setup.bash
fi

exec "$@"
