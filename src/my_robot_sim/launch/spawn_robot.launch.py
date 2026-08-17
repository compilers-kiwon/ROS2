"""
내 로봇을 Gazebo에 띄우는 전체 launch.

  ros2 launch my_robot_sim spawn_robot.launch.py             # GUI 포함
  ros2 launch my_robot_sim spawn_robot.launch.py gui:=false  # 헤드리스 (저사양 권장)
  ros2 launch my_robot_sim spawn_robot.launch.py rviz:=false

하는 일:
  1) Gazebo 실행          2) URDF -> TF (robot_state_publisher)
  3) Gazebo <-> ROS 브리지  4) 로봇 스폰            5) RViz2
"""
import os

from ament_index_python.packages import get_package_share_directory
from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument, IncludeLaunchDescription
from launch.conditions import IfCondition
from launch.launch_description_sources import PythonLaunchDescriptionSource
from launch.substitutions import Command, LaunchConfiguration, PythonExpression
from launch_ros.actions import Node
from launch_ros.parameter_descriptions import ParameterValue


def generate_launch_description():
    desc_pkg = get_package_share_directory('my_robot_description')
    sim_pkg = get_package_share_directory('my_robot_sim')
    ros_gz_sim_pkg = get_package_share_directory('ros_gz_sim')

    xacro_file = os.path.join(desc_pkg, 'urdf', 'my_robot.urdf.xacro')
    rviz_file = os.path.join(desc_pkg, 'rviz', 'robot.rviz')
    world_file = os.path.join(sim_pkg, 'worlds', 'practice.sdf')
    bridge_cfg = os.path.join(sim_pkg, 'config', 'bridge.yaml')

    gui = LaunchConfiguration('gui')
    rviz = LaunchConfiguration('rviz')

    robot_description = ParameterValue(
        Command(['xacro ', xacro_file]), value_type=str)

    # gui:=false 이면 -s 를 붙여 서버(물리)만 실행 = 헤드리스
    headless_flag = PythonExpression(
        ["'' if '", gui, "' == 'true' else ' -s'"])

    gz_sim = IncludeLaunchDescription(
        PythonLaunchDescriptionSource(
            os.path.join(ros_gz_sim_pkg, 'launch', 'gz_sim.launch.py')),
        launch_arguments={
            'gz_args': ['-v4 -r ', world_file, headless_flag],
        }.items(),
    )

    return LaunchDescription([
        DeclareLaunchArgument(
            'gui', default_value='true',
            description='Gazebo GUI 사용. 저사양 PC에서는 false 권장'),
        DeclareLaunchArgument(
            'rviz', default_value='true',
            description='RViz2 실행 여부'),

        gz_sim,

        Node(package='robot_state_publisher',
             executable='robot_state_publisher',
             parameters=[{'robot_description': robot_description,
                          'use_sim_time': True}],
             output='screen'),

        Node(package='ros_gz_bridge', executable='parameter_bridge',
             parameters=[{'config_file': bridge_cfg,
                          'use_sim_time': True}],
             output='screen'),

        Node(package='ros_gz_sim', executable='create',
             arguments=['-topic', 'robot_description',
                        '-name', 'my_robot',
                        '-x', '0', '-y', '0', '-z', '0.08'],
             parameters=[{'use_sim_time': True}],
             output='screen'),

        Node(package='rviz2', executable='rviz2',
             arguments=['-d', rviz_file],
             parameters=[{'use_sim_time': True}],
             condition=IfCondition(rviz),
             output='screen'),
    ])
