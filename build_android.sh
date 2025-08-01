#!/bin/bash

# Build Breakpad Android library
# Usage: ./build_android.sh

set -e

# Check if NDK is installed
if [ -z "$ANDROID_NDK_HOME" ]; then
    echo "Error: ANDROID_NDK_HOME not set"
    echo "Please set ANDROID_NDK_HOME to your Android NDK installation"
    exit 1
fi

# Navigate to breakpad root
BREAKPAD_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$BREAKPAD_ROOT"

echo "Building Breakpad for Android..."
echo "NDK: $ANDROID_NDK_HOME"

# Clean previous builds
rm -rf android/libs android/obj

# Build using ndk-build
cd android/sample_app
$ANDROID_NDK_HOME/ndk-build NDK_PROJECT_PATH=. APP_BUILD_SCRIPT=../google_breakpad/Android.mk

# Copy built library to output directory
mkdir -p ../../build/android
if [ -d "libs/" ]; then
    cp -r libs/ ../../build/android/
fi
cp -r obj/ ../../build/android/

# Create AAR structure
cd "$BREAKPAD_ROOT"
AAR_DIR="build/android/aar"
echo ""
echo "Creating AAR package..."

# Clean and create AAR directory structure
rm -rf "$AAR_DIR"
mkdir -p "$AAR_DIR"/{jni,classes,res,assets}

# Copy native libraries to AAR structure
for arch in armeabi-v7a arm64-v8a x86 x86_64; do
    if [ -d "android/sample_app/obj/local/$arch" ]; then
        mkdir -p "$AAR_DIR/jni/$arch"
        cp android/sample_app/obj/local/$arch/libbreakpad_client.a "$AAR_DIR/jni/$arch/"
    fi
done

# Copy headers
mkdir -p "$AAR_DIR/prefab/modules/breakpad/include"
cp -r src/client/linux/handler/*.h "$AAR_DIR/prefab/modules/breakpad/include/" 2>/dev/null || true
cp -r src/google_breakpad/common/*.h "$AAR_DIR/prefab/modules/breakpad/include/" 2>/dev/null || true

# Create AndroidManifest.xml for AAR
cat > "$AAR_DIR/AndroidManifest.xml" << 'EOF'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    package="com.google.breakpad"
    android:versionCode="1"
    android:versionName="1.0">
    
    <uses-sdk android:minSdkVersion="21" android:targetSdkVersion="34" />
</manifest>
EOF

# Create prefab module configuration
mkdir -p "$AAR_DIR/prefab/modules/breakpad/libs"

for arch in armeabi-v7a arm64-v8a x86 x86_64; do
    if [ -f "$AAR_DIR/jni/$arch/libbreakpad_client.a" ]; then
        mkdir -p "$AAR_DIR/prefab/modules/breakpad/libs/android.$arch"
        cp "$AAR_DIR/jni/$arch/libbreakpad_client.a" "$AAR_DIR/prefab/modules/breakpad/libs/android.$arch/"
        
        # Create abi.json for each architecture
        cat > "$AAR_DIR/prefab/modules/breakpad/libs/android.$arch/abi.json" << EOF
{
  "abi": "$arch",
  "api": 21,
  "ndk": 27,
  "stl": "c++_static",
  "static": true
}
EOF
    fi
done

# Create module.json
cat > "$AAR_DIR/prefab/modules/breakpad/module.json" << 'EOF'
{
  "export_libraries": [],
  "library_name": "libbreakpad_client"
}
EOF

# Create prefab.json
cat > "$AAR_DIR/prefab/prefab.json" << 'EOF'
{
  "schema_version": 2,
  "name": "breakpad",
  "version": "1.0.0"
}
EOF

# Create R.txt (empty for this library)
touch "$AAR_DIR/R.txt"

# Create classes.jar (empty for this native-only library)
cd "$AAR_DIR/classes"
jar cf ../classes.jar .
cd ..

# Create the AAR file
if [ -d "$AAR_DIR" ]; then
    cd "$AAR_DIR"
    zip -r ../breakpad.aar *
    cd "$BREAKPAD_ROOT"
else
    echo "❌ AAR directory not found: $AAR_DIR"
    exit 1
fi

echo ""
echo "✅ Build completed successfully!"
echo ""
echo "Output files:"
echo "  📦 AAR file: build/android/breakpad.aar"
echo "  📁 Static libraries: build/android/local/"
echo ""
echo "AAR contents:"
unzip -l build/android/breakpad.aar | head -20

echo ""
echo "To use in your Android project:"
echo "  1. Copy breakpad.aar to your app/libs/ directory"
echo "  2. Add to your app/build.gradle:"
echo "     implementation files('libs/breakpad.aar')"
echo "  3. Enable prefab in android block:"
echo "     buildFeatures { prefab true }"
echo "  4. In your CMakeLists.txt or Android.mk:"
echo "     find_package(breakpad REQUIRED CONFIG)"
echo "     target_link_libraries(your_target breakpad::breakpad)"