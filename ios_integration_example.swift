// Example iOS integration with Breakpad XCFramework
// Add this to your iOS project after integrating Breakpad.xcframework

import UIKit
// Import Breakpad framework (use the Objective-C headers)
// Note: Add bridging header with: #import <Breakpad/Breakpad.h> and #import <Breakpad/BreakpadController.h>

@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    
    var window: UIWindow?
    private var breakpadController: BreakpadController?
    
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        
        setupBreakpad()
        
        return true
    }
    
    private func setupBreakpad() {
        guard let documentsPath = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true).first else {
            print("Failed to get documents directory")
            return
        }
        
        let crashReportsPath = (documentsPath as NSString).appendingPathComponent("crashes")
        
        // Create crash reports directory if it doesn't exist
        try? FileManager.default.createDirectory(atPath: crashReportsPath, withIntermediateDirectories: true, attributes: nil)
        
        let configuration: [String: Any] = [
            kBreakpadProductDisplay: Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") ?? "Your App",
            kBreakpadProduct: Bundle.main.bundleIdentifier ?? "com.yourcompany.yourapp",
            kBreakpadVersion: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") ?? "1.0.0",
            kBreakpadURL: "https://your-crash-server.com/upload", // Your crash reporting server
            kBreakpadDumpDirectory: crashReportsPath,
            kBreakpadReportInterval: "3600" // Upload every hour
        ]
        
        breakpadController = BreakpadController.sharedInstance()
        breakpadController?.updateConfiguration(configuration)
        breakpadController?.start(false)
        breakpadController?.setUploadingEnabled(true)
        
        print("✅ Breakpad initialized successfully")
        print("Crash reports will be saved to: \(crashReportsPath)")
    }
    
    func applicationWillTerminate(_ application: UIApplication) {
        breakpadController?.stop()
    }
}

// MARK: - Test Crash Function (Remove in production)
extension AppDelegate {
    func triggerTestCrash() {
        // Only for testing - remove in production
        fatalError("Test crash triggered")
    }
}