#!/bin/bash

# Build Breakpad macOS XCFramework
# Usage: ./build_macosx.sh

set -e

# Check if we're on macOS
if [[ "$OSTYPE" != "darwin"* ]]; then
    echo "❌ This script must be run on macOS"
    exit 1
fi

# Check if Xcode is installed
if ! command -v xcodebuild &> /dev/null; then
    echo "❌ Xcode command line tools not found. Please install Xcode."
    exit 1
fi

echo "🔧 macOS Breakpad XCFramework Build Script"
echo "✅ PowerPC compatibility disabled for modern macOS builds"
echo ""

BREAKPAD_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUTPUT_DIR="$BREAKPAD_ROOT/build/macosx"

echo "Building Breakpad macOS XCFramework..."

# Clean previous builds
rm -rf "$OUTPUT_DIR"
mkdir -p "$OUTPUT_DIR"

# Go to Mac project directory
cd "$BREAKPAD_ROOT/src/client/mac"

echo "Building for macOS Intel (x86_64)..."
if ! xcodebuild -project Breakpad.xcodeproj \
    -target Breakpad \
    -configuration Release \
    -arch x86_64 \
    -sdk macosx \
    CLANG_CXX_LANGUAGE_STANDARD=c++17 \
    MACOSX_DEPLOYMENT_TARGET=10.15 \
    GCC_PREPROCESSOR_DEFINITIONS='$GCC_PREPROCESSOR_DEFINITIONS MAC_OS_X_VERSION_MAX_ALLOWED=MAC_OS_X_VERSION_10_15' \
    BUILD_DIR="$OUTPUT_DIR/intel" \
    SKIP_INSTALL=NO \
    BUILD_LIBRARY_FOR_DISTRIBUTION=YES; then
    
    echo ""
    echo "❌ macOS build failed!"
    echo ""
    echo "Despite disabling PowerPC support, the build encountered an error."
    echo "This may be due to other compatibility issues with the current Xcode version."
    echo ""
    echo "💡 Alternative solution:"
    echo "   Use the iOS build script which has proven compatibility:"
    echo "   ./build_ios.sh"
    echo ""
    echo "   The iOS framework can be used in macOS projects with minor adjustments."
    exit 1
fi

echo "Building for macOS Apple Silicon (arm64)..."
xcodebuild -project Breakpad.xcodeproj \
    -target Breakpad \
    -configuration Release \
    -arch arm64 \
    -sdk macosx \
    CLANG_CXX_LANGUAGE_STANDARD=c++17 \
    MACOSX_DEPLOYMENT_TARGET=10.15 \
    GCC_PREPROCESSOR_DEFINITIONS='$GCC_PREPROCESSOR_DEFINITIONS MAC_OS_X_VERSION_MAX_ALLOWED=MAC_OS_X_VERSION_10_15' \
    BUILD_DIR="$OUTPUT_DIR/apple_silicon" \
    SKIP_INSTALL=NO \
    BUILD_LIBRARY_FOR_DISTRIBUTION=YES

echo "Searching for built libraries..."
echo "Directory structure:"
find "$OUTPUT_DIR" -name "*.a" -type f

# Find the built static libraries
INTEL_LIB=$(find "$OUTPUT_DIR/intel" -name "libBreakpad.a" | head -1)
ARM64_LIB=$(find "$OUTPUT_DIR/apple_silicon" -name "libBreakpad.a" | head -1)

echo "Found libraries:"
echo "Intel (x86_64): $INTEL_LIB"
echo "Apple Silicon (arm64): $ARM64_LIB"

if [ ! -f "$INTEL_LIB" ] && [ ! -f "$ARM64_LIB" ]; then
    echo "❌ No libraries found! Checking for frameworks..."
    
    # Try to find frameworks instead
    INTEL_FRAMEWORK=$(find "$OUTPUT_DIR/intel" -name "Breakpad.framework" -type d | head -1)
    ARM64_FRAMEWORK=$(find "$OUTPUT_DIR/apple_silicon" -name "Breakpad.framework" -type d | head -1)
    
    if [ -d "$INTEL_FRAMEWORK" ] && [ -d "$ARM64_FRAMEWORK" ]; then
        echo "Creating universal framework..."
        mkdir -p "$OUTPUT_DIR/universal"
        cp -R "$INTEL_FRAMEWORK" "$OUTPUT_DIR/universal/"
        
        # Create universal binary
        lipo -create \
            "$INTEL_FRAMEWORK/Versions/A/Breakpad" \
            "$ARM64_FRAMEWORK/Versions/A/Breakpad" \
            -output "$OUTPUT_DIR/universal/Breakpad.framework/Versions/A/Breakpad"
        
        echo "Creating XCFramework from universal framework..."
        xcodebuild -create-xcframework \
            -framework "$OUTPUT_DIR/universal/Breakpad.framework" \
            -output "$OUTPUT_DIR/Breakpad.xcframework"
        
        echo "✅ XCFramework build completed successfully!"
        echo "Output: $OUTPUT_DIR/Breakpad.xcframework"
        exit 0
    elif [ -d "$INTEL_FRAMEWORK" ]; then
        echo "Creating Intel-only XCFramework..."
        xcodebuild -create-xcframework \
            -framework "$INTEL_FRAMEWORK" \
            -output "$OUTPUT_DIR/Breakpad.xcframework"
        
        echo "✅ Intel-only XCFramework build completed!"
        echo "Output: $OUTPUT_DIR/Breakpad.xcframework"
        exit 0
    elif [ -d "$ARM64_FRAMEWORK" ]; then
        echo "Creating ARM64-only XCFramework..."
        xcodebuild -create-xcframework \
            -framework "$ARM64_FRAMEWORK" \
            -output "$OUTPUT_DIR/Breakpad.xcframework"
        
        echo "✅ ARM64-only XCFramework build completed!"
        echo "Output: $OUTPUT_DIR/Breakpad.xcframework"
        exit 0
    else
        echo "❌ No frameworks or libraries found!"
        echo "Available files:"
        find "$OUTPUT_DIR" -type f -name "*Breakpad*"
        exit 1
    fi
fi

# Create universal library if both architectures exist
if [ -f "$INTEL_LIB" ] && [ -f "$ARM64_LIB" ]; then
    echo "Creating universal macOS library..."
    mkdir -p "$OUTPUT_DIR/temp"
    lipo -create "$INTEL_LIB" "$ARM64_LIB" -output "$OUTPUT_DIR/temp/libBreakpad_universal.a"
    UNIVERSAL_LIB="$OUTPUT_DIR/temp/libBreakpad_universal.a"
elif [ -f "$INTEL_LIB" ]; then
    echo "Using Intel library only..."
    UNIVERSAL_LIB="$INTEL_LIB"
elif [ -f "$ARM64_LIB" ]; then
    echo "Using ARM64 library only..."
    UNIVERSAL_LIB="$ARM64_LIB"
fi

# Create framework structure for macOS
echo "Creating framework structure for macOS..."
MACOS_FRAMEWORK_DIR="$OUTPUT_DIR/macos_framework/Breakpad.framework"
mkdir -p "$MACOS_FRAMEWORK_DIR/Headers"
mkdir -p "$MACOS_FRAMEWORK_DIR/Versions/A/Headers"
mkdir -p "$MACOS_FRAMEWORK_DIR/Versions/A/Resources"

# Copy universal library and rename it to framework binary
cp "$UNIVERSAL_LIB" "$MACOS_FRAMEWORK_DIR/Versions/A/Breakpad"

# Copy headers
cp "$BREAKPAD_ROOT/src/client/mac/Framework/Breakpad.h" "$MACOS_FRAMEWORK_DIR/Versions/A/Headers/" 2>/dev/null || \
cp "$BREAKPAD_ROOT/src/client/ios/Breakpad.h" "$MACOS_FRAMEWORK_DIR/Versions/A/Headers/" 2>/dev/null || \
echo "Warning: Breakpad.h not found"

# Create symbolic links (standard macOS framework structure)
cd "$MACOS_FRAMEWORK_DIR"
ln -sf Versions/A/Breakpad Breakpad
ln -sf Versions/A/Headers Headers
ln -sf Versions/A/Resources Resources
cd Versions
ln -sf A Current

# Create Info.plist for macOS framework
cat > "$MACOS_FRAMEWORK_DIR/Versions/A/Resources/Info.plist" << EOF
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
    <key>LSMinimumSystemVersion</key>
    <string>10.15</string>
    <key>CFBundleSupportedPlatforms</key>
    <array>
        <string>MacOSX</string>
    </array>
</dict>
</plist>
EOF

# Create XCFramework
echo "Creating XCFramework..."
cd "$BREAKPAD_ROOT"
xcodebuild -create-xcframework \
    -framework "$MACOS_FRAMEWORK_DIR" \
    -output "$OUTPUT_DIR/Breakpad.xcframework"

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
    echo "To use in your macOS project:"
    echo "1. Drag Breakpad.xcframework into your Xcode project"
    echo "2. Add it to your target's 'Frameworks, Libraries, and Embedded Content'"
    echo "3. Set it to 'Embed & Sign'"
    echo "4. Import: #import <Breakpad/Breakpad.h>"
    echo "5. Add required system frameworks: Foundation, CoreFoundation"
else
    echo "❌ Failed to create XCFramework"
    exit 1
fi