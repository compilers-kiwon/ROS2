"""
URDF를 RViz2에서 확인한다 (Gazebo 없이 모델만).

  ros2 launch my_robot_description display.launch.py
  ros2 launch my_robot_description display.launch.py gui:=false
"""
import os

from ament_index_python.packages import get_package_share_directory
from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument
from launch.conditions import IfCondition
from launch.substitutions import Command, LaunchConfiguration
from launch_ros.actions import Node
from launch_ros.parameter_descriptions import ParameterValue


def generate_launch_description():
    pkg = get_package_share_directory('my_robot_description')
    xacro_file = os.path.join(pkg, 'urdf', 'my_robot.urdf.xacro')
    rviz_file = os.path.join(pkg, 'rviz', 'robot.rviz')

    gui = LaunchConfiguration('gui')

    # xacro를 실행해 URDF 문자열을 만들어 파라미터로 넘긴다
    robot_description = ParameterValue(
        Command(['xacro ', xacro_file]), value_type=str)

    return LaunchDescription([
        DeclareLaunchArgument(
            'gui', default_value='true',
            description='joint_state_publisher_gui(슬라이더) 사용 여부'),

        Node(package='robot_state_publisher',
             executable='robot_state_publisher',
             parameters=[{'robot_description': robot_description}],
             output='screen'),

        # 슬라이더로 바퀴 조인트를 돌려볼 수 있다
        Node(package='joint_state_publisher_gui',
             executable='joint_state_publisher_gui',
             condition=IfCondition(gui),
             output='screen'),

        Node(package='rviz2', executable='rviz2',
             arguments=['-d', rviz_file],
             output='screen'),
    ])
