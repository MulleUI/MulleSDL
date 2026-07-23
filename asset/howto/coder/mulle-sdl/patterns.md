<!-- keywords: mulle-sdl patterns, frameCallback, SDLGraphicsHintsNone, sharingWindow, screenAtIndex, gamepadAtOSIndex, os_setCursorCaptured -->

# patterns

## Bootstrap the SDL-backed app and window

Start with `UIApplication`, then create `SDLOSWindow`, configure callbacks, and hand the window to the app:

```objective-c
UIApplication   *app;
SDLOSWindow     *window;

app = [UIApplication sharedInstance];

window = [SDLOSWindow windowWithFrame:CGRectMake( 0, 0, 640, 480)
                        titleUTF8String:"Demo"
                              styleMask:UIWindowStyleResizable
                          graphicsHints:SDLGraphicsHintsDefault];

[window setFrameCallback:frameCallback];
[window setFrameRate:UIWindowFrameRateAsync];
[app addWindow:window];
```

This is the common shape in `demo/src/main-sdl-window.m` and `demo/src/main-sdl-triangle-opengles.m`.

## Use framebuffer size inside the frame callback

The local callback contract is "bind context, draw, swap later". Set the viewport from pixel framebuffer size, not logical window size:

```objective-c
static UIWindowDisplayBits   frameCallback( id <UIOSWindow> window_in)
{
   SDLOSWindow   *window;
   CGPixelSize   framebufferSize;

   window = MULLE_OBJC_CLASS_CAST( SDLOSWindow, window_in);
   framebufferSize = [window os_framebufferSize];
   glViewport( 0, 0, framebufferSize.width, framebufferSize.height);
   glClear( GL_COLOR_BUFFER_BIT);
   return( 0);
}
```

That is the local happy path shown in `src/SDLOSWindow.m` and `demo/src/main-sdl-window.m`.

## Initialize GL state under an activated context

Do one-time GL setup between `os_activateGraphicsContext` and `os_deactivateGraphicsContext`, then let the frame callback do steady-state rendering:

```objective-c
[window os_activateGraphicsContext];
{
   [window os_setSwapInterval:1];
   init_scene();
}
[window os_deactivateGraphicsContext];

[window setFrameCallback:display];
```

`demo/src/main-sdl-triangle-opengles.m` and `demo/src/main-sdl-texture.m` both use this split.

## Build an event-only window with no graphics context

If you only want platform events, pass `SDLGraphicsHintsNone` and install both callback families:

```objective-c
window = [[[SDLOSWindow alloc] initWithFrame:CGRectMake( 0, 0, 500, 500)
                              titleUTF8String:"Demo"
                                    styleMask:UIWindowStyleResizable
                                graphicsHints:SDLGraphicsHintsNone] autorelease];

[window setWindowEventsCallback:receiveWindowEvents];
[window setOtherRetainedEventsCallback:otherRetainedEventsCallback];
```

This is the pattern in `demo/src/main-sdl-events.m`. Guard GL work on whether a context was requested.

## Release retained input events yourself

`otherRetainedEventsCallback` receives ownership:

```objective-c
static void   otherRetainedEventsCallback( SDLOSWindow *window, UIEvent *event)
{
   mulle_printf( "%@\n", [event class]);
   [event release];
}
```

Do not mirror the window-event callback shape here. `demo/src/main-sdl-events.m` shows the required release.

## Drive redraws from events or timers

For resize/refresh-driven rendering, call `displayFrameIfNeeded:` after updating any GL state:

```objective-c
case UIWindowEventTypeResize :
case UIWindowEventTypeFramebufferResize :
   size = [window os_framebufferSize];
   reshape( size.width, size.height);
   break;
}

[window displayFrameIfNeeded:mulle_absolutetime_now()];
```

See `demo/src/main-sdl-texture.m`. This keeps redraw decisions inside the window's pacing logic.

## Share graphics resources by constructing the second window from the first

The local sharing test keeps the first window alive, then passes it as `sharingWindow:` when building the second:

```objective-c
window0 = [[[SDLOSWindow alloc] initWithFrame:CGRectMake( 0, 0, 128, 128)
                               titleUTF8String:"Foo"
                                     styleMask:UIWindowStyleBare|UIWindowStyleHidden] autorelease];

window1 = [[[SDLOSWindow alloc] initWithFrame:CGRectMake( 128, 0, 128, 128)
                               titleUTF8String:"Bar"
                                     styleMask:UIWindowStyleBare|UIWindowStyleHidden
                                 graphicsHints:SDLGraphicsHintsDefault
                                 sharingWindow:window0] autorelease];
```

Use `test/15-sdl/share.m` as the local reference shape.

## Read monitor data through cached `UIScreenInfo`

For per-screen metadata, enumerate through the app and copy the cached info struct:

```objective-c
id <UIScreen>         screen;
struct UIScreenInfo   info;
NSUInteger            i;

for( i = 0; (screen = [app screenAtIndex:i]); i++)
{
   [screen getScreenInfo:&info];
}
```

`demo/src/main-sdl-window.m` uses this. Prefer `getScreenInfo:` when you need a consistent snapshot.

## Poll gamepads on the main thread, then copy state out

`SDLOSGamepad` updates SDL state on demand and stores a lock-protected copy:

```objective-c
id <UIGamepad>         gamepad;
struct UIGamepadInfo   info;

gamepad = [SDLOSGamepad gamepadAtOSIndex:i];
if( gamepad)
{
   [gamepad os_pollGamepadInfo];
   [gamepad getGamepadInfo:&info];
}
```

The polling side is main-thread-only in `src/SDLOSGamepad.h`; the copied snapshot is the safe value to pass around afterward.

## Capture cursor for relative mouse input

`os_setCursorCaptured:` hides the cursor and enables unbounded virtual movement. Read motion deltas, not absolute location:

```objective-c
[window os_setCursorCaptured:YES];
```

While captured, `locationInWindow` in mouse-motion events is a virtual unbounded position. Track cumulative motion by summing deltas from each event:

```objective-c
static void   otherRetainedEventsCallback( SDLOSWindow *window, UIEvent *event)
{
   if( [event eventType] == UIEventTypeMouse)
   {
      UIMouseEvent   *me = (UIMouseEvent *) event;
      CGPoint        delta;

      delta = [me delta];
      // accumulate delta.x, delta.y for camera/rotation
   }
   [event release];
}
```

`src/SDLOSWindow.h` documents the virtual position caveat. Call `os_setCursorCaptured:NO` to restore normal cursor behavior.
