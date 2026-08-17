@echo off
REM TurtleBot3 world WITH Gazebo GUI (heavy on Intel HD 620 - expect low RTF)
start "gazebo" wsl -d Ubuntu-24.04 -- bash -lic "ros2 launch turtlebot3_gazebo turtlebot3_world.launch.py; echo; echo [ended] press Enter to close; read"
timeout /t 12 /nobreak >nul
start "teleop" wsl -d Ubuntu-24.04 -- bash -lic "ros2 run turtlebot3_teleop teleop_keyboard; echo; echo [ended] press Enter to close; read"
