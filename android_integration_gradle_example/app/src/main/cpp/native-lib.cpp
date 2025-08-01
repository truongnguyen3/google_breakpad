// Example native-lib.cpp using Breakpad AAR

#include <jni.h>
#include <android/log.h>
#include <string>

// Include Breakpad headers
#include "client/linux/handler/exception_handler.h"
#include "client/linux/handler/minidump_descriptor.h"

#define LOG_TAG "YourApp"
#define LOGI(...) __android_log_print(ANDROID_LOG_INFO, LOG_TAG, __VA_ARGS__)
#define LOGE(...) __android_log_print(ANDROID_LOG_ERROR, LOG_TAG, __VA_ARGS__)

static google_breakpad::ExceptionHandler* exception_handler = nullptr;

// Callback when minidump is written
static bool minidump_callback(const google_breakpad::MinidumpDescriptor& descriptor,
                             void* context,
                             bool succeeded) {
    LOGI("Minidump written: %s (success: %s)", 
         descriptor.path(), succeeded ? "true" : "false");
    
    // You can upload the minidump file here
    // uploadCrashReport(descriptor.path());
    
    return succeeded;
}

extern "C" JNIEXPORT jstring JNICALL
Java_com_yourcompany_yourapp_MainActivity_stringFromJNI(
        JNIEnv* env,
        jobject /* this */) {
    std::string hello = "Hello from C++";
    return env->NewStringUTF(hello.c_str());
}

extern "C" JNIEXPORT void JNICALL
Java_com_yourcompany_yourapp_MainActivity_initBreakpad(
        JNIEnv* env,
        jobject /* this */,
        jstring dump_path) {
    
    if (exception_handler != nullptr) {
        LOGI("Breakpad already initialized");
        return;
    }
    
    const char* path = env->GetStringUTFChars(dump_path, nullptr);
    
    LOGI("Initializing Breakpad with path: %s", path);
    
    // Initialize Breakpad exception handler
    google_breakpad::MinidumpDescriptor descriptor(path);
    exception_handler = new google_breakpad::ExceptionHandler(
        descriptor,
        nullptr,           // filter callback
        minidump_callback, // minidump callback
        nullptr,           // callback context
        true,             // install handler
        -1                // server_fd (not used on Android)
    );
    
    env->ReleaseStringUTFChars(dump_path, path);
    
    if (exception_handler) {
        LOGI("✅ Breakpad initialized successfully");
    } else {
        LOGE("❌ Failed to initialize Breakpad");
    }
}

extern "C" JNIEXPORT void JNICALL
Java_com_yourcompany_yourapp_MainActivity_testCrash(
        JNIEnv* env,
        jobject /* this */) {
    
    LOGI("Triggering test crash...");
    
    // Trigger a crash for testing (remove in production!)
    int* p = nullptr;
    *p = 42;  // This will cause a segmentation fault
}