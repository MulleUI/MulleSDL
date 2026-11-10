//
//  SDLOSWindow.h
//  MulleSDL
//
//  Copyright (c) 2022 Nat! - Mulle kybernetiK.
//  All rights reserved.
//
//
//  Redistribution and use in source and binary forms, with or without
//  modification, are permitted provided that the following conditions are met:
//
//  Redistributions of source code must retain the above copyright notice, this
//  list of conditions and the following disclaimer.
//
//  Redistributions in binary form must reproduce the above copyright notice,
//  this list of conditions and the following disclaimer in the documentation
//  and/or other materials provided with the distribution.
//
//  Neither the name of Mulle kybernetiK nor the names of its contributors
//  may be used to endorse or promote products derived from this software
//  without specific prior written permission.
//
//  THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
//  AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
//  IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
//  ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
//  LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
//  CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
//  SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
//  INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
//  CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
//  ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
//  POSSIBILITY OF SUCH DAMAGE.
//
#ifdef __has_include
# if __has_include( "NSObject.h")
#  import "NSObject.h"
# endif
#endif

#import "import.h"


@class UIEvent;
@class UIWindowEvent;
@class CGContext;
@class SDLOSWindow;


#define  SDLOSWindowStyleMaskDefault (0)

typedef UIOSWindowGraphicsHints SDLGraphicsHints;


//
// Preset initializers — use as base for struct literals:
//   SDLGraphicsHints hints = SDLGraphicsHintsGL3_2;
//   hints.forward = 1;
//
#define SDLGraphicsHintsDefault   ((SDLGraphicsHints){ 0 })
#define SDLGraphicsHintsNone      ((SDLGraphicsHints){ .api = 1 })
#define SDLGraphicsHintsGL3       ((SDLGraphicsHints){ .api = 3, .major = 3, .minor = 0 })
#define SDLGraphicsHintsGL3_2     ((SDLGraphicsHints){ .api = 3, .major = 3, .minor = 2 })
#define SDLGraphicsHintsGLES2     ((SDLGraphicsHints){ .api = 2, .major = 2, .minor = 0 })
#define SDLGraphicsHintsGLES3     ((SDLGraphicsHints){ .api = 2, .major = 3, .minor = 0 })
#define SDLGraphicsHintsD3D11     ((SDLGraphicsHints){ .api = 4, .major = 11, .minor = 0 })


static inline int SDLGraphicsHintsGetProfile( SDLGraphicsHints t)
{
   return( t.profile);
}

static inline int SDLGraphicsHintsGetForward( SDLGraphicsHints t)
{
   return( t.forward);
}

static inline int SDLGraphicsHintsGetAPI( SDLGraphicsHints t)
{
   return( t.api);
}

static inline int SDLGraphicsHintsGetAPILibrary( SDLGraphicsHints t)
{
   return( t.lib);
}

static inline int SDLGraphicsHintsGetMajor( SDLGraphicsHints t)
{
   return( t.major);
}

static inline int SDLGraphicsHintsGetMinor( SDLGraphicsHints t)
{
   return( t.minor);
}


static inline SDLGraphicsHints SDLGraphicsHintsBySettingProfile( SDLGraphicsHints t, int profile)
{
   t.profile = profile;
   return( t);
}


static inline SDLGraphicsHints SDLGraphicsHintsBySettingForward( SDLGraphicsHints t, int forward)
{
   t.forward = forward;
   return( t);
}

static inline SDLGraphicsHints SDLGraphicsHintsBySettingAPI( SDLGraphicsHints t, int api)
{
   t.api = api;
   return( t);
}

static inline SDLGraphicsHints SDLGraphicsHintsBySettingAPILibrary( SDLGraphicsHints t, int library)
{
   t.lib = library;
   return( t);
}

//
// Why is it relative time ? For animation purposes its more useful
// to use CLOCK_MONOTONIC:
// https://stackoverflow.com/questions/3523442/difference-between-clock-realtime-and-clock-monotonic
//
typedef void   (*SDLOSWindowEventCallback_t)( SDLOSWindow *window, UIWindowEvent *event);
typedef void   (*SDLOSWindowRetainedEventCallback_t)( SDLOSWindow *window, UIEvent *retainedEvent);

//
// The SDLOSWindow has the SDL window handle and implicitly the
// drawing context. A UIWindow will have possibly two SDLOSWindows
// associated with it. One for drawing offscreen and one for display onscreen.
// Events for the window are forwarded from here.
//
// If you create SDLOSWindow manually, be sure to finalize them before
// -[UIApplication terminate], otherwise the context is gone and finalization
// may not be able to finish.
//
// In most cases the methods of this class can only be called from the
// main thread
//
// MEMO: SDL windows do not appear on the screen where the mouse pointer is
// like in GLFW but apparently always on screen 0.
//
@interface SDLOSWindow : NSObject < UIWindow, UIOSWindow>
{
      void                     *_window;    // SDLwindow handle
   void                     *_context;   // SDL_GLContext

   void                     *_softwarePixels;
   NSUInteger               _softwarePixelCapacity;
   int                      _softwareWidth;
   int                      _softwareHeight;
   NSThread                 *_softwareThread;


#ifdef MULLE_CG_BACKEND_D3D11
   void                     *_renderer;  // SDL_Renderer (D3D11)
   void                     *_d3d11Device;
#endif

   NSLock                   *_contextLock;

   SDLOSWindow              *_sharingWindow;
   NSInteger                _shareId;

   mulle_absolutetime_t     _lastSwapBuffersTimestamp;
   mulle_atomic_pointer_t   _needsRefresh;
   mulle_atomic_pointer_t   _discardEventsMask;

   NSLock                   *_windowInfoLock;
   struct UIOSWindowInfo    _windowInfo;

   BOOL                     _windowShouldClose;

   @private
   // _activeThread is not retained(!) if -haveGraphicsContext returns NO
   // then this will always be nil
   mulle_atomic_pointer_t   _atomicActiveThread;

   NSLock                   *_inputStateLock;
   struct UIInputState      _inputState;

   mulle_absolutetime_t     _lastMouseButtonPressTime;
   NSUInteger               _mouseButtonClickCount;
   CGPoint                  _lastMouseButtonPressLocation;
}

// NONE OF THESE PROPERTIES are thread safe, except those which are readonly

// window events are called via -handleEvent:
// event is autoreleased
@property( assign) id <UIEventReceiver>        windowEventsReceiver;

// window events are called via -receiveRetainedEvent:
// event must be released by receiver!
@property( assign) id <UIEventReceiver>        eventsReceiver;

// if you chose to overwrite eventsCallback, the eventsReceiver
// and the windowEventsReceiver will not get anything. Setting either will
// also enable OS events for windowEvents or other

// default: SDLOSWindowEventDefaultCallback
@property( assign) SDLOSWindowEventCallback_t           windowEventsCallback;
// default: SDLOSWindowRetainedEventDefaultCallback
@property( assign) SDLOSWindowRetainedEventCallback_t   otherRetainedEventsCallback;

@property( assign, readonly) UIGraphicsBackend          backend;

//
// very basic rendering and event support. Does not use CGContext!
// view port is not setup and framebuffer is not cleared!
@property( assign) UIOSWindowFrameCallback_t            frameCallback;

@property( dynamic, assign) NSUInteger                  discardEventsMask   MULLE_OBJC_THREADSAFE_PROPERTY;@property( assign) CGFloat                              scrollWheelSensitivity;
@property( assign, getter=isScrollWheelNatural) BOOL    scrollWheelNatural;

@property( assign, readonly) NSUInteger                 styleMask;
@property( assign, dynamic) mulle_relativetime_t        frameRate;
@property( assign, readonly) BOOL                       haveGraphicsContext;

// renderGraphicsContext is always nil right now. A SDL graphics context
// subclass is feasible though
@property( assign, readonly) id <UIGraphicsContext>     renderGraphicsContext;

@property( assign) id <UIWindow>                        parentWindow;

@property( assign) NSUInteger                           debuggingFlags   MULLE_OBJC_THREADSAFE_PROPERTY;

@property( assign) BOOL                                 uninitializedFramebuffer;

// this just pertains to the window context, not the nvg context
// which may be antialiasing as a fallback
@property( readonly, getter=isAntiAliasing) BOOL        antiAliasing;
@property( assign, readonly) struct UIInputState        inputState   MULLE_OBJC_THREADSAFE_PROPERTY;


+ (instancetype) windowWithFrame:(CGRect) frame
                 titleUTF8String:(char *) title
                       styleMask:(NSUInteger) styleMask
                   graphicsHints:(SDLGraphicsHints) graphicsHints;

+ (BOOL) usesSoftwareGLES2;

+ (instancetype) windowWithFrame:(CGRect) frame
                 titleUTF8String:(char *) title
                       styleMask:(NSUInteger) styleMask;

// sharingWindow is retained. We will be able to share textures with it
+ (instancetype) windowWithFrame:(CGRect) frame
                 titleUTF8String:(char *) title
                       styleMask:(NSUInteger) styleMask
                   graphicsHints:(SDLGraphicsHints) graphicsHints
                   sharingWindow:(id <UIOSWindow>) sharingWindow;

- (instancetype) initWithFrame:(CGRect) frame
               titleUTF8String:(char *) title
                     styleMask:(NSUInteger) styleMask
                 graphicsHints:(SDLGraphicsHints) graphicsHints;

- (instancetype) initWithFrame:(CGRect) frame
               titleUTF8String:(char *) title
                     styleMask:(NSUInteger) styleMask;

// sharingWindow is retained. We will be able to share textures with it
- (instancetype) initWithFrame:(CGRect) frame
               titleUTF8String:(char *) title
                     styleMask:(NSUInteger) styleMask
                 graphicsHints:(SDLGraphicsHints) graphicsHints
                 sharingWindow:(id <UIOSWindow>) sharingWindow;

//
// The frame,framebufferSize is usually the same as
// os_windowFrame/os_framebufferSize. But during resize there will be a
// disparity, when events tell us the new size and the value is seemingly
// not update in glfw (X ?) yet. So these values are updated by events.
//
//
// these values get updated by the OS events, they are
// more up to date than os_windowFrame, during resize
//
// This method can be called from any thread
//
- (void) getOSWindowInfo:(struct UIOSWindowInfo *) info  MULLE_OBJC_THREADSAFE_METHOD;

//
// screen the windows is on (either fully or for the most part)
// if the window has been moved outside of any screens, this may return nil
// This method can be called from any thread
//
- (id <UIScreen>) screen                                 MULLE_OBJC_THREADSAFE_METHOD;
- (id <UIScreen>) screenOrPrimaryScreen:(BOOL) flag      MULLE_OBJC_THREADSAFE_METHOD;

// The shareID never changes for a Window
// This method can be called from any thread
//
- (NSInteger) shareID      MULLE_OBJC_THREADSAFE_METHOD;

// This method can be called from any thread
- (BOOL) shouldClose       MULLE_OBJC_THREADSAFE_METHOD;


//
// All defined in the protocol already
// All must be called from the mainThread unless specifically noted
//
- (void) os_destroyWindow;

- (void *) os_window                               MULLE_OBJC_THREADSAFE_METHOD;

- (CGPoint) os_windowPosition;
- (void) os_setWindowPosition:(CGPoint) position;
- (CGSize) os_windowSize;
- (void) os_setWindowSize:(CGSize) size;
- (CGRect) os_windowFrame;
- (void) os_setWindowFrame:(CGRect) rect;
- (void) os_setWindowSize:(CGSize) size;
- (void) os_setSwapInterval:(NSUInteger) value     MULLE_OBJC_THREADSAFE_METHOD;

- (CGPixelSize) os_framebufferSize;

- (CGVector) os_UIScale;

// bind GL context of the window to the current thread
// synonymous with activate
- (void) os_activateGraphicsContext       MULLE_OBJC_THREADSAFE_METHOD;
- (void) os_deactivateGraphicsContext     MULLE_OBJC_THREADSAFE_METHOD;
- (BOOL) os_tryActivateGraphicsContext    MULLE_OBJC_THREADSAFE_METHOD;
- (void) os_swapBuffers                            MULLE_OBJC_THREADSAFE_METHOD;

// Present a CPU-rendered RGBA frame (top row first) to the window surface.
// This is the software path used when the window has no GL context.
- (BOOL) os_presentRGBABytes:(void *) bytes
                        size:(CGPixelSize) size MULLE_OBJC_THREADSAFE_METHOD;

// This method can be called from any thread
- (void) os_requestClose                           MULLE_OBJC_THREADSAFE_METHOD;

// This method can be called from any thread
- (BOOL) os_windowShouldClose                      MULLE_OBJC_THREADSAFE_METHOD;

- (void) os_show;
- (void) os_hide;

// query function to check what context we got
- (char *) os_contextInfoUTF8String;
- (char *) os_windowInfoUTF8String;

- (void *) backendDevicePointer;

- (void) os_setTitleUTF8String:(char *) s   MULLE_UI_MAIN_THREAD_ONLY;

- (void) os_setCursor:(void *) cursor;

// Capture the cursor for gameplay (SDL_SetRelativeMouseMode: hidden, unlimited
// virtual movement). Pass NO to restore normal cursor behaviour.
// Note: while captured, locationInWindow in motion events is an unbounded
// virtual position, not a window-relative pixel coordinate. Use deltas
// between frames, not absolute values.
- (void) os_setCursorCaptured:(BOOL) captured;

//
// OS Pasteboard (Might need to be moved to UIApplication)
// prefix with os ?
- (char *) pasteboardCString;
- (void) setPasteboardCString:(char *) s;

//
// this checks "needsRefresh", if set to yes it unconditionally refreshes
// if no, it refrehes if the frameRate is not 0.0 or Async and refresh has
// been reached
//
- (mulle_relativetime_t) displayFrameIfNeeded:(mulle_absolutetime_t) now;


- (NSThread *) activeThread                        MULLE_OBJC_THREADSAFE_METHOD;

@end


MULLE_SDL_GLOBAL
void   SDLOSWindowEventDefaultCallback( SDLOSWindow *window, UIWindowEvent *event);
MULLE_SDL_GLOBAL
void   SDLOSWindowRetainedEventDefaultCallback( SDLOSWindow *window, UIEvent *retainedEvent);
