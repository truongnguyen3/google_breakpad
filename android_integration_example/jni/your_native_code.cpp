// Example of integrating Breakpad in your Android native code

#include <jni.h>
#include <android/log.h>
#include "client/linux/handler/exception_handler.h"

#define LOG_TAG "YourApp"
#define LOGI(...) __android_log_print(ANDROID_LOG_INFO, LOG_TAG, __VA_ARGS__)

static google_breakpad::ExceptionHandler* exception_handler = nullptr;

// Callback when minidump is written
bool minidump_callback(const google_breakpad::MinidumpDescriptor& descriptor,
                      void* context,
                      bool succeeded) {
    LOGI("Minidump written: %s (success: %s)", 
         descriptor.path(), succeeded ? "true" : "false");
    return succeeded;
}

extern "C" JNIEXPORT void JNICALL
Java_com_yourpackage_YourActivity_initBreakpad(JNIEnv* env, jobject thiz, jstring dump_path) {
    const char* path = env->GetStringUTFChars(dump_path, nullptr);
    
    // Initialize Breakpad
    google_breakpad::MinidumpDescriptor descriptor(path);
    exception_handler = new google_breakpad::ExceptionHandler(
        descriptor,
        nullptr,              // filter callback
        minidump_callback,    // minidump callback
        nullptr,              // callback_context
        true,                 // install_handler
        -1                    // server_fd (not used)
    );
    
    env->ReleaseStringUTFChars(dump_path, path);
    LOGI("Breakpad initialized with dump path: %s", path);
}

extern "C" JNIEXPORT void JNICALL
Java_com_yourpackage_YourActivity_cleanupBreakpad(JNIEnv* env, jobject thiz) {
    if (exception_handler) {
        delete exception_handler;
        exception_handler = nullptr;
        LOGI("Breakpad cleaned up");
    }
}

// Test crash function (for testing only)
extern "C" JNIEXPORT void JNICALL
Java_com_yourpackage_YourActivity_triggerNativeCrash(JNIEnv* env, jobject thiz) {
    LOGI("Triggering native crash for testing...");
    int* p = nullptr;
    *p = 42; // This will cause a segmentation fault
}