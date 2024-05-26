cmake_minimum_required(VERSION 3.10)
project(collatz_mpi)

find_package(MPI REQUIRED)

add_executable(collatz_mpi main.c)

target_link_libraries(collatz_mpi MPI::MPI_C)
