# MulleSDL Library Documentation for AI
<!-- Keywords: SDL2, window, events, Objective-C, graphics, OpenGL -->

## 1. Introduction & Purpose

MulleSDL is an Objective-C wrapper around SDL2 that provides platform-independent window management and event handling for the MulleUI framework. It bridges SDL2's C API with Objective-C, providing the foundational platform code for **UIEvent** and **UIApplication** through categories. The library is responsible for managing **SDLOSWindow** instances (which can own one or more OS-level windows), screen information via **SDLOSScreen**, and gamepad input through **SDLOSGamepad**. Each SDLOSWindow has a graphics context (typically OpenGL) that will later be used by a CGContext for rendering. This is a core dependency within the MulleUI ecosystem, sitting between the low-level SDL2 library and the higher-level UIApplication framework.

## 2. Key Concepts & Design Philosophy

- **SDL2 Wrapper Philosophy:** MulleSDL wraps SDL2 functionality in Objective-C classes while maintaining access to raw SDL handles for advanced use cases. Methods prefixed with `os_` directly interact with SDL2 primitives.
  
- **Event-Driven Architecture:** The library translates SDL2 events into UIEvent/UIWindowEvent objects that conform to the MulleUI event system. Events are dispatched through callbacks or receiver objects.

- **Thread Safety:** Most window operations must run on the main thread. Thread-safe methods are explicitly marked with `MULLE_OBJC_THREADSAFE_METHOD`. The graphics context can be activated/deactivated from different threads using locking mechanisms.

- **Graphics Context Management:** Windows can share graphics contexts for texture sharing. The `sharingWindow` parameter enables resource sharing between windows. Graphics hints control OpenGL/OpenGL ES version and profile selection.

- **Lifecycle Management:** Objects follow standard Objective-C memory management. SDL windows must be finalized before `[UIApplication terminate]` is called, as the SDL context may be destroyed. Use autoreleasepool or explicit `mullePerformFinalize` for proper cleanup.

- **Frame Callbacks:** MulleSDL provides a low-level frame callback mechanism for rendering that does not automatically set up viewport or clear framebuffer—this gives applications full control over the rendering pipeline.

## 3. Core API & Data Structures

### 3.1. `SDLOSWindow.h` - Main Window Class

#### `@interface SDLOSWindow : NSObject <UIWindow, UIOSWindow>`

**Purpose:** Represents an OS-level window with an SDL2 window handle and OpenGL context. Manages window lifecycle, rendering, and event dispatch.

**Key Fields:**
- `void *_window`: SDL window handle (use `os_window` accessor)
- `void *_context`: SDL_GLContext handle
- `_windowInfo`: Cached window information (frame, framebuffer size, UI scale)
- `_inputState`: Current input state (keyboard, mouse)

**Lifecycle Functions:**
- `+windowWithFrame:titleUTF8String:styleMask:` - Create autoreleased window with default graphics hints
- `+windowWithFrame:titleUTF8String:styleMask:graphicsHints:` - Create window with specific OpenGL version/profile
- `+windowWithFrame:titleUTF8String:styleMask:graphicsHints:sharingWindow:` - Create window sharing context with another window
- `-initWithFrame:titleUTF8String:styleMask:graphicsHints:` - Initialize window with graphics configuration
- `-os_destroyWindow` - Destroy SDL window resources (must be called from main thread)

**Window Management:**
- `-os_windowPosition` / `-os_setWindowPosition:` - Get/set window position in screen coordinates
- `-os_windowSize` / `-os_setWindowSize:` - Get/set window content area size
- `-os_windowFrame` / `-os_setWindowFrame:` - Get/set complete window frame (position + size)
- `-os_framebufferSize` - Get pixel dimensions of framebuffer (may differ from window size on HiDPI displays)
- `-os_UIScale` - Get UI scaling factor (for HiDPI support)
- `-os_show` / `-os_hide` - Show/hide the window
- `-os_setTitleUTF8String:` - Set window title (main thread only)

**Graphics Context Operations (Thread-Safe):**
- `-os_activateGraphicsContext` - Bind GL context to current thread (blocks if already active)
- `-os_tryActivateGraphicsContext` - Non-blocking version, returns YES on success
- `-os_deactivateGraphicsContext` - Unbind GL context from current thread
- `-os_swapBuffers` - Swap front and back buffers (present rendered frame)
- `-os_setSwapInterval:` - Set vsync mode (0=no vsync, 1=vsync)

**Event Management:**
- `@property windowEventsReceiver` - Object receiving window events (resize, move, close) via `-handleWindowEvent:`
- `@property eventsReceiver` - Object receiving retained input events via `-receiveRetainedEvent:`
- `@property windowEventsCallback` - Function pointer for custom window event handling
- `@property otherRetainedEventsCallback` - Function pointer for custom input event handling
- `@property discardEventsMask` - Bitmask to filter unwanted events (thread-safe)
- `-os_initEvents` - Initialize event handling (convenience for window and input events)
- `-os_pollInputState:` - Poll current keyboard/mouse state

**Frame Rendering:**
- `@property frameCallback` - Callback invoked to render each frame (no automatic viewport/clear)
- `@property frameRate` - Target frame rate (0.0 = on-demand rendering)
- `-displayFrameIfNeeded:` - Check if frame needs refresh and display if necessary

**Information Queries (Thread-Safe):**
- `-getOSWindowInfo:` - Get cached window info (frame, framebuffer, scale)
- `-screen` - Get the screen the window is currently on
- `-shareID` - Get unique sharing context ID
- `-shouldClose` / `-os_windowShouldClose` - Check if window close was requested
- `-os_requestClose` - Request window close (thread-safe)

**Properties:**
- `@property haveGraphicsContext` - Whether window has OpenGL context
- `@property backend` - Graphics backend type (OpenGL, OpenGL ES, etc.)
- `@property antiAliasing` - Whether MSAA is enabled
- `@property scrollWheelSensitivity` - Mouse wheel sensitivity multiplier
- `@property scrollWheelNatural` - Natural vs. inverted scrolling
- `@property debuggingFlags` - Enable debug output (thread-safe)

#### `enum SDLGraphicsHints`

**Purpose:** Encoded graphics context configuration for OpenGL/OpenGL ES version, profile, and API selection.

**Constants:**
- `SDL_DEFAULT_CONTEXT` (0) - System default (usually best choice)
- `SDL_NO_CONTEXT` - No graphics context
- `SDL_GL3_CONTEXT` - OpenGL 3.x core profile
- `SDL_GL3_2_CONTEXT` - OpenGL 3.2 specific
- `SDL_GLES2_CONTEXT` - OpenGL ES 2.0
- `SDL_GLES3_CONTEXT` - OpenGL ES 3.0

**Helper Functions:**
- `SDLGraphicsHintsMake(profile, forward, api, lib, major, minor)` - Create custom hints
- `SDLGraphicsHintsGetProfile/Forward/API/APILibrary/Major/Minor()` - Extract hint components
- `SDLGraphicsHintsBySettingProfile/Forward/API/APILibrary()` - Modify specific hint components

#### Callback Types

- `typedef void (*SDLOSWindowEventCallback_t)(SDLOSWindow *window, UIWindowEvent *event)` - Window event callback
- `typedef void (*SDLOSWindowRetainedEventCallback_t)(SDLOSWindow *window, UIEvent *retainedEvent)` - Input event callback (event is retained, must be released by callback)

**Default Callbacks:**
- `SDLOSWindowEventDefaultCallback` - Forwards to `windowEventsReceiver`
- `SDLOSWindowRetainedEventDefaultCallback` - Forwards to `eventsReceiver`

### 3.2. `SDLOSWindow+UIEvent.h` - Event Handling Category

#### `@interface SDLOSWindow(UIEvent)`

**Purpose:** Extends SDLOSWindow with SDL2 event initialization and polling.

**Core Operations:**
- `-os_initEvents` - Convenience method calling both `-os_initWindowEvents` and `-os_initInputEvents`
- `-os_initWindowEvents` - Initialize window event handling (resize, move, close, focus)
- `-os_initInputEvents` - Initialize input event handling (keyboard, mouse, controller)
- `-os_finalizeEvents` - Clean up event handling
- `-updateWindowInfo` - Update cached window information from SDL
- `-os_pollInputState:` - Poll current input state without events

**Global Function:**
- `void UIEventDispatchSDLEvent(SDL_Event *sdlEvent)` - Dispatch SDL event to appropriate window

### 3.3. `SDLOSScreen.h` - Screen/Monitor Information

#### `@interface SDLOSScreen : NSObject <UIScreen>`

**Purpose:** Represents a physical display/monitor with information about resolution, position, and refresh rate.

**Key Fields:**
- `NSUInteger _displayIndex` - SDL display index
- `struct UIScreenInfo _info` - Cached screen properties

**Lifecycle Functions:**
- `+numberOfScreens` - Get count of connected displays
- `+screenAtIndex:` - Get screen object for display index
- `-initWithDisplayIndex:` - Initialize with SDL display index

**Information Queries (Thread-Safe):**
- `-nameUTF8String` - Display name
- `-getScreenInfo:` - Get cached screen info structure
- `-frame` - Screen bounds in points (UI coordinates)
- `-canvas` - Usable area excluding menu bars/taskbars
- `-refreshRate` - Display refresh rate in Hz

**OS-Level Queries (Main Thread):**
- `-os_nameUTF8String` - Query current display name from SDL
- `-os_contentScale` - DPI scaling factor (1.0 = 96 DPI, 2.0 = 192 DPI)
- `-os_physicalSize` - Physical display size in millimeters
- `-os_dpi` - Dots per inch
- `-os_canvas` - Usable area in pixels
- `-os_position` - Top-left corner position in pixels
- `-os_isPrimaryScreen` - Whether this is the primary display

### 3.4. `SDLOSGamepad.h` - Game Controller/Joystick Input

#### `@interface SDLOSGamepad : NSObject <UIGamepad>`

**Purpose:** Represents a game controller or joystick device. SDL automatically maps Xbox/PlayStation controllers to a standard layout.

**Key Fields:**
- `SDL_Joystick *_joystick` - SDL joystick handle
- `SDL_GameController *_controller` - SDL game controller handle (if supported)
- `int _deviceIndex` - SDL device index
- `struct UIGamepadInfo _info` - Current gamepad state (buttons, axes)
- `struct UIGamepadInfo _previousInfo` - Previous state for change detection

**Lifecycle Functions:**
- `+numberOfGamepads` - Get count of connected gamepads
- `+gamepadAtOSIndex:` - Get gamepad object for device index
- `+osIndexRange` - Get valid range of device indices
- `-initWithOSGamepad:` - Initialize with SDL joystick handle

**Information Queries:**
- `@property nameUTF8String` - Device name (readonly)
- `@property guidUTF8String` - Device GUID string (readonly)
- `@property isJoystick` - Whether device is joystick (not game controller)
- `@property osIndex` - SDL device index (readonly)
- `-getGamepadInfo:` - Get current button/axis state (thread-safe)

**Polling:**
- `-os_pollGamepadInfo` - Update gamepad state from SDL (main thread only)

**OS-Level Queries (Main Thread):**
- `-os_nameUTF8String` - Query device name
- `-os_guidUTF8String` - Query device GUID

### 3.5. `UIApplication+SDL.m` - SDL Integration Category

**Purpose:** Extends UIApplication with SDL-specific initialization and platform functions.

**Key Methods:**
- `+os_initialize` - Initialize SDL video subsystem (called automatically)
- `+os_deinitialize` - Shutdown SDL (called on app termination)
- `-os_init` - Initialize screens (enumerate displays)
- `-os_createStandardCursor:` - Create standard cursor shape
- `-os_destroyCursor:` - Free cursor handle

## 4. Performance Characteristics

- **Window Operations:** Most window operations (resize, move, show/hide) are O(1) but must run on the main thread due to SDL2 requirements.

- **Event Processing:** Event dispatch is O(1) per event. The event queue is processed in FIFO order. Event filtering via `discardEventsMask` is O(1) check per event.

- **Context Activation:** `os_activateGraphicsContext` uses locking and may block if context is active on another thread. `os_tryActivateGraphicsContext` is non-blocking. Context switching has OS-level overhead (typically microseconds).

- **Frame Rendering:** Frame rate limiting uses high-resolution timers. `displayFrameIfNeeded:` checks timestamps in O(1) and only renders if needed. Vsync (swap interval) provides hardware-level frame pacing.

- **Screen/Gamepad Queries:** Information is cached in local structures and protected by locks. Thread-safe getters are O(1) with minimal lock contention. Polling gamepad state queries SDL directly and is O(n) in number of buttons/axes.

- **Thread Safety:** Thread-safe methods use NSLock or atomic operations. Atomic operations (for flags, pointers) are lock-free. Properties marked `MULLE_OBJC_THREADSAFE_PROPERTY` use atomic getters/setters.

## 5. AI Usage Recommendations & Patterns

### Best Practices

- **Always initialize from main thread:** Create SDLOSWindow instances on the main thread. SDL2 requires main thread for window operations.

- **Use autoreleasepool for cleanup:** SDL windows must be finalized before `[UIApplication terminate]`. Wrap window creation/use in `@autoreleasepool` or call `-mullePerformFinalize` explicitly.

- **Prefer default graphics hints:** Use `SDL_DEFAULT_CONTEXT` unless you have specific OpenGL version requirements. SDL will choose the best available context.

- **Set frame callback before rendering:** Always assign a `frameCallback` before calling `displayFrameIfNeeded:`. The default callback will abort.

- **Use context sharing for multi-window apps:** When creating multiple windows that share textures/resources, pass the first window as `sharingWindow:` parameter.

- **Poll input state vs. events:** Use `-os_pollInputState:` for continuous input (game-style) and events for discrete actions (UI controls).

- **Thread-safe context management:** Call `os_activateGraphicsContext` before OpenGL calls from worker threads. Always pair with `os_deactivateGraphicsContext`.

### Common Pitfalls

- **Forgetting main thread requirement:** Calling non-thread-safe methods from worker threads will cause crashes or undefined behavior. Check for `MULLE_UI_MAIN_THREAD_ONLY` markers.

- **Not finalizing before terminate:** Failing to finalize windows before `[UIApplication terminate]` can prevent proper cleanup. Use autoreleasepool pattern from tests.

- **Assuming window size = framebuffer size:** On HiDPI displays, framebuffer size may be 2x or more larger than window size. Always use `os_framebufferSize` for viewport setup.

- **Releasing retained events:** Events received via `otherRetainedEventsCallback` or `eventsReceiver` are retained and must be released by the receiver. Window events via `windowEventsReceiver` are autoreleased.

- **Context activation deadlock:** Calling `os_activateGraphicsContext` from thread A while thread B holds context causes deadlock. Use `os_tryActivateGraphicsContext` for timeout-based activation.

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
      [window os_initEvents];
      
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
      window1 = [SDLOSWindow windowWithFrame:CGRectMake( 0, 0, 400, 300)
                             titleUTF8String:"Window 1"
                                   styleMask:0
                               graphicsHints:SDL_GL3_2_CONTEXT];
      
      // Create secondary window sharing context with window1
      window2 = [SDLOSWindow windowWithFrame:CGRectMake( 450, 0, 400, 300)
                             titleUTF8String:"Window 2"
                                   styleMask:0
                               graphicsHints:SDL_GL3_2_CONTEXT
                               sharingWindow:window1];
      
      if( !window2)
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
   window = [SDLOSWindow windowWithFrame:CGRectMake( 0, 0, 800, 600)
                          titleUTF8String:"Threaded Rendering"
                                styleMask:0];
   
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

### Example 4: Screen and Input Polling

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

- **SDL2** - Cross-platform multimedia library (version 2.28.3 or compatible)
- **MulleUIApplication** - High-level UI application framework (provides UIEvent, UIApplication, UIWindow protocols)
- **mulle-objc-list** - Objective-C runtime support

### Platform Libraries (Optional, OS-Dependent)

**Linux/Unix:**
- GL, GLU, X11, Xrandr, Xxf86vm, Xinerama, Xcursor, Xext, Xfixes - X11 and OpenGL libraries

**macOS:**
- Cocoa, IOKit, CoreFoundation, CoreServices, CoreGraphics, Foundation, AppKit - macOS frameworks

**Note:** SDL2 itself depends on platform libraries. MulleSDL shields applications from these details.
