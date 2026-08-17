@echo off
REM Lesson 06 - SLAM mapping (headless Gazebo + slam_toolbox + RViz2 + teleop)
start "gazebo-headless" wsl -d Ubuntu-24.04 -- bash -lic "ros2 launch turtlebot3_gazebo turtlebot3_world.launch.py gui:=false; echo; echo [ended] press Enter to close; read"
timeout /t 12 /nobreak >nul
start "slam_toolbox"    wsl -d Ubuntu-24.04 -- bash -lic "ros2 launch slam_toolbox online_async_launch.py use_sim_time:=true; echo; echo [ended] press Enter to close; read"
timeout /t 5 /nobreak >nul
start "rviz2"           wsl -d Ubuntu-24.04 -- bash -lic "rviz2; echo; echo [ended] press Enter to close; read"
start "teleop"          wsl -d Ubuntu-24.04 -- bash -lic "ros2 run turtlebot3_teleop teleop_keyboard; echo; echo [ended] press Enter to close; read"
echo.
echo Drive SLOWLY. Revisit places you have already mapped (loop closure).
echo Save the map before closing:
echo     mkdir -p ~/ros2_ws/maps ^&^& cd ~/ros2_ws/maps ^&^& ros2 run nav2_map_server map_saver_cli -f my_map
echo.
pause
