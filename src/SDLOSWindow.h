//
// Copyright (c) 2021 Nat!, Mulle kybernetiK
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

//   3         2         1         0
//  10987654321098765432109876543210
//
//  ppfaaallMMMMMMMMmmmmmmmmmmmmmmmm
//  77776666555544443333222211110000
//
// profile : SDL_OPENGL_PROFILE          (0=any, 1=core, 2=compat)
// forward : SDL_OPENGL_FORWARD_COMPAT   (0=NO, 1=YES)
// api     : SDL_CLIENT_API              (0=default, 1=NONE, 2=OpenGLES, 3=OpenGL)
// lib     : SDL_CONTEXT_CREATION_API    (0=default, 1=native, 2=egl, 3=mesa)
// major   : SDL_CONTEXT_VERSION_MAJOR
// minor   : SDL_CONTEXT_VERSION_MINOR

#define SDLGraphicsHintsMake( profile, forward, api, lib, major, minor) \
  ((((profile) & 0x3) << 30)  | \
   (((forward) & 0x1) << 29)  | \
   (((api)     & 0x7) << 26)  | \
   (((lib)     & 0x3) << 24)  | \
   (((major)   & 0xFF) << 16) | \
    ((minor)   & 0xFFFF))

//
// SDL_DEFAULT_CONTEXT is often the best choice
//
typedef NS_ENUM( NSUInteger, SDLGraphicsHints)
{
   SDL_DEFAULT_CONTEXT = 0,
   SDL_NO_CONTEXT      = SDLGraphicsHintsMake( 0, 0, 1, 0, 0, 0),
   SDL_GL3_CONTEXT     = SDLGraphicsHintsMake( 0, 0, 3, 0, 3, 0),
   SDL_GL3_2_CONTEXT   = SDLGraphicsHintsMake( 0, 0, 3, 0, 3, 2),
   SDL_GLES2_CONTEXT   = SDLGraphicsHintsMake( 0, 0, 2, 0, 2, 0),
   SDL_GLES3_CONTEXT   = SDLGraphicsHintsMake( 0, 0, 2, 0, 3, 0),
   SDL_D3D11_CONTEXT   = SDLGraphicsHintsMake( 0, 0, 4, 0, 11, 0)   // api=4 means D3D11
};


static inline int SDLGraphicsHintsGetProfile( SDLGraphicsHints t)
{
   return( (t >> 30) & 0x3);
}

static inline int SDLGraphicsHintsGetForward( SDLGraphicsHints t)
{
   return( (t >> 29) & 0x1);
}

static inline int SDLGraphicsHintsGetAPI( SDLGraphicsHints t)
{
   return( (t >> 26) & 0x7);
}

static inline int SDLGraphicsHintsGetAPILibrary( SDLGraphicsHints t)
{
   return( (t >> 24) & 0x3);
}

static inline int SDLGraphicsHintsGetMajor( SDLGraphicsHints t)
{
   return( (t >> 16) & 0xFF);
}

static inline int SDLGraphicsHintsGetMinor( SDLGraphicsHints t)
{
   return( t & 0xFFFF);
}


static inline int SDLGraphicsHintsBySettingProfile( SDLGraphicsHints t, int profile)
{
   return( SDLGraphicsHintsMake( profile,
                                  SDLGraphicsHintsGetForward( t),
                                  SDLGraphicsHintsGetAPI( t),
                                  SDLGraphicsHintsGetAPILibrary( t),
                                  SDLGraphicsHintsGetMajor( t),
                                  SDLGraphicsHintsGetMinor( t)));
}


static inline int   SDLGraphicsHintsBySettingForward( SDLGraphicsHints t, int forward)
{
   return( SDLGraphicsHintsMake( SDLGraphicsHintsGetProfile( t),
                                  forward,
                                  SDLGraphicsHintsGetAPI( t),
                                  SDLGraphicsHintsGetAPILibrary( t),
                                  SDLGraphicsHintsGetMajor( t),
                                  SDLGraphicsHintsGetMinor( t)));
}

static inline int   SDLGraphicsHintsBySettingAPI( SDLGraphicsHints t, int api)
{
   return( SDLGraphicsHintsMake( SDLGraphicsHintsGetProfile( t),
                                  SDLGraphicsHintsGetForward( t),
                                  api,
                                  SDLGraphicsHintsGetAPILibrary( t),
                                  SDLGraphicsHintsGetMajor( t),
                                  SDLGraphicsHintsGetMinor( t)));
}

static inline int   SDLGraphicsHintsBySettingAPILibrary( SDLGraphicsHints t, int library)
{
   return( SDLGraphicsHintsMake( SDLGraphicsHintsGetProfile( t),
                                  SDLGraphicsHintsGetForward( t),
                                  SDLGraphicsHintsGetAPI( t),
                                  library,
                                  SDLGraphicsHintsGetMajor( t),
                                  SDLGraphicsHintsGetMinor( t)));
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

   struct UIInputState      _inputState;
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
@property( assign, readonly) struct UIInputState        inputState;


+ (instancetype) windowWithFrame:(CGRect) frame
                 titleUTF8String:(char *) title
                       styleMask:(NSUInteger) styleMask
                   graphicsHints:(SDLGraphicsHints) graphicsHints;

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
- (id <UIScreen>) screen;
- (id <UIScreen>) screenOrPrimaryScreen:(BOOL) flag;

// The shareID never changes for a Window
// This method can be called from any thread
//
- (NSInteger) shareID;

// This method can be called from any thread
- (BOOL) shouldClose;


//
// All defined in the protocol already
// All must be called from the mainThread unless specifically noted
//
- (void) os_destroyWindow;

- (void *) os_window;         // SDL window, use this for glfw functions
                              // this is NOT the WIN32 handle

- (CGPoint) os_windowPosition;
- (void) os_setWindowPosition:(CGPoint) position;
- (CGSize) os_windowSize;
- (void) os_setWindowSize:(CGSize) size;
- (CGRect) os_windowFrame;
- (void) os_setWindowFrame:(CGRect) rect;
- (void) os_setWindowSize:(CGSize) size;
- (void) os_setSwapInterval:(NSUInteger) value;

- (CGPixelSize) os_framebufferSize;

- (CGVector) os_UIScale;

// bind GL context of the window to the current thread
// synonymous with activate
- (void) os_activateGraphicsContext       MULLE_OBJC_THREADSAFE_METHOD;
- (void) os_deactivateGraphicsContext     MULLE_OBJC_THREADSAFE_METHOD;
- (BOOL) os_tryActivateGraphicsContext    MULLE_OBJC_THREADSAFE_METHOD;
- (void) os_swapBuffers;

// This method can be called from any thread
- (void) os_requestClose;

// This method can be called from any thread
- (BOOL) os_windowShouldClose;

- (void) os_show;
- (void) os_hide;

// query function to check what context we got
- (char *) os_contextInfoUTF8String;
- (char *) os_windowInfoUTF8String;

- (void *) backendDevicePointer;

- (void) os_setTitleUTF8String:(char *) s   MULLE_UI_MAIN_THREAD_ONLY;

- (void) os_setCursor:(void *) cursor;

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


- (NSThread *) activeThread;

@end


void   SDLOSWindowEventDefaultCallback( SDLOSWindow *window, UIWindowEvent *event);
void   SDLOSWindowRetainedEventDefaultCallback( SDLOSWindow *window, UIEvent *retainedEvent);
