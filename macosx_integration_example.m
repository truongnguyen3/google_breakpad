// Example macOS integration with Breakpad XCFramework (Objective-C)
// Add this to your macOS project after integrating Breakpad.xcframework

#import "AppDelegate.h"
#import <Breakpad/Breakpad.h>

@interface AppDelegate ()
@property (nonatomic, strong) BreakpadRef breakpadRef;
@end

@implementation AppDelegate

- (void)applicationDidFinishLaunching:(NSNotification *)aNotification {
    [self setupBreakpad];
}

- (void)setupBreakpad {
    // Get application support directory for crash reports
    NSArray *paths = NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory, NSUserDomainMask, YES);
    NSString *appSupportPath = [paths firstObject];
    NSString *appName = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleName"] ?: @"YourApp";
    NSString *crashReportsPath = [appSupportPath stringByAppendingPathComponent:[NSString stringWithFormat:@"%@/CrashReports", appName]];
    
    // Create crash reports directory if it doesn't exist
    NSFileManager *fileManager = [NSFileManager defaultManager];
    if (![fileManager fileExistsAtPath:crashReportsPath]) {
        [fileManager createDirectoryAtPath:crashReportsPath 
               withIntermediateDirectories:YES 
                                attributes:nil 
                                     error:nil];
    }
    
    NSLog(@"Crash reports will be saved to: %@", crashReportsPath);
    
    // Configure Breakpad
    NSMutableDictionary *plist = [[NSMutableDictionary alloc] init];
    [plist setObject:[[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleDisplayName"] ?: @"Your App" 
              forKey:@BREAKPAD_PRODUCT_DISPLAY];
    [plist setObject:[[NSBundle mainBundle] bundleIdentifier] ?: @"com.yourcompany.yourapp" 
              forKey:@BREAKPAD_PRODUCT];
    [plist setObject:[[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"1.0.0" 
              forKey:@BREAKPAD_VERSION];
    [plist setObject:@"https://your-crash-server.com/upload" 
              forKey:@BREAKPAD_URL];
    [plist setObject:crashReportsPath 
              forKey:@BREAKPAD_DUMP_DIRECTORY];
    [plist setObject:@"3600"  // Upload every hour
              forKey:@BREAKPAD_REPORT_INTERVAL];
    [plist setObject:@"YES" 
              forKey:@BREAKPAD_SEND_AND_EXIT];
    [plist setObject:@"YES" 
              forKey:@BREAKPAD_SKIP_CONFIRM];
    
    // Initialize Breakpad
    self.breakpadRef = BreakpadCreate(plist);
    
    if (self.breakpadRef) {
        NSLog(@"✅ Breakpad initialized successfully");
        
        // Enable automatic crash report submission
        BreakpadSetKeyValue(self.breakpadRef, @BREAKPAD_ON_DEMAND, @"NO");
        BreakpadSetKeyValue(self.breakpadRef, @BREAKPAD_IGNORE_NOSENDER, @"YES");
    } else {
        NSLog(@"❌ Failed to initialize Breakpad");
    }
}

- (void)applicationWillTerminate:(NSNotification *)aNotification {
    if (self.breakpadRef) {
        BreakpadRelease(self.breakpadRef);
        self.breakpadRef = NULL;
    }
}

#pragma mark - Test Crash Function (Remove in production)

- (IBAction)triggerTestCrash:(id)sender {
    // Only for testing - remove in production
    NSLog(@"Triggering test crash...");
    
    // This will cause a crash
    NSArray *array = @[];
    NSLog(@"%@", array[10]); // This will crash with index out of bounds
}

#pragma mark - Manual Crash Report Generation

- (IBAction)generateCrashReport:(id)sender {
    if (self.breakpadRef) {
        // Generate a crash report manually (useful for non-fatal errors)
        BreakpadGenerateReport(self.breakpadRef, nil);
        NSLog(@"Manual crash report generated");
    }
}

@end

/*
 Integration Notes:
 
 1. Add Breakpad.xcframework to your macOS project
 2. Add it to "Frameworks, Libraries, and Embedded Content" 
 3. Set to "Embed & Sign"
 4. Add required system frameworks:
    - Foundation.framework
    - CoreFoundation.framework
 5. Add to Other Linker Flags: -ObjC
 6. Import: #import <Breakpad/Breakpad.h>
 
 Configuration Options:
 - BREAKPAD_PRODUCT_DISPLAY: Display name for crash reports
 - BREAKPAD_PRODUCT: Bundle identifier
 - BREAKPAD_VERSION: App version
 - BREAKPAD_URL: Server endpoint for crash report upload
 - BREAKPAD_DUMP_DIRECTORY: Local directory for crash dumps
 - BREAKPAD_REPORT_INTERVAL: Interval (seconds) between upload attempts
 - BREAKPAD_SEND_AND_EXIT: Auto-send reports and exit
 - BREAKPAD_SKIP_CONFIRM: Skip user confirmation dialog
 
 Testing:
 - Use triggerTestCrash: to test crash handling
 - Use generateCrashReport: to create manual reports
 - Check ~/Library/Application Support/YourApp/CrashReports/ for local dumps
 */