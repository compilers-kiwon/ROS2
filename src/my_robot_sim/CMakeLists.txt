cmake_minimum_required(VERSION 3.10)
project(my_robot_sim)

find_package(ament_cmake REQUIRED)

install(DIRECTORY worlds launch config models
  DESTINATION share/${PROJECT_NAME})

ament_package()
