from launch import LaunchDescription
from launch_ros.actions import Node


def generate_launch_description():
    return LaunchDescription([
        Node(package='turtlesim', executable='turtlesim_node',
             name='turtlesim', output='screen'),
        Node(package='study_py', executable='turtle_circle',
             name='turtle_circle', output='screen',
             parameters=[{'linear': 2.0, 'angular': 1.0}]),
    ])
