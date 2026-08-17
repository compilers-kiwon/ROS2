@echo off
REM Lesson 01 - turtlesim + teleop + rqt_graph
start "turtlesim"   wsl -d Ubuntu-24.04 -- bash -lic "ros2 run turtlesim turtlesim_node; echo; echo [ended] press Enter to close; read"
timeout /t 3 /nobreak >nul
start "teleop"      wsl -d Ubuntu-24.04 -- bash -lic "ros2 run turtlesim turtle_teleop_key; echo; echo [ended] press Enter to close; read"
start "rqt_graph"   wsl -d Ubuntu-24.04 -- bash -lic "rqt_graph; echo; echo [ended] press Enter to close; read"
