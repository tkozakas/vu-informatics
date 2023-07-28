cmake_minimum_required(VERSION 3.24)
project(cnd C)

set(CMAKE_C_STANDARD 11)

include_directories(src)

add_executable(cnd main.c src/Vector.c src/Vector.h src/Mail.c src/Mail.h)
