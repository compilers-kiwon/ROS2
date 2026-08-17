"""두 프레임 사이의 변환을 1초마다 조회해서 출력한다."""
import rclpy
from rclpy.node import Node
from rclpy.duration import Duration
from tf2_ros import Buffer, TransformListener


class TfLookup(Node):
    def __init__(self):
        super().__init__('tf_lookup')
        self.declare_parameter('target_frame', 'base_link')
        self.declare_parameter('source_frame', 'orbit_frame')
        self.buffer = Buffer()
        self.listener = TransformListener(self.buffer, self)
        self.create_timer(1.0, self.on_timer)

    def on_timer(self):
        target = self.get_parameter('target_frame').value
        source = self.get_parameter('source_frame').value
        try:
            # rclpy.time.Time() 은 "가장 최근 것"이라는 뜻
            t = self.buffer.lookup_transform(
                target, source, rclpy.time.Time(),
                timeout=Duration(seconds=1.0))
            p = t.transform.translation
            self.get_logger().info(
                f'{source} 는 {target} 기준 ({p.x:.2f}, {p.y:.2f}, {p.z:.2f})')
        except Exception as e:
            # TF 조회는 실패할 수 있다. 재시도가 정상 동작이다.
            self.get_logger().warn(f'변환 실패: {e}')


def main():
    rclpy.init()
    node = TfLookup()
    try:
        rclpy.spin(node)
    except KeyboardInterrupt:
        pass
    finally:
        node.destroy_node()
        rclpy.try_shutdown()
