<!-- keywords: debuggingFlags, break_on_me, UIEventDispatchSDLEvent, getOSWindowInfo, os_pollGamepads -->

# mulle-sdl

Use this when you are verifying app code that uses the SDL-backed platform layer: window creation, render callback hookup, SDL event dispatch, monitor metadata, controller polling, or shutdown/finalize order.

## Understand first

```bash
mulle-sde howto cat debug
mulle-sde api apropos MulleSDL
mulle-sde code search SDLOSWindow
mulle-sde code grep "DebuggingFlags"
mulle-sde code grep "break_on_me"
mulle-sde code grep "UIEventDispatchSDLEvent"
```

Generated API docs are sparse here. `mulle-sde api apropos` finds the umbrella docs, but not `SDLOSWindow`, `SDLOSScreen`, or `SDLOSGamepad`, so the public headers and demos are the real local ground truth.

## Local references

- `asset/dox/api/toc/index.md`
- `README.md`
- `src/SDLOSWindow.h`
- `src/SDLOSWindow.m`
- `src/SDLOSWindow+UIEvent.h`
- `src/SDLOSWindow+UIEvent.m`
- `src/SDLOSScreen.h`
- `src/SDLOSScreen.m`
- `src/SDLOSGamepad.h`
- `src/SDLOSGamepad.m`
- `src/UIApplication+SDL.m`
- `demo/README.md`
- `demo/src/main-sdl-window.m`
- `demo/src/main-sdl-events.m`
- `demo/src/main-sdl-texture.m`
- `test/15-sdl/noshare.m`
- `test/15-sdl/share.m`

## Main verification surfaces

| Symptom | Inspect | Local meaning |
| --- | --- | --- |
| Window creation fails or stops early | `src/SDLOSWindow.m` `-initWithFrame:titleUTF8String:styleMask:graphicsHints:sharingWindow:` | In `DEBUG`, `break_on_me()` is the earliest stable breakpoint. Shared contexts can rewrite the requested GL version/profile to the first window's actual context. |
| First draw aborts | `src/SDLOSWindow.m` `defaultFrameCallback`, `-displayFrameIfNeeded:` | A missing `frameCallback` aborts on purpose and prints a sample callback. `DEBUG` builds also request an SDL GL debug context. |
| Events vanish after close or during teardown | `src/SDLOSWindow+UIEvent.m` `UIEventDispatchSDLEvent` | `discarding event without known window ...` means an SDL window id outlived local registration, usually a teardown or ownership-order bug. |
| Screen values look implausible | `src/SDLOSScreen.h`, `src/SDLOSScreen.m`, `demo/src/main-sdl-window.m` | `refreshRate` is stored as seconds per frame, not Hz. On the SDL3 path, content scale is fixed to `(1,1)`, DPI to `96`, and physical size to zero. |
| Controller count is wrong | `src/UIApplication+SDL.m` `-os_pollGamepads`, `src/SDLOSGamepad.m` `+gamepadAtOSIndex:` | SDL enumeration can include devices the local filter rejects later. Rejection logging only appears when `NSDebugEnabled` is already enabled. |
| Shutdown leaks or finalization crashes | `test/15-sdl/noshare.m`, `test/15-sdl/share.m` | Manually created `SDLOSWindow` instances must finish finalization before `[app terminate]`. |

## Local workflow delta

- Start with `mulle-sde craft --debug` and the shared debug howto. This repo does not add its own craft sanitizer workflow; its local runtime hooks are inside the SDL layer itself.
- The repo-specific runtime flag lookup is `SDLOSWindowDebuggingFlags`, then `UIOSWindowDebuggingFlags`, then `UIDebuggingFlags` in `+[SDLOSWindow initialize]`.
- In `DEBUG`, window creation also enables `break_on_me()`, requests `SDL_GL_CONTEXT_DEBUG_FLAG`, and prints window/context info after setup.
- Prefer the cached snapshot APIs for verification: `getOSWindowInfo:`, `getScreenInfo:`, and `getGamepadInfo:`. They are the thread-safe views. Many `os_` queries assert the main thread, and raw window geometry can lag during live resize.
- There is no repo-specific `MULLE_*_TRACE` facility in this tree. If you need more than the local flags above, drop to source breakpoints and stderr output.

## Report with

- whether the failure happened before `[app addWindow:window]`, inside `UIEventDispatchSDLEvent`, inside `displayFrameIfNeeded:`, during `-os_pollGamepads`, or during `[app terminate]`
- whether the window used `SDLGraphicsHintsNone`, `SDLGraphicsHintsDefault`, or `sharingWindow:`
- whether the observation came from cached snapshot APIs (`getOSWindowInfo:`, `getScreenInfo:`, `getGamepadInfo:`) or raw `os_` queries
- whether the build was `DEBUG`, since that changes breakpoints, GL context flags, and stderr output
