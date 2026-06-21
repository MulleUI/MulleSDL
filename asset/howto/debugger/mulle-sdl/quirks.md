<!-- keywords: mulle-sdl debugger quirks, main thread, refreshRate, retained events, sharingWindow, SDL3 -->

# quirks

## `SDLOSWindow`

- Debug builds call an empty `break_on_me()` inside `-initWithFrame:titleUTF8String:styleMask:graphicsHints:sharingWindow:`. That is the earliest stable breakpoint after `UIApplication` bootstrap and before SDL window creation.
- The default frame callback aborts after printing a sample callback. A crash there means no custom `frameCallback` was installed.
- `displayFrameIfNeeded:` is main-thread-only and does `os_activateGraphicsContext` -> `frameCallback` -> `os_swapBuffers` -> `os_deactivateGraphicsContext` itself.
- `setNeedsRefresh` is not just a flag flip; it also pushes an empty SDL event via `UIApplication` so the app wakes up.
- `os_requestClose` only queues `SDL_EVENT_WINDOW_CLOSE_REQUESTED`; `_windowShouldClose` flips later in `_windowCloseCallback`.
- `windowEventsCallback` receives autoreleased `UIWindowEvent` objects. `otherRetainedEventsCallback` receives retained input events and must balance ownership.
- During resize, cached `_windowInfo` is refreshed from events and can be ahead of `os_windowFrame` or `os_framebufferSize`.
- Most methods assert the main thread. The exceptions are the thread-safe methods explicitly marked in `src/SDLOSWindow.h`.

## `SDLOSScreen`

- `refreshRate` is seconds per frame. `demo/src/main-sdl-window.m` prints it with an `s` suffix for a reason.
- `+screenAtIndex:` builds a fresh autoreleased wrapper every call. Do not rely on pointer identity while debugging screen changes.
- On the SDL3 port, `os_contentScale` is fixed to `(1,1)`, `os_dpi` returns `96.0`, and `os_physicalSize` returns zero size.
- `os_isPrimaryScreen` is only `_displayIndex == 0`.

## `SDLOSGamepad`

- `+numberOfGamepads` can be larger than the number of usable local `SDLOSGamepad` objects because `-initWithOSGamepad:` can reject a device after opening it.
- The local filter rejects obvious non-gamepad devices by missing controls and by names like `LED`, `Mouse`, `Touchpad`, or `Keyboard`.
- `-os_pollGamepadInfo` is main-thread-only. `-getGamepadInfo:` is the thread-safe snapshot.
- Joystick buttons, hats, and axes are truncated to `UIGamepadInfo` maxima, and axis values are raw `value / 32767.0f` with no dead zone.

## Sharing and lifetime

- A `sharingWindow:` makes the new context inherit the first window's actual version and profile; requested hints can be rewritten.
- Shared-context setup uses `os_tryActivateGraphicsContext` on the sharing window. If that cannot activate, the failure is earlier than the frame callback.
- `UIApplication` only auto-finalizes windows it owns. The leak tests show the safe manual patterns: explicit `[window mullePerformFinalize]` or an autorelease pool that drains before `[app terminate]`.
