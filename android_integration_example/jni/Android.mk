# Example Android.mk for integrating Breakpad into your Android app

LOCAL_PATH := $(call my-dir)

# Include Breakpad module
include $(CLEAR_VARS)
include $(LOCAL_PATH)/../../android/google_breakpad/Android.mk

# Your app's native library
include $(CLEAR_VARS)

LOCAL_MODULE := your_native_lib
LOCAL_SRC_FILES := your_native_code.cpp

# Link with Breakpad
LOCAL_STATIC_LIBRARIES := breakpad_client

# Required for Breakpad
LOCAL_LDLIBS := -llog

include $(BUILD_SHARED_LIBRARY)