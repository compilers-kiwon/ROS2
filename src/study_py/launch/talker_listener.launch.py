from launch import LaunchDescription
from launch.actions import DeclareLaunchArgument
from launch.substitutions import LaunchConfiguration
from launch_ros.actions import Node


def generate_launch_description():
    ns = LaunchConfiguration('namespace')
    return LaunchDescription([
        DeclareLaunchArgument('namespace', default_value='demo'),
        Node(package='study_py', executable='talker',
             namespace=ns, name='my_talker', output='screen'),
        Node(package='study_py', executable='listener',
             namespace=ns, name='my_listener', output='screen'),
    ])
