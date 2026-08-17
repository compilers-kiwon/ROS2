@echo off
REM Lesson 07 - Navigation2 (headless Gazebo + Nav2 + RViz2)
start "gazebo-headless" wsl -d Ubuntu-24.04 -- bash -lic "ros2 launch turtlebot3_gazebo turtlebot3_world.launch.py gui:=false; echo; echo [ended] press Enter to close; read"
timeout /t 12 /nobreak >nul
start "nav2"            wsl -d Ubuntu-24.04 -- bash -lic "ros2 launch turtlebot3_navigation2 navigation2.launch.py use_sim_time:=true; echo; echo [ended] press Enter to close; read"
echo.
echo In RViz2:  1) click "2D Pose Estimate" and set the robot's real position
echo            2) click "Nav2 Goal" to send it somewhere
echo.
pause
