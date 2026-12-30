// LAB (albums-lab, Dec 29, 2026): never merged. Moves the Mac's pointer: mouse at X Y | by DX DY STEPS | click X Y
#import <ApplicationServices/ApplicationServices.h>
#import <unistd.h>

static void post(CGEventType type, CGPoint point, int64_t dx, int64_t dy) {
    CGEventRef event = CGEventCreateMouseEvent(NULL, type, point, kCGMouseButtonLeft);
    CGEventSetIntegerValueField(event, kCGMouseEventDeltaX, dx);
    CGEventSetIntegerValueField(event, kCGMouseEventDeltaY, dy);
    CGEventPost(kCGHIDEventTap, event);
    CFRelease(event);
    usleep(12000);
}

int main(int argc, const char *argv[]) {
    if (argc < 4) return 2;
    CGEventRef now = CGEventCreate(NULL);
    CGPoint point = CGEventGetLocation(now);
    CFRelease(now);
    double x = atof(argv[2]), y = atof(argv[3]);
    if (argv[1][0] == 'b') {
        for (int step = 0; step < (argc > 4 ? atoi(argv[4]) : 1); step++) {
            point.x += x; point.y += y;
            post(kCGEventMouseMoved, point, (int64_t)x, (int64_t)y);
        }
    } else {
        post(kCGEventMouseMoved, CGPointMake(x, y), (int64_t)(x - point.x), (int64_t)(y - point.y));
        if (argv[1][0] == 'c') { post(kCGEventLeftMouseDown, CGPointMake(x, y), 0, 0); usleep(60000); post(kCGEventLeftMouseUp, CGPointMake(x, y), 0, 0); }
    }
    return 0;
}
