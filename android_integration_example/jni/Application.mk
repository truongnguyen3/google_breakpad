# Application.mk for your Android app with Breakpad

# Target all ABIs (or specify specific ones like: armeabi-v7a arm64-v8a x86 x86_64)
APP_ABI := all

# Use C++17 (required for modern Breakpad)
APP_CXXFLAGS := -std=c++17 -D__STDC_LIMIT_MACROS

# Choose STL implementation (Breakpad works with both)
APP_STL := c++_static

# Target specific architectures (avoid problematic ones like RISC-V)
APP_ABI := armeabi-v7a arm64-v8a x86 x86_64

# Target API level (minimum 21 for modern Android)
APP_PLATFORM := android-21