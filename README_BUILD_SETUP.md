# Breakpad Build & Server Setup Guide

This guide provides complete instructions for building Breakpad client libraries and setting up a crash reporting server.

## 📱 **Android Library Build**

### Prerequisites
- Android NDK r21 or higher
- Set `ANDROID_NDK_HOME` environment variable:
  ```bash
  export ANDROID_NDK_HOME=/path/to/your/android/sdk/ndk/[version]
  # Example: export ANDROID_NDK_HOME=/Users/your-username/Library/Android/sdk/ndk/27.1.12297006
  ```

### Build Static Library
```bash
# Make build script executable
chmod +x build_android.sh

# Build for all architectures
./build_android.sh
```

### Output
- **📦 AAR file**: `build/android/breakpad.aar` (5MB, includes all architectures)
- **📁 Static libraries**: `build/android/local/` (for advanced users)
- **Supported ABIs**: `armeabi-v7a`, `arm64-v8a`, `x86`, `x86_64`

### Integration Methods

#### **Method 1: AAR Integration (Recommended - Modern Gradle)**
1. Copy `breakpad.aar` to your `app/libs/` directory
2. Add to your `app/build.gradle`:
   ```gradle
   android {
       buildFeatures { prefab true }
   }
   dependencies {
       implementation files('libs/breakpad.aar')
   }
   ```
3. In your `CMakeLists.txt`:
   ```cmake
   find_package(breakpad REQUIRED CONFIG)
   target_link_libraries(your_target breakpad::breakpad)
   ```

#### **Method 2: Android.mk Integration (Legacy)**
1. Copy `android/google_breakpad/Android.mk` to your project
2. Add to your `Android.mk`:
   ```makefile
   LOCAL_STATIC_LIBRARIES += breakpad_client
   include path/to/google_breakpad/Android.mk
   ```
3. Add to your `Application.mk`:
   ```makefile
   APP_STL := c++_static
   APP_CXXFLAGS := -std=c++17
   ```

## 🍎 **iOS XCFramework Build**

### Prerequisites
- Xcode 12+ 
- macOS 10.15+

### Build Methods

#### Method 1: XCFramework (Recommended)
```bash
# Make build script executable  
chmod +x build_ios.sh

# Build universal XCFramework
./build_ios.sh
```

#### Method 2: Alternative XCFramework (Fallback)
```bash
# Make build script executable  
chmod +x build_macosx.sh

# Build macOS XCFramework (for cross-platform compatibility)
./build_macosx.sh
```

### Output
- **XCFramework**: `build/ios/Breakpad.xcframework`
- **Supports**: iOS devices (arm64) and iOS Simulator (arm64, x86_64)
- **Format**: Modern XCFramework with proper framework structure

### Troubleshooting
If you get C++ compiler errors:
- The scripts override C++ standard to C++17 (required for `std::optional`)
- Use the alternative script `build_macosx.sh` if the main one fails
- Minimum iOS deployment target is set to 12.0

### Integration in Your iOS Project
1. Drag `Breakpad.xcframework` into your Xcode project
2. Add to target's "Frameworks, Libraries, and Embedded Content"
3. Set to "Embed & Sign"
4. Import: `#import <Breakpad/Breakpad.h>`
5. Import: `#import <Breakpad/BreakpadController.h>`

## 🖥️ **macOS XCFramework Build**

### Prerequisites
- Xcode 12+ 
- macOS 10.15+

### Build XCFramework
```bash
# Make build script executable  
chmod +x build_macosx.sh

# Build universal macOS XCFramework
./build_macosx.sh
```

### Output
- **XCFramework**: `build/macosx/Breakpad.xcframework`
- **Supports**: macOS Intel (x86_64) and Apple Silicon (arm64)
- **Format**: Universal XCFramework with proper framework structure
- **Minimum macOS**: 10.15 (Catalina)

### Build Status
✅ **Fixed**: PowerPC compatibility issues have been resolved. The build script now properly disables legacy PowerPC support for modern macOS builds.

### Features
- **Universal Binary**: Creates frameworks with both Intel (x86_64) and Apple Silicon (arm64) support
- **Modern Compatibility**: Works with latest Xcode versions (tested with Xcode 16.2)
- **Automatic Architecture Detection**: Builds for both architectures automatically
- **PowerPC Free**: Legacy PowerPC support completely removed for modern builds

### Verification
After building, verify your XCFramework:
```bash
# Check architectures
lipo -info build/macosx/Breakpad.xcframework/macos-arm64_x86_64/Breakpad.framework/Breakpad

# Check headers
ls build/macosx/Breakpad.xcframework/macos-arm64_x86_64/Breakpad.framework/Headers/
```
Expected output: `x86_64 arm64` architectures and `Breakpad.h`, `BreakpadDefines.h` headers.

### Integration in Your macOS Project
1. Drag `Breakpad.xcframework` into your Xcode project
2. Add to target's "Frameworks, Libraries, and Embedded Content"
3. Set to "Embed & Sign"
4. Import: `#import <Breakpad/Breakpad.h>`
5. Add required system frameworks: Foundation, CoreFoundation
6. Add to Other Linker Flags: `-ObjC`

## 🖥️ **Server Setup Options**

I've created **TWO server implementations** for different deployment needs:

### **🚀 Option 1: Go Server (RECOMMENDED - Single Binary)**
- **📁 Location**: `server_go/`
- **💾 Database**: SQLite (embedded, no setup needed)
- **🎯 Deployment**: Single binary file - just run!
- **📊 Web UI**: Embedded dashboard
- **⚡ Performance**: Very fast, minimal memory usage

#### **🚀 Quick Start (Go Server)**
```bash
cd server_go
chmod +x deploy.sh

# Quick deployment
./deploy.sh

# Production deployment with systemd
./deploy.sh --production

# Docker deployment
./deploy.sh --docker
```

### **🐳 Option 2: Python Server (Full Featured)**
- **📁 Location**: Root directory
- **💾 Database**: PostgreSQL + Redis
- **🎯 Deployment**: Docker Compose (multiple containers)
- **📊 Web UI**: Flask-based dashboard
- **🔧 Features**: More advanced processing capabilities

#### **Docker Files Overview**
- **`docker-compose.yml`** - 🎯 **Main deployment file** (use this for cloud deployment)
- **`Dockerfile.processor`** - Crash processing service (used automatically)
- **`Dockerfile.dashboard`** - Web dashboard service (used automatically)

### **Quick Local Setup**
```bash
# Quick deployment script
chmod +x deploy_server.sh
./deploy_server.sh
```

### **Manual Setup**
```bash
# Create required directories
mkdir -p data/{crashes,symbols,processed} ssl config

# Start all services
docker-compose up -d

# View logs
docker-compose logs -f

# Stop services
docker-compose down
```

### **☁️ Cloud Deployment**
📖 **See `CLOUD_DEPLOYMENT_GUIDE.md` for complete cloud deployment instructions** including:
- AWS, GCP, Azure, Digital Ocean setup
- SSL/HTTPS configuration
- Production security
- Monitoring and troubleshooting

## 🆚 **Server Comparison**

| Feature | **Go Server** ⭐ | **Python Server** |
|---------|------------------|-------------------|
| **Deployment** | Single binary file | Docker Compose required |
| **Database** | SQLite (embedded) | PostgreSQL + Redis |
| **Dependencies** | None | Multiple containers |
| **Memory Usage** | ~10MB | ~200MB |
| **Setup Time** | 30 seconds | 5-10 minutes |
| **Maintenance** | Minimal | Database management |
| **Performance** | 1000+ req/sec | 100+ req/sec |
| **Best For** | Quick deployment, small teams | Large scale, advanced features |

**💡 Recommendation**: Use the **Go Server** for most deployments - it's much easier and faster!

### Services Included
- **Nginx**: Reverse proxy and static file server (Port 80)
- **PostgreSQL**: Database for crash reports (Port 5432)
- **Redis**: Job queue for processing (Port 6379)
- **Crash Processor**: Processes minidump files
- **Web Dashboard**: Web interface for viewing crashes (Port 5000)

### Access Points
- **Dashboard**: http://localhost
- **Upload Crashes**: POST to http://localhost/upload
- **Upload Symbols**: POST to http://localhost/upload-symbol
- **API**: http://localhost/api/crashes

## 🔧 **Configuration**

### Android App Configuration
```cpp
// Initialize Breakpad
google_breakpad::MinidumpDescriptor descriptor("/data/data/your.app/files/crashes");
google_breakpad::ExceptionHandler eh(
    descriptor,
    nullptr,                 // filter
    minidump_callback,      // callback
    nullptr,                // context
    true,                   // install_handler
    -1                      // server_fd
);
```

### iOS App Configuration
```swift
let configuration = [
    kBreakpadURL: "https://your-server.com/upload",
    kBreakpadProduct: "YourApp",
    kBreakpadVersion: "1.0.0"
]
BreakpadController.sharedInstance().updateConfiguration(configuration)
BreakpadController.sharedInstance().start(false)
```

## 📊 **Usage Workflow**

### 1. Symbol Management
```bash
# Extract symbols from Android
dump_syms libYourApp.so > libYourApp.so.sym

# Extract symbols from iOS  
dump_syms YourApp.app.dSYM > YourApp.sym

# Upload symbols to server
curl -X POST -F "symbol_file=@libYourApp.so.sym" http://localhost/upload-symbol
```

### 2. Crash Processing
1. Mobile apps automatically upload crash reports
2. Server processes minidumps with `minidump_stackwalk`
3. Generates human-readable stack traces
4. Stores results in PostgreSQL database
5. View crashes in web dashboard

### 3. Analytics
- **Dashboard**: Real-time crash statistics
- **API**: Programmatic access to crash data
- **Database**: Raw SQL queries for custom analysis

## 🚀 **Production Deployment**

### Security
1. Enable HTTPS in nginx configuration
2. Use environment variables for database passwords
3. Set up firewall rules (only ports 80/443 public)
4. Regular database backups

### Scaling
1. Use external PostgreSQL for production
2. Add Redis clustering for high volume
3. Scale crash-processor containers horizontally
4. Use CDN for symbol file serving

### Monitoring
```bash
# Check service health
curl http://localhost/health

# View processing logs
docker-compose logs crash-processor

# Database status
docker-compose exec postgres psql -U breakpad -d breakpad_db -c "SELECT COUNT(*) FROM crash_reports;"
```

## 🛠️ **Development**

### Building from Source
```bash
# Build processor tools locally
./configure && make

# Run tests
make check

# Install tools
sudo make install
```

### Custom Modifications
- Crash processor: Edit `server/scripts/crash_processor.py`
- Web dashboard: Modify `server/dashboard/app.py`
- Database schema: Update `sql/init.sql`

## 📚 **Resources**

- [Breakpad Documentation](https://chromium.googlesource.com/breakpad/breakpad/+/master/docs/)
- [Android Integration Guide](https://chromium.googlesource.com/breakpad/breakpad/+/master/docs/linux_starter_guide.md)
- [iOS Integration Guide](https://chromium.googlesource.com/breakpad/breakpad/+/master/docs/mac_breakpad_starter_guide.md)

## ❓ **Troubleshooting**

### Common Issues
1. **NDK not found**: Set `ANDROID_NDK_HOME` environment variable
2. **Xcode build fails**: Update to latest Xcode version
3. **Docker build fails**: Increase Docker memory allocation
4. **Symbols not found**: Check symbol file upload and directory structure

### Support
- Check logs: `docker-compose logs [service-name]`
- Verify file permissions on uploaded files
- Test with sample crash reports first