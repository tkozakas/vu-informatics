cmake_minimum_required(VERSION 3.20.2)
project(HTML-generator C)

set(CMAKE_C_STANDARD 99)

set(Sources src/main.c src/createPage.c src/operations.c src/randomPage.c src/changeStyle.c)
set(Headers src/constants.h src/createPage.h src/operations.h src/randomPage.h src/changeStyle.h)

add_executable(html-generator ${Sources} ${Headers})
