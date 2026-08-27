"""서비스 클라이언트. 사용: ros2 run study_py service_client 3 4"""
import sys
import rclpy
from rclpy.node import Node
from example_interfaces.srv import AddTwoInts


class AddClient(Node):
    def __init__(self):
        super().__init__('add_client')
        self.cli = self.create_client(AddTwoInts, 'add_two_ints')
        # 서버가 뜰 때까지 기다린다. 이게 없으면 영원히 멈춘다.
        while not self.cli.wait_for_service(timeout_sec=1.0):
            self.get_logger().info('서버 기다리는 중...')

    def send(self, a, b):
        req = AddTwoInts.Request()
        req.a = a
        req.b = b
        return self.cli.call_async(req)


def main():
    rclpy.init()
    node = AddClient()
    a = int(sys.argv[1]) if len(sys.argv) > 1 else 3
    b = int(sys.argv[2]) if len(sys.argv) > 2 else 4
    future = node.send(a, b)
    rclpy.spin_until_future_complete(node, future)
    node.get_logger().info(f'결과: {a} + {b} = {future.result().sum}')
    node.destroy_node()
    rclpy.try_shutdown()
