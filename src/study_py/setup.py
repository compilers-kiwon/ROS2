import os
from glob import glob
from setuptools import find_packages, setup

package_name = 'study_py'

setup(
    name=package_name,
    version='0.1.0',
    packages=find_packages(exclude=['test']),
    data_files=[
        ('share/ament_index/resource_index/packages', ['resource/' + package_name]),
        ('share/' + package_name, ['package.xml']),
        # launch 폴더를 설치해야 ros2 launch가 찾을 수 있다
        (os.path.join('share', package_name, 'launch'), glob('launch/*.launch.py')),
    ],
    install_requires=['setuptools'],
    zip_safe=True,
    maintainer='compi',
    maintainer_email='compilers.kiwon@gmail.com',
    description='ROS 2 학습용 Python 예제',
    license='Apache-2.0',
    entry_points={
        'console_scripts': [
            'talker = study_py.talker:main',
            'listener = study_py.listener:main',
            'service_server = study_py.service_server:main',
            'service_client = study_py.service_client:main',
            'param_demo = study_py.param_demo:main',
            'turtle_circle = study_py.turtle_circle:main',
            'tf_broadcaster = study_py.tf_broadcaster:main',
            'tf_listener = study_py.tf_listener:main',
            'tb3_avoid = study_py.tb3_avoid:main',
        ],
    },
)
