@echo off
REM Build the ROS 2 workspace
wsl -d Ubuntu-24.04 -- bash -lic "rosbuild"
pause
