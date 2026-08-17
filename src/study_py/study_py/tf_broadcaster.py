"""base_link 주위를 도는 orbit_frame을 발행한다. RViz2에서 TF로 확인."""
import math
import rclpy
from rclpy.node import Node
from tf2_ros import TransformBroadcaster
from geometry_msgs.msg import TransformStamped


class OrbitBroadcaster(Node):
    def __init__(self):
        super().__init__('orbit_broadcaster')
        self.br = TransformBroadcaster(self)
        self.t0 = self.get_clock().now()
        self.create_timer(0.05, self.on_timer)

    def on_timer(self):
        elapsed = (self.get_clock().now() - self.t0).nanoseconds * 1e-9
        angle = elapsed * 0.5

        t = TransformStamped()
        t.header.stamp = self.get_clock().now().to_msg()
        t.header.frame_id = 'base_link'
        t.child_frame_id = 'orbit_frame'
        t.transform.translation.x = 2.0 * math.cos(angle)
        t.transform.translation.y = 2.0 * math.sin(angle)
        t.transform.rotation.z = math.sin(angle / 2.0)
        t.transform.rotation.w = math.cos(angle / 2.0)
        self.br.sendTransform(t)


def main():
    rclpy.init()
    node = OrbitBroadcaster()
    try:
        rclpy.spin(node)
    except KeyboardInterrupt:
        pass
    finally:
        node.destroy_node()
        rclpy.try_shutdown()
