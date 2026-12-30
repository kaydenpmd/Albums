// LAB (albums-lab, Dec 29, 2026): never merged. A library that the lab puts into an app in the simulator. It tells iOS that a keyboard is attached, and presses the keys whose codes come in the file LAB_KEYS, a line for each, the way WebKit's test runner does it (UIScriptControllerIOS.mm and HIDEventGenerator.mm).
#import <UIKit/UIKit.h>
#import <dlfcn.h>
#import <mach/mach_time.h>
#import <objc/message.h>

static NSUInteger done;

static UIWindow *front(void) {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if ([scene isKindOfClass:UIWindowScene.class] && ((UIWindowScene *)scene).keyWindow) return ((UIWindowScene *)scene).keyWindow;
    }
    return nil;
}

static void press(uint32_t code) {
    CFTypeRef (*make)(CFAllocatorRef, uint64_t, uint32_t, uint32_t, uint32_t, uint32_t) = (CFTypeRef (*)(CFAllocatorRef, uint64_t, uint32_t, uint32_t, uint32_t, uint32_t))dlsym(RTLD_DEFAULT, "IOHIDEventCreateKeyboardEvent");
    void (*aim)(CFTypeRef, uint32_t, uint32_t, uint32_t, CFStringRef, double, float) = (void (*)(CFTypeRef, uint32_t, uint32_t, uint32_t, CFStringRef, double, float))dlsym(RTLD_DEFAULT, "BKSHIDEventSetDigitizerInfo");
    UIWindow *window = front();
    if (!make || !aim || !window) { NSLog(@"labkeys: make %d, aim %d, window %d", make != NULL, aim != NULL, window != nil); return; }
    uint32_t context = ((uint32_t (*)(id, SEL))objc_msgSend)(window, sel_registerName("_contextId"));
    for (int down = 1; down >= 0; down--) {
        CFTypeRef event = make(kCFAllocatorDefault, mach_absolute_time(), 7, code, down, 0);
        aim(event, context, 0, 0, NULL, 0, 0);
        ((void (*)(id, SEL, CFTypeRef))objc_msgSend)(UIApplication.sharedApplication, sel_registerName("_enqueueHIDEvent:"), event);
        CFRelease(event);
    }
    NSLog(@"labkeys: pressed %u", code);
}

__attribute__((constructor)) static void begin(void) {
    const char *path = getenv("LAB_KEYS");
    if (!path) return;
    NSString *file = [@(path) copy];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        void (*attach)(BOOL, uint32_t) = (void (*)(BOOL, uint32_t))dlsym(RTLD_DEFAULT, "GSEventSetHardwareKeyboardAttached");
        NSLog(@"labkeys: attaching a keyboard %d", attach != NULL);
        if (attach) attach(YES, 0);
        [NSTimer scheduledTimerWithTimeInterval:0.1 repeats:YES block:^(NSTimer *timer) {
            NSArray *lines = [[NSString stringWithContentsOfFile:file encoding:NSUTF8StringEncoding error:nil] componentsSeparatedByString:@"\n"];
            while (done + 1 < lines.count) press((uint32_t)[lines[done++] intValue]);
        }];
    });
}
