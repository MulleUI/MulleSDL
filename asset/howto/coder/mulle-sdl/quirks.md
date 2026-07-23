<!-- keywords: mulle-sdl quirks, main thread, refreshRate, retained events, sharingWindow, SDL3, os_setCursorCaptured, renderGraphicsContext, discardEventsMask -->

# quirks

## `SDLOSWindow`

- Most `SDLOSWindow` methods are main-thread-only. Only the methods explicitly marked thread-safe in `src/SDLOSWindow.h` are safe off the main thread.
- A window without a custom `frameCallback` aborts. The default callback in `src/SDLOSWindow.m` is a hard failure, not a placeholder renderer.
- The frame callback does not set viewport or clear the framebuffer for you. The demos always do both explicitly.
- `displayFrameIfNeeded:` activates the graphics context, calls the frame callback, then swaps buffers. Do not swap again inside your callback.
- `windowEventsCallback` receives autoreleased `UIWindowEvent` objects, but `otherRetainedEventsCallback` receives a retained `UIEvent` and must release it.
- `os_requestClose` does not close directly; it pushes an SDL close-request event into the queue.
- Use cached window info for resize-sensitive decisions. `src/SDLOSWindow.h` and `src/SDLOSWindow+UIEvent.m` both document that raw OS frame queries can lag behind during resize.
- `setNeedsRefresh` wakes `UIApplication` by pushing an empty SDL event. If you bypass that path, the app can sleep past your redraw request.
- `renderGraphicsContext` is always nil. There is no SDL graphics context subclass yet.
- `discardEventsMask` is thread-safe and can be set from any thread. Useful for filtering events during background processing.
- While cursor is captured via `os_setCursorCaptured:`, `locationInWindow` in motion events is an unbounded virtual position, not a window-relative pixel coordinate. Use deltas between frames, not absolute values.

## Context creation and sharing

- `SDLGraphicsHintsNone` means "window with no graphics context", not "default GL context". `demo/src/main-sdl-events.m` uses it for event-only behavior.
- Shared contexts inherit the first window's real version/profile. `src/SDLOSWindow.m` will warn and overwrite mismatched requested hints when a `sharingWindow:` is active.
- On macOS, the demo explicitly combines `UIWindowOpenGLCoreProfile` and `UIWindowOpenGLForward` for the core-profile path in `demo/src/main-sdl-triangle-opengles.m`.
- `SDLOSWindow` instances created manually are not magically reaped by app shutdown. Finalize them before `[UIApplication terminate]`, or keep them inside an autorelease pool as in `test/15-sdl/share.m`.

## `SDLOSScreen`

- `refreshRate` is stored as a frame period in seconds, not Hertz. `demo/src/main-sdl-window.m` prints it as seconds, and `src/SDLOSScreen.m` computes `1.0 / mode.refresh_rate`.
- The current SDL3 port hardcodes or degrades several physical-display values: `os_contentScale` returns `1,1`, `os_dpi` returns `96.0`, and `os_physicalSize` returns zero size.
- `screenAtIndex:` constructs a fresh autoreleased wrapper each time. Do not assume stable object identity across repeated calls.
- `os_isPrimaryScreen` is just `_displayIndex == 0` in `src/SDLOSScreen.m`.

## `SDLOSGamepad`

- `numberOfGamepads` counts SDL joystick entries, but `gamepadAtOSIndex:` can still return `nil` after local filtering.
- The local filter rejects obvious junk devices by name and by missing buttons/axes. See `isValidJoystickInfo:osName:osGuid:` in `src/SDLOSGamepad.m`.
- `os_pollGamepadInfo` is main-thread-only; `getGamepadInfo:` is the lock-protected snapshot to use elsewhere.
- Button and axis data are copied into fixed-size `UIGamepadInfo` arrays. Extra SDL buttons, hats, or axes are truncated to the local maxima.
- Axis values are simple `value / 32767.0f` normalization. No dead-zone or post-filtering is applied here.
