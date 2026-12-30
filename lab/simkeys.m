// LAB (albums-lab, Dec 29, 2026): never merged. Attaches a keyboard to a simulator and presses its keys, through the frameworks Device Hub uses, the way Meta's idb does it (FBSimulatorSettingsCommands and FBSimulatorHID, MIT).
// simkeys DEVELOPER_DIR SIMULATORKIT UDID, and then any of: attach, detach, key CODE, service FUNCTION, hold SECONDS. The codes are the USB ones. SIMULATORKIT is the path of the framework's binary.
#import <Foundation/Foundation.h>
#import <dlfcn.h>
#import <objc/message.h>
#import <objc/runtime.h>

static void list(Class one) {
    unsigned count = 0;
    Method *methods = class_copyMethodList(one, &count);
    for (unsigned i = 0; i < count; i++) printf("  -%s\n", sel_getName(method_getName(methods[i])));
}

static id client(id device, void *kit) {
    static id made = nil;
    if (made) return made;
    Class clients = NSClassFromString(@"SimulatorKit.SimDeviceLegacyHIDClient");
    SEL start = sel_registerName("initWithDevice:error:");
    if (!clients) { printf("no HID client: %s\n", dlerror() ?: ""); return nil; }
    if (![clients instancesRespondToSelector:start]) { list(clients); return nil; }
    NSError *error = nil;
    made = ((id (*)(id, SEL, id, NSError **))objc_msgSend)([clients alloc], start, device, &error);
    if (!made) printf("no client: %s\n", error.description.UTF8String);
    return made;
}

static BOOL post(id to, void *message, const char *name) {
    SEL send = sel_registerName("sendWithMessage:freeWhenDone:completionQueue:completion:");
    if (!to || !message) { printf("%s: nothing to send\n", name); return NO; }
    if (![to respondsToSelector:send]) { list([to class]); return NO; }
    static dispatch_queue_t queue;
    if (!queue) queue = dispatch_queue_create("keys", DISPATCH_QUEUE_SERIAL);
    dispatch_semaphore_t sent = dispatch_semaphore_create(0);
    __block BOOL well = YES;
    ((void (*)(id, SEL, void *, BOOL, dispatch_queue_t, void (^)(NSError *)))objc_msgSend)(to, send, message, YES, queue, ^(NSError *problem) {
        if (problem) { well = NO; printf("%s: %s\n", name, problem.description.UTF8String); }
        dispatch_semaphore_signal(sent);
    });
    if (dispatch_semaphore_wait(sent, dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC))) { printf("%s: no answer\n", name); well = NO; }
    return well;
}

int main(int argc, const char *argv[]) {
    setbuf(stdout, NULL);
    @autoreleasepool {
        if (argc < 5) return 2;
        NSString *developer = @(argv[1]), *udid = @(argv[3]);
        NSError *error = nil;
        dlopen("/Library/Developer/PrivateFrameworks/CoreSimulator.framework/CoreSimulator", RTLD_NOW);
        id context = ((id (*)(id, SEL, id, NSError **))objc_msgSend)(NSClassFromString(@"SimServiceContext"), sel_registerName("sharedServiceContextForDeveloperDir:error:"), developer, &error);
        id set = ((id (*)(id, SEL, NSError **))objc_msgSend)(context, sel_registerName("defaultDeviceSetWithError:"), &error);
        id device = nil;
        for (id one in [set valueForKey:@"devices"]) {
            if ([[[one valueForKey:@"UDID"] UUIDString] isEqualToString:udid]) device = one;
        }
        if (!device) { printf("no device: %s\n", error.description.UTF8String ?: "no error"); return 3; }
        void *kit = dlopen(argv[2], RTLD_NOW);
        if (!kit) printf("no SimulatorKit: %s\n", dlerror());
        BOOL well = YES;
        for (int i = 4; i < argc; i++) {
            NSString *what = @(argv[i]);
            if ([what isEqualToString:@"attach"] || [what isEqualToString:@"detach"]) {
                SEL attach = sel_registerName("setHardwareKeyboardEnabled:keyboardType:error:");
                if (![device respondsToSelector:attach]) { printf("no setHardwareKeyboardEnabled\n"); list([device class]); well = NO; continue; }
                BOOL done = ((BOOL (*)(id, SEL, BOOL, unsigned char, NSError **))objc_msgSend)(device, attach, [what isEqualToString:@"attach"], 0, &error);
                printf("%s: %s %s\n", argv[i], done ? "yes" : "no", done ? "" : error.description.UTF8String);
                well = well && done;
            } else if ([what isEqualToString:@"hold"] && i + 1 < argc) {
                sleep(atoi(argv[++i]));
            } else if ([what isEqualToString:@"service"] && i + 1 < argc) {
                void *(*make)(long, long, long, long) = (void *(*)(long, long, long, long))dlsym(kit, argv[++i]);
                printf("%s is %s\n", argv[i], make ? "there" : "missing");
                well = make && post(client(device, kit), make(0, 0, 0, 0), argv[i]) && well;
            } else if ([what isEqualToString:@"key"] && i + 1 < argc) {
                void *(*message)(int, int) = (void *(*)(int, int))dlsym(kit, "IndigoHIDMessageForKeyboardArbitrary");
                i++;
                if (!message) { printf("no IndigoHIDMessageForKeyboardArbitrary\n"); return 6; }
                signal(SIGALRM, SIG_IGN); // A script's time limit between the two would leave the key down, and it would repeat.
                for (int way = 1; way <= 2; way++) { // down, then up
                    well = post(client(device, kit), message(atoi(argv[i]), way), argv[i]) && well;
                    usleep(70000);
                }
                signal(SIGALRM, SIG_DFL);
            }
        }
        return well ? 0 : 5;
    }
}
