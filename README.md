# MulleSDL

Part of [MulleUI](https://github.com/MulleUI) — UIKit-shaped modular GUI libraries for mulle-objc.

#### Part of [MulleUI](https://github.com/MulleUI) — UIKit-shaped modular GUI libraries for mulle-objc.


This is an Objective-C wrapper around SDL2 to provide windows and events.
It provides the meat and potatoes code for **UIEvent** and **UIApplication**
through categories. **UIWindow** owns one or more **SDLOSWindows**.

The SDL window object is **SDLOSWindow**. Each SDLOSWindow has a graphics
context, that will be later used by a CGContext.


> ### MEMO
>
> 1. MulleSDL usually lags behind MulleGLFW in testing and robustness.
>
> 2. To build SDL2 with configure say:
>
> ``` bash
> mulle-sde craftinfo set SDL2 PLUGIN_PREFERENCES "configure:cmake"
> ```
>
> This will slow down build speed considerably though.
>


| Release Version                                       | Release Notes  | AI Documentation
|-------------------------------------------------------|----------------|---------------
| ![Mulle kybernetiK tag](https://img.shields.io/github/tag/MulleUI/MulleSDL.svg) [![Build Status](https://github.com/MulleUI/MulleSDL/workflows/CI/badge.svg)](//github.com/MulleUI/MulleSDL/actions) | [RELEASENOTES](RELEASENOTES.md) | [DeepWiki for MulleSDL](https://deepwiki.com/MulleUI/MulleSDL)




## Documentation & Guides

* [API Summary](asset/dox/api/toc)
* [Coder Guide](asset/howto/coder/mulle-sdl)
* [Debugger Guide](asset/howto/debugger/mulle-sdl)
* [Verifier Guide](asset/howto/verifier/mulle-sdl)

## Usage

`SDLOSWindow` is the concrete OS window wrapping a native SDL2 window. A
`UIWindow` owns one or more of them and routes their events into the
responder chain:

``` objc
#import <MulleSDL/MulleSDL.h>

int  main( void)
{
   SDLOSWindow  *window;

   window = [SDLOSWindow windowWithFrame:CGRectMake( 0.0, 0.0, 320.0, 240.0)
                         titleUTF8String:"Hello, MulleSDL"
                               styleMask:UIWindowStyleResizable];

   [window os_show];
   [window os_setSwapInterval:1];             // sync buffer swaps to the monitor
   [window os_setTitleUTF8String:"A better title"];

   fprintf( stderr, "framebuffer %tdx%td\n",
                   [window os_framebufferSize].width,
                   [window os_framebufferSize].height);

   [window os_destroyWindow];
   return( 0);
}
```

MulleUIOS selects the window system, renderer and backend at build time; see
its [sourcetree configs](//github.com/MulleUI/MulleUIOS).

## Build the demo

The `demo/` folder is a [mulle-sde](https://mulle-sde.github.io/) project:

``` sh
cd demo
mulle-sde craft
```


### You are here

![Overview](overview.dot.svg)





## Add

Use [mulle-sde](https://mulle-sde.github.io/) to add MulleSDL to your project:

``` sh
mulle-sde add github:MulleUI/MulleSDL
```

To only add the sources of MulleSDL with dependency
sources use [clib](https://github.com/clibs/clib):


``` sh
clib install --out src/MulleUI MulleUI/MulleSDL
```

Add `-isystem src/MulleUI` to your `CFLAGS` and compile all the sources that were downloaded with your project.


## Install

Use [mulle-sde](https://mulle-sde.github.io/) to build and install MulleSDL and all dependencies:

``` sh
mulle-sde install --prefix /usr/local \
   https://github.com/MulleUI/MulleSDL/archive/latest.tar.gz
```

### Manual Installation

Install the requirements:

| Requirements                                 | Description
|----------------------------------------------|-----------------------
| [MulleUIApplication](https://github.com/MulleUI/MulleUIApplication)             | Part of [MulleUI](https://github.com/MulleUI) — UIKit-shaped modular GUI libraries for mulle-objc.
| [mulle-objc-tools](https://github.com/mulle-objc/mulle-objc-tools)             | 📒 Lists mulle-objc runtime information contained in executables.
| [SDL](https://github.com/libsdl-org/SDL)             | 

Download the latest [tar](https://github.com/MulleUI/MulleSDL/archive/refs/tags/latest.tar.gz) or [zip](https://github.com/MulleUI/MulleSDL/archive/refs/tags/latest.zip) archive and unpack it.

Install **MulleSDL** into `/usr/local` with [cmake](https://cmake.org):

``` sh
PREFIX_DIR="/usr/local"
cmake -B build                               \
      -DMULLE_SDK_PATH="${PREFIX_DIR}"       \
      -DCMAKE_INSTALL_PREFIX="${PREFIX_DIR}" \
      -DCMAKE_PREFIX_PATH="${PREFIX_DIR}"    \
      -DCMAKE_BUILD_TYPE=Release &&
cmake --build build --config Release &&
cmake --install build --config Release
```


## Author

[Nat!](https://mulle-kybernetik.com/weblog) for Mulle kybernetiK  



