cmake_minimum_required(VERSION 3.10)
project(study_cpp)

if(CMAKE_COMPILER_IS_GNUCXX OR CMAKE_CXX_COMPILER_ID MATCHES "Clang")
  add_compile_options(-Wall -Wextra -Wpedantic)
endif()

find_package(ament_cmake REQUIRED)
find_package(rclcpp REQUIRED)
find_package(std_msgs REQUIRED)

# ament_target_dependencies() 는 Lyrical 에서 제거되었다.
# 각 패키지가 내보내는 CMake 타깃에 직접 링크한다 (모던 CMake 방식).
#   rclcpp      -> rclcpp::rclcpp
#   메시지 패키지 -> <pkg>::<pkg>  (예: std_msgs::std_msgs)
add_executable(talker src/talker.cpp)
target_link_libraries(talker rclcpp::rclcpp std_msgs::std_msgs)

add_executable(listener src/listener.cpp)
target_link_libraries(listener rclcpp::rclcpp std_msgs::std_msgs)

# 이 install 없이는 ros2 run 이 실행파일을 찾지 못한다
install(TARGETS talker listener
  DESTINATION lib/${PROJECT_NAME})

ament_package()
