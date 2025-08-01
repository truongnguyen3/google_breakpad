// Example iOS integration with Breakpad XCFramework (Objective-C)
// Add this to your iOS project after integrating Breakpad.xcframework

#import "AppDelegate.h"
#import <Breakpad/Breakpad.h>
#import <Breakpad/BreakpadController.h>

@interface AppDelegate ()
@property (nonatomic, strong) BreakpadController *breakpadController;
@end

@implementation AppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    
    [self setupBreakpad];
    
    return YES;
}

- (void)setupBreakpad {
    // Get documents directory for crash reports
    NSArray *paths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    NSString *documentsPath = [paths firstObject];
    NSString *crashReportsPath = [documentsPath stringByAppendingPathComponent:@"crashes"];
    
    // Create crash reports directory if it doesn't exist
    NSFileManager *fileManager = [NSFileManager defaultManager];
    if (![fileManager fileExistsAtPath:crashReportsPath]) {
        [fileManager createDirectoryAtPath:crashReportsPath 
               withIntermediateDirectories:YES 
                                attributes:nil 
                                     error:nil];
    }
    
    // Configure Breakpad
    NSDictionary *configuration = @{
        kBreakpadProductDisplay: [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleDisplayName"] ?: @"Your App",
        kBreakpadProduct: [[NSBundle mainBundle] bundleIdentifier] ?: @"com.yourcompany.yourapp",
        kBreakpadVersion: [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"1.0.0",
        kBreakpadURL: @"https://your-crash-server.com/upload", // Your crash reporting server
        kBreakpadDumpDirectory: crashReportsPath,
        kBreakpadReportInterval: @"3600" // Upload every hour
    };
    
    // Initialize Breakpad controller
    self.breakpadController = [BreakpadController sharedInstance];
    [self.breakpadController updateConfiguration:configuration];
    [self.breakpadController start:NO];
    [self.breakpadController setUploadingEnabled:YES];
    
    NSLog(@"✅ Breakpad initialized successfully");
    NSLog(@"Crash reports will be saved to: %@", crashReportsPath);
}

- (void)applicationWillTerminate:(UIApplication *)application {
    [self.breakpadController stop];
}

#pragma mark - Test Crash Function (Remove in production)

- (void)triggerTestCrash {
    // Only for testing - remove in production
    NSLog(@"Triggering test crash...");
    
    // This will cause a crash
    NSArray *array = @[];
    NSLog(@"%@", array[10]); // This will crash with index out of bounds
}

@end

// For Swift projects, create a bridging header with:
/*
 YourApp-Bridging-Header.h:
 
 #import <Breakpad/Breakpad.h>
 #import <Breakpad/BreakpadController.h>
 
 Then you can use Breakpad from Swift:
 
 let controller = BreakpadController.shared()
 controller.updateConfiguration([
     kBreakpadURL: "https://your-server.com/upload",
     kBreakpadProduct: "YourApp",
     kBreakpadVersion: "1.0.0"
 ])
 controller.start(false)
 controller.setUploadingEnabled(true)
 */