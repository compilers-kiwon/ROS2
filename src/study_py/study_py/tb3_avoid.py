"""TurtleBot3 장애물 회피. 센서 QoS와 inf 처리가 핵심 포인트."""
import math
import rclpy
from rclpy.node import Node
from rclpy.qos import qos_profile_sensor_data
from geometry_msgs.msg import Twist
from sensor_msgs.msg import LaserScan


class Avoider(Node):
    def __init__(self):
        super().__init__('avoider')
        self.declare_parameter('stop_distance', 0.5)
        self.declare_parameter('forward_speed', 0.15)
        self.declare_parameter('turn_speed', 0.6)
        self.pub = self.create_publisher(Twist, '/cmd_vel', 10)
        # 센서 토픽은 BEST_EFFORT로 발행된다.
        # 기본 QoS로 구독하면 콜백이 한 번도 안 불린다.
        self.sub = self.create_subscription(
            LaserScan, '/scan', self.on_scan, qos_profile_sensor_data)

    def on_scan(self, scan):
        n = len(scan.ranges)
        if n == 0:
            return
        span = max(1, int(math.radians(30) / scan.angle_increment))
        front = [scan.ranges[i % n] for i in range(-span, span + 1)]
        # inf / nan 을 걸러야 한다. 그냥 min() 하면 엉뚱한 값이 나온다.
        valid = [r for r in front if math.isfinite(r) and r >= scan.range_min]
        d = min(valid) if valid else float('inf')

        cmd = Twist()
        if d < self.get_parameter('stop_distance').value:
            cmd.angular.z = float(self.get_parameter('turn_speed').value)
        else:
            cmd.linear.x = float(self.get_parameter('forward_speed').value)
        self.pub.publish(cmd)


def main():
    rclpy.init()
    node = Avoider()
    try:
        rclpy.spin(node)
    except KeyboardInterrupt:
        pass
    finally:
        # 종료할 때 정지 명령을 보내지 않으면 마지막 속도로 계속 달린다.
        node.pub.publish(Twist())
        node.destroy_node()
        rclpy.try_shutdown()
