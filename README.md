# MulleSDL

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

The `demo/` folder is a [mulle-sde](//github.com/mulle-sde) project:

``` sh
cd demo
mulle-sde craft
```


### You are here

![Overview](overview.dot.svg)





## Add





### Add MulleSDL as a cmake subproject

In your code include its header:

``` c
#include <MulleSDL/MulleSDL.h>
```

Add MulleSDL and its dependencies to your `CMakeLists.txt` with
[FetchContent](https://cmake.org/cmake/help/latest/module/FetchContent.html):

``` cmake
include( FetchContent)

include_directories( SYSTEM "${CMAKE_BINARY_DIR}/include")

set( CRAFTINFO_SDL__CRAFTINFO_TAG "master" CACHE STRING "branch or tag to fetch craftinfo/SDL-craftinfo from")

FetchContent_Declare( CRAFTINFO_SDL__CRAFTINFO
   GIT_REPOSITORY 
   GIT_TAG        "${CRAFTINFO_SDL__CRAFTINFO_TAG}")
FetchContent_MakeAvailable( CRAFTINFO_SDL__CRAFTINFO)

set( GL_TAG "master" CACHE STRING "branch or tag to fetch GL from")

FetchContent_Declare( GL
   GIT_REPOSITORY GL
   GIT_TAG        "${GL_TAG}")
FetchContent_MakeAvailable( GL)

set( GLU_TAG "master" CACHE STRING "branch or tag to fetch GLU from")

FetchContent_Declare( GLU
   GIT_REPOSITORY GLU
   GIT_TAG        "${GLU_TAG}")
FetchContent_MakeAvailable( GLU)

set( X11_TAG "master" CACHE STRING "branch or tag to fetch X11 from")

FetchContent_Declare( X11
   GIT_REPOSITORY X11
   GIT_TAG        "${X11_TAG}")
FetchContent_MakeAvailable( X11)

set( XRANDR_TAG "master" CACHE STRING "branch or tag to fetch Xrandr from")

FetchContent_Declare( XRANDR
   GIT_REPOSITORY Xrandr
   GIT_TAG        "${XRANDR_TAG}")
FetchContent_MakeAvailable( XRANDR)

set( XXF86VM_TAG "master" CACHE STRING "branch or tag to fetch Xxf86vm from")

FetchContent_Declare( XXF86VM
   GIT_REPOSITORY Xxf86vm
   GIT_TAG        "${XXF86VM_TAG}")
FetchContent_MakeAvailable( XXF86VM)

set( XINERAMA_TAG "master" CACHE STRING "branch or tag to fetch Xinerama from")

FetchContent_Declare( XINERAMA
   GIT_REPOSITORY Xinerama
   GIT_TAG        "${XINERAMA_TAG}")
FetchContent_MakeAvailable( XINERAMA)

set( XCURSOR_TAG "master" CACHE STRING "branch or tag to fetch Xcursor from")

FetchContent_Declare( XCURSOR
   GIT_REPOSITORY Xcursor
   GIT_TAG        "${XCURSOR_TAG}")
FetchContent_MakeAvailable( XCURSOR)

set( XEXT_TAG "master" CACHE STRING "branch or tag to fetch Xext from")

FetchContent_Declare( XEXT
   GIT_REPOSITORY 
   GIT_TAG        "${XEXT_TAG}")
FetchContent_MakeAvailable( XEXT)

set( XFIXES_TAG "master" CACHE STRING "branch or tag to fetch Xfixes from")

FetchContent_Declare( XFIXES
   GIT_REPOSITORY 
   GIT_TAG        "${XFIXES_TAG}")
FetchContent_MakeAvailable( XFIXES)

set( M_TAG "master" CACHE STRING "branch or tag to fetch m from")

FetchContent_Declare( M
   GIT_REPOSITORY m
   GIT_TAG        "${M_TAG}")
FetchContent_MakeAvailable( M)

set( MULLEUIAPPLICATION_TAG "master" CACHE STRING "branch or tag to fetch MulleUIApplication from")

FetchContent_Declare( MULLEUIAPPLICATION
   GIT_REPOSITORY https://github.com/MulleUI/MulleUIApplication.git
   GIT_TAG        "${MULLEUIAPPLICATION_TAG}")
FetchContent_MakeAvailable( MULLEUIAPPLICATION)

set( MULLE__OBJC__TOOLS_TAG "master" CACHE STRING "branch or tag to fetch mulle-objc-tools from")

FetchContent_Declare( MULLE__OBJC__TOOLS
   GIT_REPOSITORY https://github.com/mulle-objc/mulle-objc-tools.git
   GIT_TAG        "${MULLE__OBJC__TOOLS_TAG}")
FetchContent_MakeAvailable( MULLE__OBJC__TOOLS)

set( CRAFTINFO_SDL2__CRAFTINFO_WINDOWS_TAG "master" CACHE STRING "branch or tag to fetch craftinfo/SDL2-craftinfo.windows from")

FetchContent_Declare( CRAFTINFO_SDL2__CRAFTINFO_WINDOWS
   GIT_REPOSITORY 
   GIT_TAG        "${CRAFTINFO_SDL2__CRAFTINFO_WINDOWS_TAG}")
FetchContent_MakeAvailable( CRAFTINFO_SDL2__CRAFTINFO_WINDOWS)

set( SDL_TAG "master" CACHE STRING "branch or tag to fetch SDL from")

FetchContent_Declare( SDL
   GIT_REPOSITORY https://github.com/libsdl-org/SDL.git
   GIT_TAG        "${SDL_TAG}")
FetchContent_MakeAvailable( SDL)

set( MULLESDL_TAG "master" CACHE STRING "branch or tag to fetch MulleSDL from")

FetchContent_Declare( MULLESDL
   GIT_REPOSITORY https://github.com/MulleUI/MulleSDL.git
   GIT_TAG        "${MULLESDL_TAG}")
FetchContent_MakeAvailable( MULLESDL)

target_link_libraries( ${PROJECT_NAME} PUBLIC MulleSDL)
```

Or add to your mulle-sde project with:

``` sh
mulle-sde add github:MulleUI/MulleSDL
```

## Install

Use [mulle-sde](//github.com/mulle-sde) to build and install MulleSDL and all dependencies:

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



