<!-- keywords: mulle-sdl debugger, SDLOSWindow, SDLOSScreen, SDLOSGamepad, UIEventDispatchSDLEvent, displayFrameIfNeeded -->

# mulle-sdl

Use this when you are debugging the SDL-backed platform layer: window creation, frame callback crashes, SDL event bridging, screen metadata, gamepad enumeration, or teardown/sharing bugs.

## Understand first

```bash
mulle-sde howto cat debug
mulle-sde api apropos MulleSDL
mulle-sde code search SDLOSWindow
mulle-sde code grep "UIEventDispatchSDLEvent"
mulle-sde code grep "displayFrameIfNeeded:"
mulle-sde code grep "os_pollGamepads"
```

Generated API docs are thin here. The real local contracts are in the public headers plus `src/SDLOSWindow.m`, `src/SDLOSWindow+UIEvent.m`, `src/SDLOSScreen.m`, and `src/SDLOSGamepad.m`.

## Local references

- `asset/dox/api/toc/index.md`
- `README.md`
- `src/MulleSDL.h`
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
- `demo/src/main-sdl-triangle-opengles.m`
- `test/15-sdl/noshare.m`
- `test/15-sdl/share.m`

## Main failure surfaces

| Scenario | Break / inspect | Local rule |
| --- | --- | --- |
| Create or share a window | `src/SDLOSWindow.m` `-initWithFrame:titleUTF8String:styleMask:graphicsHints:sharingWindow:` | Main-thread-only, auto-bootstraps `UIApplication`, and debug builds call `break_on_me()` before SDL setup. |
| Render loop never runs or aborts | `src/SDLOSWindow.m` `defaultFrameCallback`, `-displayFrameIfNeeded:` | Missing `frameCallback` aborts; the window activates the context and swaps buffers itself. |
| Resize or pacing is wrong | `src/SDLOSWindow+UIEvent.m` `_windowResizeCallback`, `src/SDLOSWindow.h` `getOSWindowInfo:` | Cached window info is updated from SDL events and can be newer than raw OS frame queries during resize. |
| Screen data looks wrong | `src/SDLOSScreen.m` `update`, `-refreshRate` | `refreshRate` is stored as seconds per frame, not Hz; several SDL3 display values are placeholders. |
| Controller is missing or misclassified | `src/UIApplication+SDL.m` `-os_pollGamepads`, `src/SDLOSGamepad.m` `+gamepadAtOSIndex:` and `+isValidJoystickInfo:osName:osGuid:` | SDL can enumerate devices that the local filter later drops. |
| Shutdown or sharing leaks | `src/SDLOSWindow.m` `applicationDidRemoveWindow:`, `sharingWindow:` setup, `test/15-sdl/share.m` | Manual windows must finalize before app termination; shared contexts inherit the first window's actual version/profile. |

## Local workflow delta

- Start from the shared `debug` howto, then debug locally against source. `mulle-sde api cat` does not currently expose `SDLOSWindow`, `SDLOSScreen`, or `SDLOSGamepad`.
- Treat "main thread" as a real invariant. Most window, screen, and gamepad entry points assert it.
- Split failures by family first: constructor/context, SDL event dispatch, cached window or screen state, gamepad polling, or finalization.
- `SDLOSWindowDebuggingFlags`, `UIOSWindowDebuggingFlags`, and `UIDebuggingFlags` are read during `SDLOSWindow` setup. Use them when the shared debug howto calls for framework debug flags.

## Report with

- whether the failure happened before `[app addWindow:window]`, inside `UIEventDispatchSDLEvent`, inside `displayFrameIfNeeded:`, or during `[app terminate]`
- whether the window used `SDLGraphicsHintsNone`, `SDLGraphicsHintsDefault`, or `sharingWindow:`
- whether you were reading cached info (`getOSWindowInfo:` / `getScreenInfo:`) or raw `os_` queries
