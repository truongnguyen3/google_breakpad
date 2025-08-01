# CMakeLists.txt for integrating Breakpad AAR

cmake_minimum_required(VERSION 3.22.1)

# Declare the project
project("yourapp")

# Find and configure Breakpad package
find_package(breakpad REQUIRED CONFIG)

# Create your native library
add_library(yourapp
    SHARED
    native-lib.cpp)

# Link Breakpad static library
target_link_libraries(yourapp
    breakpad::breakpad
    android
    log)

# Include Breakpad headers
target_include_directories(yourapp PRIVATE
    ${breakpad_INCLUDE_DIRS})