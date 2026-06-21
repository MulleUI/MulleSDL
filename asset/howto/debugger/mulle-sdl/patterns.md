<!-- keywords: mulle-sdl debugger patterns, break_on_me, UIEventDispatchSDLEvent, displayFrameIfNeeded, os_pollGamepads -->

# patterns

## Catch window-init failures at the right spot

- Break `break_on_me` or `-initWithFrame:titleUTF8String:styleMask:graphicsHints:sharingWindow:` in `src/SDLOSWindow.m`.
- Compare the failing setup against `demo/src/main-sdl-window.m` for a plain render window and `test/15-sdl/share.m` for context sharing.
- If only the second shared window fails, inspect the branch that prints `warning: shared context forces version %d.%d`; the requested hints can be rewritten to the first window's real context.

## Trace a render stall from pacing to callback

- Use `demo/src/main-sdl-window.m` as the minimal render loop and `demo/src/main-sdl-texture.m` for event-driven redraw.
- Break `-displayFrameIfNeeded:` and step `_needsRefresh`, `frameRate`, `os_activateGraphicsContext`, `_frameCallback`, `os_swapBuffers`, `os_deactivateGraphicsContext`.
- If the callback is never reached, check whether `setNeedsRefresh` or an SDL event woke the app; `setNeedsRefresh` pushes an empty event through `UIApplication`.
- If the callback runs but the output is wrong, compare framebuffer-size-based viewport setup from `demo/src/main-sdl-window.m` or `demo/src/main-sdl-events.m`.

## Separate window events from retained input events

- Break `SDLOSWindowEventDefaultCallback` for autoreleased `UIWindowEvent` traffic.
- Break `SDLOSWindowRetainedEventDefaultCallback` or the retained-event call sites in `src/SDLOSWindow+UIEvent.m` for input traffic.
- `demo/src/main-sdl-events.m` is the minimal ownership reference: window events are just observed; retained input events are explicitly `[event release]`.
- If you see leaks or over-releases, stay on the retained-event path. The window-event path is not the same ownership contract.

## Debug resize and screen state from cached structs

- For live resize bugs, watch `_windowInfo.base.frame`, `_uninitializedFramebuffer`, and `getOSWindowInfo:` around `_windowResizeCallback`.
- `demo/src/main-sdl-texture.m` reshapes from `[window os_framebufferSize]` on resize, then immediately calls `displayFrameIfNeeded:`.
- For monitor bugs, compare `[screen getScreenInfo:&info]` in `demo/src/main-sdl-window.m` with the SDL3 fallback values in `src/SDLOSScreen.m`.

## Debug controller enumeration in two steps

- First break `UIApplication -os_pollGamepads` in `src/UIApplication+SDL.m` to see what SDL enumerated.
- Then step through `SDLOSGamepad +gamepadAtOSIndex:` and `-initWithOSGamepad:` to see whether the local filter rejected the device.
- After `-os_pollGamepadInfo`, inspect the copied `UIGamepadInfo` snapshot, not raw SDL state on other threads.
- Use `src/SDLOSGamepad.m` as ground truth for button/axis truncation and normalization.

## Reproduce teardown bugs with the tiny tests

- `test/15-sdl/noshare.m` is the smallest manual-finalize case.
- `test/15-sdl/share.m` is the smallest shared-context lifetime case.
- If cleanup fails only after app shutdown, inspect `applicationDidRemoveWindow:` and whether the window was ever added to `UIApplication`.
