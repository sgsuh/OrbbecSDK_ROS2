#!/usr/bin/env bash
# Build the colcon workspace exactly as documented in README.MD.
# Usage: build_ws [extra colcon args...]
set -e

source "/opt/ros/${ROS_DISTRO}/setup.bash"

cd /ros2_ws
colcon build \
    --event-handlers console_direct+ \
    --cmake-args -DCMAKE_BUILD_TYPE=Release \
    "$@"

echo
echo "Build finished. Source the overlay with:"
echo "  source /ros2_ws/install/setup.bash"
