# demos

OpenGL demos of MulleSDL. These demos should run on all platforms that
are supported by SDL2 and have OpenGL.


```
TODO:  Fullscreen demo
       Multiple Monitor demo
```
### sdl-window

This most basic demo, just puts up a window with nothing in it. You can
pass `--async`, `--synced`, `--unsynced` as command line arguments. The
window background should be a green color.


[src/main-sdl-window.m](src/main-sdl-window.m)

### sdl-texture

Most basic OpenGL texture mapping demo. **UIApplication** is used to
initialize SDL. Then a SDLOSWindows is created and a render callback
installed. Finally UIEvent handles event processing and sets a fixed
framerate.

![Screenshot of glfw-texture](sdl-texture.png)

[src/main-sdl-texture.m](src/main-sdl-texture.m)



## Build

This is a [mulle-sde](https://mulle-sde.github.io/) project.

It comes with its own virtual environment and list of dependencies.
To fetch and build everything say:

```
mulle-sde craft --[release|debug]
```

The resultant demos will be in `kitchen/{Release/Debug}`.
