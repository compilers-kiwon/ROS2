@echo off
REM Lesson 05 - TurtleBot3 world, HEADLESS (recommended on this PC)
REM Physics + sensors run normally; visualize with RViz2 instead.
start "gazebo-headless" wsl -d Ubuntu-24.04 -- bash -lic "ros2 launch turtlebot3_gazebo turtlebot3_world.launch.py gui:=false; echo; echo [ended] press Enter to close; read"
timeout /t 12 /nobreak >nul
start "rviz2"           wsl -d Ubuntu-24.04 -- bash -lic "rviz2; echo; echo [ended] press Enter to close; read"
start "teleop"          wsl -d Ubuntu-24.04 -- bash -lic "ros2 run turtlebot3_teleop teleop_keyboard; echo; echo [ended] press Enter to close; read"
