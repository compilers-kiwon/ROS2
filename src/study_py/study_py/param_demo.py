"""파라미터 선언 / 읽기 / 실행 중 변경 감지."""
import rclpy
from rclpy.node import Node
from rcl_interfaces.msg import SetParametersResult


class ParamDemo(Node):
    def __init__(self):
        super().__init__('param_demo')
        self.declare_parameter('robot_name', 'turtlebot')
        self.declare_parameter('max_speed', 1.0)

        name = self.get_parameter('robot_name').value
        speed = self.get_parameter('max_speed').value
        self.get_logger().info(f'시작: {name} / 최대속도 {speed}')

        self.add_on_set_parameters_callback(self.on_param_change)
        self.create_timer(2.0, self.report)

    def on_param_change(self, params):
        for p in params:
            self.get_logger().info(f'파라미터 변경: {p.name} = {p.value}')
        return SetParametersResult(successful=True)

    def report(self):
        speed = self.get_parameter('max_speed').value
        self.get_logger().info(f'현재 최대속도: {speed}')


def main():
    rclpy.init()
    node = ParamDemo()
    try:
        rclpy.spin(node)
    except KeyboardInterrupt:
        pass
    finally:
        node.destroy_node()
        rclpy.try_shutdown()
