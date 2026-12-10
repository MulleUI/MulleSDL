# MulleSDL Library Documentation for AI
<!-- Keywords: SDL3, window, events, Objective-C, graphics, OpenGL -->

## 1. Introduction & Purpose

MulleSDL is an Objective-C wrapper around SDL3 that provides platform-independent window management and event handling for the MulleUI framework. It bridges SDL3's C API with Objective-C, providing the foundational platform code for **UIEvent** and **UIApplication** through categories. The library is responsible for managing **SDLOSWindow** instances (which can own one or more OS-level windows), screen information via **SDLOSScreen**, and gamepad input through **SDLOSGamepad**. Each SDLOSWindow has a graphics context (typically OpenGL) that will later be used by a CGContext for rendering. This is a core dependency within the MulleUI ecosystem, sitting between the low-level SDL3 library and the higher-level UIApplication framework.

## 2. Key Concepts & Design Philosophy

- **SDL3 Wrapper Philosophy:** MulleSDL wraps SDL3 functionality in Objective-C classes while maintaining access to raw SDL handles for advanced use cases. Methods prefixed with `os_` directly interact with SDL3 primitives.

- **Event-Driven Architecture:** The library translates SDL3 events into UIEvent/UIWindowEvent objects that conform to the MulleUI event system. Events are dispatched through callbacks or receiver objects.

- **Thread Safety:** Most window operations must run on the main thread. Thread-safe methods are explicitly marked with `MULLE_OBJC_THREADSAFE_METHOD`. The graphics context can be activated/deactivated from different threads using locking mechanisms.

- **Graphics Context Management:** Windows can share graphics contexts for texture sharing. The `sharingWindow` parameter enables resource sharing between windows. Graphics hints control OpenGL/OpenGL ES version and profile selection.

- **Lifecycle Management:** Objects follow standard Objective-C memory management. SDL windows must be finalized before `[UIApplication terminate]` is called, as the SDL context may be destroyed. Use autoreleasepool or explicit `mullePerformFinalize` for proper cleanup.

- **Frame Callbacks:** MulleSDL provides a low-level frame callback mechanism for rendering that does not automatically set up viewport or clear framebuffer—this gives applications full control over the rendering pipeline.

## 3. Core API & Data Structures

### 3.1. `SDLOSWindow.h` - Main Window Class

#### `@interface SDLOSWindow : NSObject <UIWindow, UIOSWindow>`

**Purpose:** Represents an OS-level window with an SDL3 window handle and OpenGL context. Manages window lifecycle, rendering, and event dispatch.

**Key Fields:**
- `void *_window`: SDL3 window handle (use `-os_window` accessor)
- `void *_context`: SDL_GLContext handle
- `struct UIOSWindowInfo _windowInfo`: Cached window information (frame, framebuffer size, UI scale)
- `struct UIInputState _inputState`: Current input state (keyboard, mouse)

**Lifecycle Functions:**
- `+ (BOOL) usesSoftwareGLES2` - YES if the library was built with the software GLES2 rendering backend
- `+ (instancetype) windowWithFrame:(CGRect) frame titleUTF8String:(char *) title styleMask:(NSUInteger) styleMask` - Create autoreleased window with default graphics hints
- `+ (instancetype) windowWithFrame:(CGRect) frame titleUTF8String:(char *) title styleMask:(NSUInteger) styleMask graphicsHints:(SDLGraphicsHints) graphicsHints` - Create window with specific OpenGL version/profile
- `+ (instancetype) windowWithFrame:(CGRect) frame titleUTF8String:(char *) title styleMask:(NSUInteger) styleMask graphicsHints:(SDLGraphicsHints) graphicsHints sharingWindow:(id <UIOSWindow>) sharingWindow` - Create window sharing context with another window
- `- (instancetype) initWithFrame:(CGRect) frame titleUTF8String:(char *) title styleMask:(NSUInteger) styleMask` - Initialize without explicit graphics hints
- `- (instancetype) initWithFrame:(CGRect) frame titleUTF8String:(char *) title styleMask:(NSUInteger) styleMask graphicsHints:(SDLGraphicsHints) graphicsHints` - Initialize with graphics configuration
- `- (instancetype) initWithFrame:(CGRect) frame titleUTF8String:(char *) title styleMask:(NSUInteger) styleMask graphicsHints:(SDLGraphicsHints) graphicsHints sharingWindow:(id <UIOSWindow>) sharingWindow` - Initialize with shared context
- `- (void) os_destroyWindow` - Destroy SDL window resources (must be called from main thread)

**Window Management:**
- `- (void *) os_window` - Get raw SDL3 window handle (thread-safe)
- `- (CGPoint) os_windowPosition` / `- (void) os_setWindowPosition:(CGPoint) position` - Get/set window position in screen coordinates
- `- (CGSize) os_windowSize` / `- (void) os_setWindowSize:(CGSize) size` - Get/set window content area size
- `- (CGRect) os_windowFrame` / `- (void) os_setWindowFrame:(CGRect) rect` - Get/set complete window frame (position + size)
- `- (CGPixelSize) os_framebufferSize` - Get pixel dimensions of framebuffer (may differ from window size on HiDPI displays)
- `- (CGVector) os_UIScale` - Get UI scaling factor (for HiDPI support)
- `- (void) os_show` / `- (void) os_hide` - Show/hide the window
- `- (void) os_setTitleUTF8String:(char *) s` - Set window title (main thread only)
- `- (void) os_setCursor:(void *) cursor` - Set the current cursor for the window
- `- (void) os_setCursorCaptured:(BOOL) captured` - Capture/release cursor for gameplay (SDL_SetRelativeMouseMode); while captured, motion event coordinates are unbounded virtual positions—use deltas, not absolute values
- `- (char *) os_contextInfoUTF8String` - Query the graphics context attributes as a string
- `- (char *) os_windowInfoUTF8String` - Query window information as a string
- `- (void *) backendDevicePointer` - Get the backend device pointer (e.g., D3D11 device)

**Graphics Context Operations (Thread-Safe):**
- `- (void) os_activateGraphicsContext` - Bind GL context to current thread (blocks if already active)
- `- (BOOL) os_tryActivateGraphicsContext` - Non-blocking version, returns YES on success
- `- (void) os_deactivateGraphicsContext` - Unbind GL context from current thread
- `- (void) os_swapBuffers` - Swap front and back buffers (present rendered frame)
- `- (BOOL) os_presentRGBABytes:(void *) bytes size:(CGPixelSize) size` - Present a CPU-rendered RGBA frame (top row first) to the window surface; the software path used when the window has no GL context (thread-safe)
- `- (void) os_setSwapInterval:(NSUInteger) value` - Set vsync mode (0=no vsync, 1=vsync)

**Event Management:**
- `@property( assign) id <UIEventReceiver> windowEventsReceiver` - Object receiving window events (resize, move, close) via `-handleEvent:` (event is autoreleased)
- `@property( assign) id <UIEventReceiver> eventsReceiver` - Object receiving retained input events via `-receiveRetainedEvent:` (event must be released by receiver)
- `@property( assign) SDLOSWindowEventCallback_t windowEventsCallback` - Function pointer for custom window event handling (default: `SDLOSWindowEventDefaultCallback`)
- `@property( assign) SDLOSWindowRetainedEventCallback_t otherRetainedEventsCallback` - Function pointer for custom input event handling (default: `SDLOSWindowRetainedEventDefaultCallback`)
- `@property( dynamic, assign) NSUInteger discardEventsMask` - Bitmask to filter unwanted events (thread-safe)

**Frame Rendering:**
- `@property( assign) UIOSWindowFrameCallback_t frameCallback` - Callback invoked to render each frame (no automatic viewport/clear)
- `@property( assign, dynamic) mulle_relativetime_t frameRate` - Target frame rate (0.0 = on-demand rendering)
- `- (mulle_relativetime_t) displayFrameIfNeeded:(mulle_absolutetime_t) now` - Check if frame needs refresh and display if necessary

**Information Queries (Thread-Safe):**
- `- (void) getOSWindowInfo:(struct UIOSWindowInfo *) info` - Get cached window info (frame, framebuffer, scale)
- `- (id <UIScreen>) screen` - Get the screen the window is currently on
- `- (id <UIScreen>) screenOrPrimaryScreen:(BOOL) flag` - Get screen, falling back to primary screen if flag is YES
- `- (NSInteger) shareID` - Get unique sharing context ID
- `- (BOOL) shouldClose` / `- (BOOL) os_windowShouldClose` - Check if window close was requested
- `- (void) os_requestClose` - Request window close (thread-safe)
- `- (NSThread *) activeThread` - Get the thread currently holding the graphics context

**Clipboard:**
- `- (char *) pasteboardCString` - Get clipboard text
- `- (void) setPasteboardCString:(char *) s` - Set clipboard text

**Properties:**
- `@property( assign, readonly) UIGraphicsBackend backend` - Graphics backend type (OpenGL, OpenGL ES, D3D11, etc.)
- `@property( assign, readonly) BOOL haveGraphicsContext` - Whether window has OpenGL context
- `@property( readonly, getter=isAntiAliasing) BOOL antiAliasing` - Whether MSAA is enabled
- `@property( assign) CGFloat scrollWheelSensitivity` - Mouse wheel sensitivity multiplier
- `@property( assign, getter=isScrollWheelNatural) BOOL scrollWheelNatural` - Natural vs. inverted scrolling
- `@property( assign) NSUInteger debuggingFlags` - Enable debug output (thread-safe)
- `@property( assign) id <UIWindow> parentWindow` - Parent window for child windows
- `@property( assign) BOOL uninitializedFramebuffer` - Flag to indicate framebuffer needs initialization
- `@property( assign, readonly) id <UIGraphicsContext> renderGraphicsContext` - The graphics context (currently always nil; a SDL graphics context subclass is feasible)
- `@property( assign, readonly) struct UIInputState inputState` - Current input state snapshot (thread-safe)
- `@property( assign, readonly) NSUInteger styleMask` - Window style mask used at creation

#### `#define SDLOSWindowStyleMaskDefault (0)`

**Purpose:** Default style mask value for window creation (no decoration, standard window).

#### `SDLGraphicsHints` (typedef to `UIOSWindowGraphicsHints`)

**Purpose:** Bitfield graphics context configuration for OpenGL/OpenGL ES version, profile, and API selection.

**Macro Presets (struct literals):**
- `SDLGraphicsHintsDefault` - System default (usually best choice)
- `SDLGraphicsHintsNone` - No graphics context (`{ .api = 1 }`)
- `SDLGraphicsHintsGL3` - OpenGL 3.x core profile (`{ .api = 3, .major = 3, .minor = 0 }`)
- `SDLGraphicsHintsGL3_2` - OpenGL 3.2 specific (`{ .api = 3, .major = 3, .minor = 2 }`)
- `SDLGraphicsHintsGLES2` - OpenGL ES 2.0 (`{ .api = 2, .major = 2, .minor = 0 }`)
- `SDLGraphicsHintsGLES3` - OpenGL ES 3.0 (`{ .api = 2, .major = 3, .minor = 0 }`)
- `SDLGraphicsHintsD3D11` - Direct3D 11 (`{ .api = 4, .major = 11, .minor = 0 }`)

**Helper Functions:**
- `SDLGraphicsHintsGetProfile(SDLGraphicsHints t)` / `SDLGraphicsHintsGetForward` / `SDLGraphicsHintsGetAPI` / `SDLGraphicsHintsGetAPILibrary` / `SDLGraphicsHintsGetMajor` / `SDLGraphicsHintsGetMinor` - Extract hint components
- `SDLGraphicsHintsBySettingProfile(SDLGraphicsHints t, int profile)` / `SDLGraphicsHintsBySettingForward` / `SDLGraphicsHintsBySettingAPI` / `SDLGraphicsHintsBySettingAPILibrary` - Modify specific hint components

#### Callback Types

- `typedef void (*SDLOSWindowEventCallback_t)(SDLOSWindow *window, UIWindowEvent *event)` - Window event callback
- `typedef void (*SDLOSWindowRetainedEventCallback_t)(SDLOSWindow *window, UIEvent *retainedEvent)` - Input event callback (event is retained, must be released by callback)

**Default Callbacks:**
- `MULLE_SDL_GLOBAL void SDLOSWindowEventDefaultCallback(SDLOSWindow *window, UIWindowEvent *event)` - Forwards to `windowEventsReceiver` (exported with `MULLE_SDL_GLOBAL`, a `MULLE_C_GLOBAL`/`extern` visibility macro)
- `MULLE_SDL_GLOBAL void SDLOSWindowRetainedEventDefaultCallback(SDLOSWindow *window, UIEvent *retainedEvent)` - Forwards to `eventsReceiver` (exported with `MULLE_SDL_GLOBAL`)

### 3.2. `SDLOSWindow+UIEvent.h` - Event Handling Category

#### `@interface SDLOSWindow(UIEvent)`

**Purpose:** Extends SDLOSWindow with SDL3 event initialization and polling.

**Core Operations:**
- `- (void) os_initWindowEvents` - Initialize window event handling (resize, move, close, focus)
- `- (void) os_initInputEvents` - Initialize input event handling (keyboard, mouse, controller)
- `- (void) os_finalizeWindowEvents` - Clean up window event handling
- `- (void) os_finalizeInputEvents` - Clean up input event handling
- `- (void) updateWindowInfo` - Update cached window information from SDL
- `- (NSUInteger) os_pressedKeys:(NSUInteger *) keys count:(NSUInteger) count` - Query currently pressed key codes

**Inline Helpers:**
- `NSUInteger mapModifierState(NSUInteger sdlModifiers)` - Convert SDL key modifier flags to UIEvent modifier flags
- `NSUInteger mapMouseButtons(int sdlState)` - Convert SDL mouse button state to UIEvent button flags

**Global Function:**
- `MULLE_SDL_GLOBAL void UIEventDispatchSDLEvent(SDL_Event *sdlEvent)` - Dispatch SDL event to appropriate window (exported with `MULLE_SDL_GLOBAL`)

### 3.3. `SDLOSScreen.h` - Screen/Monitor Information

#### `@interface SDLOSScreen : NSObject <UIScreen>`

**Purpose:** Represents a physical display/monitor with information about resolution, position, and refresh rate.

**Key Fields:**
- `NSUInteger _displayIndex` - SDL display index
- `struct UIScreenInfo _info` - Cached screen properties (thread-safe access)

**Lifecycle Functions:**
- `+ (NSUInteger) numberOfScreens` - Get count of connected displays
- `+ (id <UIScreen>) screenAtIndex:(NSUInteger) i` - Get screen object for display index
- `- (instancetype) initWithDisplayIndex:(NSUInteger) i` - Initialize with SDL display index

**Information Queries (Thread-Safe):**
- `@property( readonly) char *nameUTF8String` - Cached display name
- `- (CGRect) frame` - Screen bounds in points (UI coordinates)
- `- (CGRect) canvas` - Usable area excluding menu bars/taskbars
- `- (mulle_relativetime_t) refreshRate` - Display refresh rate in Hz
- `- (void) getScreenInfo:(struct UIScreenInfo *) info` - Get cached screen info structure

**OS-Level Queries (Main Thread):**
- `- (char *) os_nameUTF8String` - Query current display name from SDL
- `- (CGVector) os_contentScale` - DPI scaling factor (1.0 = 96 DPI, 2.0 = 192 DPI)
- `- (CGSize) os_physicalSize` - Physical display size in millimeters
- `- (CGFloat) os_dpi` - Dots per inch
- `- (CGPixelRect) os_canvas` - Usable area in pixels
- `- (CGPixelPoint) os_position` - Top-left corner position in pixels
- `- (BOOL) os_isPrimaryScreen` - Whether this is the primary display

### 3.4. `SDLOSGamepad.h` - Game Controller/Joystick Input

#### `@interface SDLOSGamepad : NSObject <UIGamepad>`

**Purpose:** Represents a game controller or joystick device. SDL automatically maps Xbox/PlayStation controllers to a standard layout.

**Key Fields:**
- `SDL_Joystick *_joystick` - SDL joystick handle
- `SDL_Gamepad *_controller` - SDL gamepad handle (if available)
- `int _deviceIndex` - SDL device index
- `struct UIGamepadInfo _info` - Current gamepad state (buttons, axes)
- `struct UIGamepadInfo _previousInfo` - Previous state for change detection

**Lifecycle Functions:**
- `+ (NSUInteger) numberOfGamepads` - Get count of connected gamepads
- `+ (id <UIGamepad>) gamepadAtOSIndex:(NSUInteger) i` - Get gamepad object for device index
- `+ (NSRange) osIndexRange` - Get valid range of device indices
- `- (instancetype) initWithOSGamepad:(void *) handle` - Initialize with SDL joystick handle

**Information Queries:**
- `@property( readonly) char *nameUTF8String` - Device name
- `@property( readonly) char *guidUTF8String` - Device GUID string
- `@property( readonly, dynamic) BOOL isJoystick` - Whether device is joystick (not game controller)
- `@property( readonly, dynamic) NSInteger osIndex` - SDL device index
- `- (void) getGamepadInfo:(struct UIGamepadInfo *) info` - Get current button/axis state (thread-safe)

**Polling:**
- `- (void) os_pollGamepadInfo` - Update gamepad state from SDL (main thread only)

**OS-Level Queries (Main Thread):**
- `- (char *) os_nameUTF8String` - Query device name
- `- (char *) os_guidUTF8String` - Query device GUID

### 3.5. `MulleSDL.h` - Umbrella Header & Version

**Purpose:** The main import header for the MulleSDL library. Includes all public headers and defines the library version.

**Version Define:**
- `#define MULLE_SDL_VERSION  ((0UL << 20) | (3 << 8) | 0)` - Major/Minor/Patch version of MulleSDL (currently 0.3.0)

### 3.6. `UIApplication+SDL.m` - SDL Integration Category

**Purpose:** Extends UIApplication with SDL3-specific initialization, event processing, and platform functions. Note: this category is declared only in the .m file (no separate header); its methods are called by the UIApplication framework.

**Initialization & Shutdown:**
- `+ (void) os_initialize` - Initialize SDL video subsystem (called automatically, disables SDL signal handlers for consistency with other backends)
- `+ (void) os_deinitialize` - Shutdown SDL (called on app termination)
- `- (void) os_init` - Initialize screens (enumerate and register displays)
- `- (void) os_finalize` - Finalize platform-specific resources

**Event Processing:**
- `- (void) os_waitEventsWithTimeout:(mulle_relativetime_t) timeout` - Wait for events with timeout (infinity, zero, or positive)
- `- (void) os_pollEvents` - Poll for pending events (non-blocking, drains all queued events)
- `- (void) os_sendEmptyEvent` - Push an empty event to wake up event loop (used to interrupt `os_waitEventsWithTimeout:`)

**Gamepad Polling:**
- `- (void) os_pollGamepads` - Poll all connected gamepads for updated state

**Cursor Management:**
- `- (void *) os_createStandardCursor:(UICursorStandardShape) shape` - Create a standard system cursor
- `- (void) os_destroyCursor:(void *) cursor` - Free a cursor handle

## 4. Performance Characteristics

- **Window Operations:** Most window operations (resize, move, show/hide) are O(1) but must run on the main thread due to SDL3 requirements.

- **Event Processing:** Event dispatch is O(1) per event. The event queue is processed in FIFO order. Event filtering via `discardEventsMask` is O(1) check per event. `os_pollEvents` drains the entire SDL event queue in one call.

- **Context Activation:** `os_activateGraphicsContext` uses locking and may block if context is active on another thread. `os_tryActivateGraphicsContext` is non-blocking. Context switching has OS-level overhead (typically microseconds).

- **Frame Rendering:** Frame rate limiting uses high-resolution timers. `displayFrameIfNeeded:` checks timestamps in O(1) and only renders if needed. Vsync (swap interval) provides hardware-level frame pacing.

- **Screen/Gamepad Queries:** Information is cached in local structures and protected by locks. Thread-safe getters are O(1) with minimal lock contention. Polling gamepad state queries SDL directly and is O(n) in number of buttons/axes.

- **Thread Safety:** Thread-safe methods use NSLock or atomic operations. Atomic operations (for flags, pointers) are lock-free. Properties marked `MULLE_OBJC_THREADSAFE_PROPERTY` use atomic getters/setters.

## 5. AI Usage Recommendations & Patterns

### Best Practices

- **Always initialize from main thread:** Create SDLOSWindow instances on the main thread. SDL3 requires main thread for window operations.

- **Use autoreleasepool for cleanup:** SDL windows must be finalized before `[UIApplication terminate]`. Wrap window creation/use in `@autoreleasepool` or call `-mullePerformFinalize` explicitly.

- **Prefer default graphics hints:** Use `SDLGraphicsHintsDefault` unless you have specific OpenGL version requirements. SDL will choose the best available context.

- **Set frame callback before rendering:** Always assign a `frameCallback` before calling `displayFrameIfNeeded:`. The default callback will abort.

- **Use context sharing for multi-window apps:** When creating multiple windows that share textures/resources, pass the first window as `sharingWindow:` parameter.

- **Poll input state vs. events:** Use `-os_pressedKeys:count:` for continuous input (game-style) and events for discrete actions (UI controls).

- **Thread-safe context management:** Call `os_activateGraphicsContext` before OpenGL calls from worker threads. Always pair with `os_deactivateGraphicsContext`.

### Common Pitfalls

- **Forgetting main thread requirement:** Calling non-thread-safe methods from worker threads will cause crashes or undefined behavior. Check for `MULLE_UI_MAIN_THREAD_ONLY` markers.

- **Not finalizing before terminate:** Failing to finalize windows before `[UIApplication terminate]` can prevent proper cleanup. Use autoreleasepool pattern from tests.

- **Assuming window size = framebuffer size:** On HiDPI displays, framebuffer size may be 2x or more larger than window size. Always use `os_framebufferSize` for viewport setup.

- **Releasing retained events:** Events received via `otherRetainedEventsCallback` or `eventsReceiver` are retained and must be released by the receiver. Window events via `windowEventsReceiver` are autoreleased.

- **Context activation deadlock:** Calling `os_activateGraphicsContext` from thread A while thread B holds context causes deadlock. Use `os_tryActivateGraphicsContext` for non-blocking activation.

- **Cursor capture caveat:** When cursor is captured via `os_setCursorCaptured:`, motion event `locationInWindow` values are unbounded virtual positions — use frame-to-frame deltas, not absolute coordinates.

### Idiomatic Usage

- **Event receiver pattern:** Implement `<UIEventReceiver>` protocol and set as `eventsReceiver` rather than using callbacks directly.

- **Conform to UIOSWindow protocol:** When writing cross-platform code, use `id <UIOSWindow>` type instead of `SDLOSWindow *` to allow GLFW/other backends.

- **Use `os_` prefix methods for platform code:** Methods prefixed with `os_` are platform-specific. Keep platform code isolated in categories or wrappers.

## 6. Integration Examples

### Example 1: Creating a Basic Window with Frame Callback

```c
#import <MulleSDL/MulleSDL.h>

static UIWindowDisplayBits   frameCallback( id <UIOSWindow> window_in)
{
   SDLOSWindow   *window;
   CGPixelSize   framebufferSize;

   window          = MULLE_OBJC_CLASS_CAST( SDLOSWindow, window_in);
   framebufferSize = [window os_framebufferSize];

   // Set viewport to full framebuffer
   glViewport( 0, 0, framebufferSize.width, framebufferSize.height);

   // Clear to black
   glClearColor( 0.0, 0.0, 0.0, 1.0);
   glClear( GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT);

   // TODO: Render scene here

   return( 1);  // 1 = continue animating, 0 = stop
}

int   main( void)
{
   UIApplication   *app;
   SDLOSWindow     *window;

   app = [UIApplication sharedInstance];

   @autoreleasepool
   {
      window = [SDLOSWindow windowWithFrame:CGRectMake( 100, 100, 800, 600)
                             titleUTF8String:"My Window"
                                   styleMask:0];

      [window setFrameCallback:frameCallback];
      [window os_setSwapInterval:1];  // Enable vsync
      [window os_show];

      // Initialize events
      [window os_initWindowEvents];
      [window os_initInputEvents];

      // Main loop would go here
      // [window displayFrameIfNeeded:mulle_absolutetime_now()];
   }

   [app terminate];
   return( 0);
}
```

### Example 2: Creating Windows with Shared OpenGL Context

```c
#import <MulleSDL/MulleSDL.h>

int   main( void)
{
   UIApplication   *app;
   SDLOSWindow     *window1;
   SDLOSWindow     *window2;

   app = [UIApplication sharedInstance];

   @autoreleasepool
   {
      // Create primary window with OpenGL 3.2 context
      window1 = [[[SDLOSWindow alloc] initWithFrame:CGRectMake( 0, 0, 400, 300)
                                    titleUTF8String:"Window 1"
                                          styleMask:0
                                      graphicsHints:SDLGraphicsHintsGL3_2] autorelease];

      // Create secondary window sharing context with window1
      window2 = [[[SDLOSWindow alloc] initWithFrame:CGRectMake( 450, 0, 400, 300)
                                    titleUTF8String:"Window 2"
                                          styleMask:0
                                      graphicsHints:SDLGraphicsHintsGL3_2
                                      sharingWindow:window1] autorelease];

      if( ! window2)
      {
         fprintf( stderr, "Failed to create sharing window\n");
         return( 1);
      }

      // Both windows can now share textures and buffers
      // Make sure to activate the correct context before GL calls
      [window1 os_show];
      [window2 os_show];
   }

   [app terminate];
   return( 0);
}
```

### Example 3: Multi-threaded Rendering

```c
#import <MulleSDL/MulleSDL.h>

static void   *renderThread( void *arg)
{
   SDLOSWindow   *window;

   window = (SDLOSWindow *) arg;

   // Activate context on this thread
   [window os_activateGraphicsContext];

   // Render loop
   for( int i = 0; i < 100; i++)
   {
      CGPixelSize   size;

      size = [window os_framebufferSize];
      glViewport( 0, 0, size.width, size.height);
      glClear( GL_COLOR_BUFFER_BIT);

      // TODO: Render frame

      [window os_swapBuffers];
      usleep( 16666);  // ~60 FPS
   }

   // Deactivate when done
   [window os_deactivateGraphicsContext];

   return( NULL);
}

int   main( void)
{
   UIApplication   *app;
   SDLOSWindow     *window;
   pthread_t       thread;

   app    = [UIApplication sharedInstance];
   window = [[[SDLOSWindow alloc] initWithFrame:CGRectMake( 0, 0, 800, 600)
                                titleUTF8String:"Threaded Rendering"
                                      styleMask:0] autorelease];

   [window os_show];

   // Spawn rendering thread
   pthread_create( &thread, NULL, renderThread, window);

   // Main thread can handle events here

   pthread_join( thread, NULL);
   [window mullePerformFinalize];

   [app terminate];
   return( 0);
}
```

### Example 4: Screen Enumeration

```c
#import <MulleSDL/MulleSDL.h>

int   main( void)
{
   UIApplication      *app;
   NSUInteger         i;
   NSUInteger         numScreens;
   id <UIScreen>      screen;
   struct UIScreenInfo   screenInfo;

   app = [UIApplication sharedInstance];

   // Enumerate screens
   numScreens = [SDLOSScreen numberOfScreens];
   printf( "Found %lu screens:\n", (unsigned long) numScreens);

   for( i = 0; i < numScreens; i++)
   {
      screen = [SDLOSScreen screenAtIndex:i];
      [screen getScreenInfo:&screenInfo];

      printf( "  Screen %lu: %s\n", (unsigned long) i,
              [(SDLOSScreen *) screen nameUTF8String]);
      printf( "    Frame: (%.0f, %.0f) %.0fx%.0f\n",
              screenInfo.frame.origin.x, screenInfo.frame.origin.y,
              screenInfo.frame.size.width, screenInfo.frame.size.height);
      printf( "    Refresh: %.2f Hz\n", screenInfo.refreshRate);
      printf( "    Scale: %.2fx%.2f\n",
              screenInfo.contentScale.dx, screenInfo.contentScale.dy);
   }

   [app terminate];
   return( 0);
}
```

### Example 5: Gamepad Input

```c
#import <MulleSDL/MulleSDL.h>

int   main( void)
{
   UIApplication        *app;
   NSUInteger           i;
   NSUInteger           numGamepads;
   id <UIGamepad>       gamepad;
   struct UIGamepadInfo info;

   app = [UIApplication sharedInstance];

   // Enumerate gamepads
   numGamepads = [SDLOSGamepad numberOfGamepads];
   printf( "Found %lu gamepads:\n", (unsigned long) numGamepads);

   for( i = 0; i < numGamepads; i++)
   {
      gamepad = [SDLOSGamepad gamepadAtOSIndex:i];
      printf( "  Gamepad %lu: %s\n", (unsigned long) i,
              [(SDLOSGamepad *) gamepad nameUTF8String]);

      // Poll state
      [(SDLOSGamepad *) gamepad os_pollGamepadInfo];
      [gamepad getGamepadInfo:&info];

      printf( "    Buttons: 0x%08X\n", info.buttons);
      printf( "    Left stick: (%.2f, %.2f)\n", info.leftX, info.leftY);
      printf( "    Right stick: (%.2f, %.2f)\n", info.rightX, info.rightY);
   }

   [app terminate];
   return( 0);
}
```

## 7. Dependencies

- **SDL3** (release-3.2.0) - Cross-platform multimedia library
- **MulleUIApplication** - High-level UI application framework (provides UIEvent, UIApplication, UIWindow, UIScreen, UIGamepad protocols)
- **mulle-objc-list** - Objective-C runtime tooling (no-header, no-link dependency)

### Platform Libraries (Optional, OS-Dependent)

**Linux/Unix:**
- GL, GLU, X11, Xrandr, Xxf86vm, Xinerama, Xcursor, Xext, Xfixes — X11 and OpenGL libraries

**macOS:**
- Cocoa, IOKit, CoreFoundation, CoreServices, CoreGraphics, Foundation, AppKit — macOS frameworks

**Note:** SDL3 itself depends on platform libraries. MulleSDL shields applications from these details.
