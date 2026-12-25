#import <AppKit/AppKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <objc/runtime.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

// DYLD interpose macro for Mach-O two-level namespace interposing
#define DYLD_INTERPOSE(_replacement, _replacee)                                \
    __attribute__((used)) static struct {                                      \
        const void *replacement;                                               \
        const void *replacee;                                                  \
    } _interpose_##_replacee __attribute__((section("__DATA,__interpose"))) = {\
        (const void *)(unsigned long)&_replacement,                            \
        (const void *)(unsigned long)&_replacee                                \
    };

static bool is_external_only_mode(void) {
    CGDirectDisplayID displays[16];
    uint32_t count = 0;
    if (CGGetOnlineDisplayList(16, displays, &count) != kCGErrorSuccess || count == 0) {
        return false;
    }
    for (uint32_t i = 0; i < count; i++) {
        if (CGDisplayIsBuiltin(displays[i])) {
            return false;
        }
    }
    return true;
}

static bool is_display_online(CGDirectDisplayID display) {
    CGDirectDisplayID displays[16];
    uint32_t count = 0;
    if (CGGetOnlineDisplayList(16, displays, &count) != kCGErrorSuccess) {
        return false;
    }
    for (uint32_t i = 0; i < count; i++) {
        if (displays[i] == display) {
            return true;
        }
    }
    return false;
}

// Guard CGDisplaySetDisplayMode on external displays or during lid-close transitions
static CGError hooked_CGDisplaySetDisplayMode(CGDirectDisplayID display,
                                              CGDisplayModeRef mode,
                                              CFDictionaryRef options) {
    if (!is_display_online(display)) {
        return kCGErrorSuccess;
    }
    if (is_external_only_mode() || !CGDisplayIsBuiltin(display)) {
        CGError err = CGDisplaySetDisplayMode(display, mode, options);
        if (err != kCGErrorSuccess) {
            fprintf(stderr, "[ClamshellFix] Suppressed CGDisplaySetDisplayMode error %d on external display %u\n",
                    err, display);
            return kCGErrorSuccess;
        }
        return err;
    }
    return CGDisplaySetDisplayMode(display, mode, options);
}
DYLD_INTERPOSE(hooked_CGDisplaySetDisplayMode, CGDisplaySetDisplayMode)

// Guard CGCaptureAllDisplays / CGDisplayCapture in clamshell mode or on external displays
static CGError hooked_CGCaptureAllDisplays(void) {
    if (is_external_only_mode()) {
        return kCGErrorSuccess;
    }
    return CGCaptureAllDisplays();
}
DYLD_INTERPOSE(hooked_CGCaptureAllDisplays, CGCaptureAllDisplays)

static CGError hooked_CGDisplayCapture(CGDirectDisplayID display) {
    if (is_external_only_mode() || !CGDisplayIsBuiltin(display) || !is_display_online(display)) {
        return kCGErrorSuccess;
    }
    return CGDisplayCapture(display);
}
DYLD_INTERPOSE(hooked_CGDisplayCapture, CGDisplayCapture)

// Guard CGDisplayModeGetRefreshRate returning 0.0 on HDMI TV / VRR modes
static double hooked_CGDisplayModeGetRefreshRate(CGDisplayModeRef mode) {
    double hz = CGDisplayModeGetRefreshRate(mode);
    if (hz <= 0.0) {
        return 60.0;
    }
    return hz;
}
DYLD_INTERPOSE(hooked_CGDisplayModeGetRefreshRate, CGDisplayModeGetRefreshRate)

// Swizzle +[NSScreen mainScreen] so transient nil during lid-close falls back to the first screen
static IMP orig_mainScreen = NULL;

static NSScreen *swizzled_mainScreen(id self, SEL _cmd) {
    NSScreen *screen = ((NSScreen *(*)(id, SEL))orig_mainScreen)(self, _cmd);
    if (screen != nil) {
        return screen;
    }
    return [[NSScreen screens] firstObject];
}

__attribute__((constructor))
static void clamshell_fix_init(void) {
    Class screenMeta = object_getClass([NSScreen class]);
    Method m = class_getClassMethod([NSScreen class], @selector(mainScreen));
    if (screenMeta && m) {
        orig_mainScreen = method_getImplementation(m);
        method_setImplementation(m, (IMP)swizzled_mainScreen);
    }
}
