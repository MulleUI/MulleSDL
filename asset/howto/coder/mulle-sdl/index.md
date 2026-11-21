<!-- keywords: mulle-sdl, SDLOSWindow, SDLOSScreen, SDLOSGamepad, UIApplication, UIEvent, frameCallback, sharingWindow, displayFrameIfNeeded -->

# mulle-sdl

Use this when you are changing the local SDL-backed platform layer: window creation, frame callbacks, SDL event bridging, screen metadata, or gamepad polling.

## Understand first

```bash
mulle-sde api list
mulle-sde code map
mulle-sde code search SDLOSWindow
mulle-sde code grep "displayFrameIfNeeded:"
mulle-sde code grep "screenAtIndex:"
mulle-sde code grep "gamepadAtOSIndex:"
```

Generated API docs are sparse here. The real local contract lives in the public headers plus demos and `test/15-sdl`.

## Local references

- `asset/dox/api/toc/index.md`
- `README.md`
- `src/SDLOSWindow.h`
- `src/SDLOSWindow+UIEvent.h`
- `src/SDLOSScreen.h`
- `src/SDLOSGamepad.h`
- `src/UIApplication+SDL.m`
- `demo/README.md`
- `demo/src/main-sdl-window.m`
- `demo/src/main-sdl-events.m`
- `demo/src/main-sdl-texture.m`
- `demo/src/main-sdl-triangle-opengles.m`
- `test/15-sdl/noshare.m`
- `test/15-sdl/share.m`

## Main local surfaces

| Scenario | Use | Local rule |
| --- | --- | --- |
| Create a platform window and render | `UIApplication` + `SDLOSWindow` | Call `[UIApplication sharedInstance]` first, set a `frameCallback`, then add the window to the app. |
| Handle SDL-backed window/input events | `SDLOSWindow` callbacks + `SDLOSWindow+UIEvent` | `windowEventsCallback` gets autoreleased window events; `otherRetainedEventsCallback` must release retained input events. |
| Match frame pacing to a display | `SDLOSScreen` and cached window info | Use cached screen/window info for pacing and resize-sensitive code, not raw `os_windowFrame` during live resize. |
| Poll controller state | `SDLOSGamepad` or `UIApplication os_pollGamepads` | Poll on the main thread, then copy state out with `getGamepadInfo:`. |
| Share GL resources across windows | `sharingWindow:` initializers | The shared window's actual context version/profile wins. |

## Local workflow delta

- Treat `SDLOSWindow` as the concrete SDL bridge, not as a thin alias for generic `UIWindow`.
- The render path is explicit: no automatic viewport setup, no framebuffer clear, no implicit redraw loop.
- This repo's platform layer still includes monitor and controller code. If a change touches pacing, resize, or input routing, inspect `SDLOSScreen` and `SDLOSGamepad` too.
- Manual `SDLOSWindow` instances must be finalized before `[UIApplication terminate]`; the small leak tests in `test/15-sdl` exist for that lifecycle edge.

## Verify by source

- Window/render loop shape: `demo/src/main-sdl-window.m`, `demo/src/main-sdl-texture.m`, `demo/src/main-sdl-triangle-opengles.m`
- Event-only window shape: `demo/src/main-sdl-events.m`
- Context sharing and teardown: `test/15-sdl/share.m`, `test/15-sdl/noshare.m`
