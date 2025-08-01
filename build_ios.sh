#!/bin/bash

# Build Breakpad iOS XCFramework
# Usage: ./build_ios.sh

set -e

BREAKPAD_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUTPUT_DIR="$BREAKPAD_ROOT/build/ios"

echo "Building Breakpad iOS XCFramework..."

# Clean previous builds
rm -rf "$OUTPUT_DIR"
mkdir -p "$OUTPUT_DIR"

# Go to iOS project directory
cd "$BREAKPAD_ROOT/src/client/ios"

echo "Building for iOS devices (arm64)..."
xcodebuild -project Breakpad.xcodeproj \
    -target Breakpad \
    -configuration Release \
    -arch arm64 \
    -sdk iphoneos \
    CLANG_CXX_LANGUAGE_STANDARD=c++17 \
    IPHONEOS_DEPLOYMENT_TARGET=12.0 \
    BUILD_DIR="$OUTPUT_DIR/device" \
    SKIP_INSTALL=NO \
    BUILD_LIBRARY_FOR_DISTRIBUTION=YES

echo "Building for iOS Simulator (arm64)..."
xcodebuild -project Breakpad.xcodeproj \
    -target Breakpad \
    -configuration Release \
    -arch arm64 \
    -sdk iphonesimulator \
    CLANG_CXX_LANGUAGE_STANDARD=c++17 \
    IPHONEOS_DEPLOYMENT_TARGET=12.0 \
    BUILD_DIR="$OUTPUT_DIR/simulator_arm64" \
    SKIP_INSTALL=NO \
    BUILD_LIBRARY_FOR_DISTRIBUTION=YES

echo "Building for iOS Simulator (x86_64)..."
xcodebuild -project Breakpad.xcodeproj \
    -target Breakpad \
    -configuration Release \
    -arch x86_64 \
    -sdk iphonesimulator \
    CLANG_CXX_LANGUAGE_STANDARD=c++17 \
    IPHONEOS_DEPLOYMENT_TARGET=12.0 \
    BUILD_DIR="$OUTPUT_DIR/simulator_x86_64" \
    SKIP_INSTALL=NO \
    BUILD_LIBRARY_FOR_DISTRIBUTION=YES

echo "Searching for built libraries..."
echo "Directory structure:"
find "$OUTPUT_DIR" -name "*.a" -type f

# Find the built static libraries
DEVICE_LIB=$(find "$OUTPUT_DIR/device" -name "libBreakpad.a" | head -1)
SIMULATOR_ARM64_LIB=$(find "$OUTPUT_DIR/simulator_arm64" -name "libBreakpad.a" | head -1)
SIMULATOR_X86_64_LIB=$(find "$OUTPUT_DIR/simulator_x86_64" -name "libBreakpad.a" | head -1)

echo "Found libraries:"
echo "Device: $DEVICE_LIB"
echo "Simulator ARM64: $SIMULATOR_ARM64_LIB"
echo "Simulator x86_64: $SIMULATOR_X86_64_LIB"

if [ ! -f "$DEVICE_LIB" ]; then
    echo "❌ Device library not found!"
    echo "Available files:"
    find "$OUTPUT_DIR" -type f -name "*Breakpad*"
    exit 1
fi

# Create universal simulator library if both architectures exist
if [ -f "$SIMULATOR_ARM64_LIB" ] && [ -f "$SIMULATOR_X86_64_LIB" ]; then
    echo "Creating universal simulator library..."
    mkdir -p "$OUTPUT_DIR/temp"
    lipo -create "$SIMULATOR_ARM64_LIB" "$SIMULATOR_X86_64_LIB" -output "$OUTPUT_DIR/temp/libBreakpad_simulator.a"
    SIMULATOR_LIB="$OUTPUT_DIR/temp/libBreakpad_simulator.a"
elif [ -f "$SIMULATOR_ARM64_LIB" ]; then
    echo "Using ARM64 simulator library only..."
    SIMULATOR_LIB="$SIMULATOR_ARM64_LIB"
elif [ -f "$SIMULATOR_X86_64_LIB" ]; then
    echo "Using x86_64 simulator library only..."
    SIMULATOR_LIB="$SIMULATOR_X86_64_LIB"
else
    echo "❌ No simulator libraries found! XCFramework needs at least device library."
    echo "Continuing with device-only framework..."
    SIMULATOR_LIB=""
fi

# Create framework structure for device
echo "Creating framework structure for iOS device..."
DEVICE_FRAMEWORK_DIR="$OUTPUT_DIR/ios_device/Breakpad.framework"
mkdir -p "$DEVICE_FRAMEWORK_DIR/Headers"

# Copy device library and rename it to framework binary
cp "$DEVICE_LIB" "$DEVICE_FRAMEWORK_DIR/Breakpad"

# Copy headers
cp "$BREAKPAD_ROOT/src/client/ios/Breakpad.h" "$DEVICE_FRAMEWORK_DIR/Headers/" 2>/dev/null || echo "Warning: Breakpad.h not found"
cp "$BREAKPAD_ROOT/src/client/ios/BreakpadController.h" "$DEVICE_FRAMEWORK_DIR/Headers/" 2>/dev/null || echo "Warning: BreakpadController.h not found"

# Create Info.plist for device framework
cat > "$DEVICE_FRAMEWORK_DIR/Info.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>Breakpad</string>
    <key>CFBundleIdentifier</key>
    <string>com.google.breakpad</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>Breakpad</string>
    <key>CFBundlePackageType</key>
    <string>FMWK</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>MinimumOSVersion</key>
    <string>12.0</string>
    <key>CFBundleSupportedPlatforms</key>
    <array>
        <string>iPhoneOS</string>
    </array>
</dict>
</plist>
EOF

# Create simulator framework if simulator library exists
SIMULATOR_FRAMEWORK_DIR=""
if [ -n "$SIMULATOR_LIB" ] && [ -f "$SIMULATOR_LIB" ]; then
    echo "Creating framework structure for iOS Simulator..."
    SIMULATOR_FRAMEWORK_DIR="$OUTPUT_DIR/ios_simulator/Breakpad.framework"
    mkdir -p "$SIMULATOR_FRAMEWORK_DIR/Headers"

    # Copy simulator library and rename it to framework binary
    cp "$SIMULATOR_LIB" "$SIMULATOR_FRAMEWORK_DIR/Breakpad"

    # Copy headers
    cp "$BREAKPAD_ROOT/src/client/ios/Breakpad.h" "$SIMULATOR_FRAMEWORK_DIR/Headers/" 2>/dev/null || echo "Warning: Breakpad.h not found"
    cp "$BREAKPAD_ROOT/src/client/ios/BreakpadController.h" "$SIMULATOR_FRAMEWORK_DIR/Headers/" 2>/dev/null || echo "Warning: BreakpadController.h not found"

    # Create Info.plist for simulator framework
    cat > "$SIMULATOR_FRAMEWORK_DIR/Info.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>Breakpad</string>
    <key>CFBundleIdentifier</key>
    <string>com.google.breakpad</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>Breakpad</string>
    <key>CFBundlePackageType</key>
    <string>FMWK</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>MinimumOSVersion</key>
    <string>12.0</string>
    <key>CFBundleSupportedPlatforms</key>
    <array>
        <string>iPhoneSimulator</string>
    </array>
</dict>
</plist>
EOF
fi

# Create XCFramework
echo "Creating XCFramework..."
if [ -n "$SIMULATOR_FRAMEWORK_DIR" ] && [ -d "$SIMULATOR_FRAMEWORK_DIR" ]; then
    xcodebuild -create-xcframework \
        -framework "$DEVICE_FRAMEWORK_DIR" \
        -framework "$SIMULATOR_FRAMEWORK_DIR" \
        -output "$OUTPUT_DIR/Breakpad.xcframework"
else
    echo "Warning: Creating device-only XCFramework (no simulator support)"
    xcodebuild -create-xcframework \
        -framework "$DEVICE_FRAMEWORK_DIR" \
        -output "$OUTPUT_DIR/Breakpad.xcframework"
fi

# Verify the XCFramework
if [ -d "$OUTPUT_DIR/Breakpad.xcframework" ]; then
    echo ""
    echo "✅ XCFramework build completed successfully!"
    echo ""
    echo "Output: $OUTPUT_DIR/Breakpad.xcframework"
    echo ""
    echo "XCFramework info:"
    find "$OUTPUT_DIR/Breakpad.xcframework" -name "Info.plist" -exec plutil -p {} \;
    echo ""
    echo "Supported platforms and architectures:"
    find "$OUTPUT_DIR/Breakpad.xcframework" -name "*.framework" | while read framework; do
        echo "Framework: $(basename "$framework")"
        if [ -f "$framework/Breakpad" ]; then
            lipo -info "$framework/Breakpad"
        fi
    done
    echo ""
    echo "To use in your iOS project:"
    echo "1. Drag Breakpad.xcframework into your Xcode project"
    echo "2. Add it to your target's 'Frameworks, Libraries, and Embedded Content'"
    echo "3. Set it to 'Embed & Sign'"
    echo "4. Import: #import <Breakpad/Breakpad.h>"
    echo "5. Import: #import <Breakpad/BreakpadController.h>"
else
    echo "❌ Failed to create XCFramework"
    exit 1
fi