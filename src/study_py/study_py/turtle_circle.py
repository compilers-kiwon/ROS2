"""turtlesim 거북이를 원으로 돌린다. 반지름 = linear / angular."""
import rclpy
from rclpy.node import Node
from geometry_msgs.msg import Twist


class TurtleCircle(Node):
    def __init__(self):
        super().__init__('turtle_circle')
        self.declare_parameter('linear', 2.0)
        self.declare_parameter('angular', 1.0)
        self.pub = self.create_publisher(Twist, '/turtle1/cmd_vel', 10)
        # 10Hz로 계속 보내야 한다. 한 번만 보내면 곧 멈춘다.
        self.create_timer(0.1, self.on_timer)

    def on_timer(self):
        cmd = Twist()
        cmd.linear.x = float(self.get_parameter('linear').value)
        cmd.angular.z = float(self.get_parameter('angular').value)
        self.pub.publish(cmd)


def main():
    rclpy.init()
    node = TurtleCircle()
    try:
        rclpy.spin(node)
    except KeyboardInterrupt:
        pass
    finally:
        node.pub.publish(Twist())
        node.destroy_node()
        rclpy.try_shutdown()
