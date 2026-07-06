# MulleSDL

#### 🌐 MulleSDL provides platform windows and events


# MulleSDL

#### 🌐 MulleSDL provides platform windows and events

This is an Objective-C wrapper around SDL2 to provide windows and events.
It provides the meat and potatoes code for **UIEvent** and **UIApplication**
through categories. **UIWindow** owns one more more **SDLOSWindows**.

The SDL window object is **SDLOSWindow**. Each SDLOSWindow has a graphics
context, that will be later used by a CGContext.


> ### MEMO
>
> 1. MulleSDL is a little behind MulleGLFW usually.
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






### You are here

![Overview](overview.dot.svg)





## Add

Use [mulle-sde](//github.com/mulle-sde) to add MulleSDL to your project:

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

Use [mulle-sde](//github.com/mulle-sde) to build and install MulleSDL and all dependencies:

``` sh
mulle-sde install --prefix /usr/local \
   https://github.com/MulleUI/MulleSDL/archive/latest.tar.gz
```

### Legacy Installation

Install the requirements:

| Requirements                                 | Description
|----------------------------------------------|-----------------------
| [MulleUIApplication](https://github.com/MulleUI/MulleUIApplication)             | 𝄢 MulleUIApplication provides abstract classes like UIApplication and UIEvent
| [mulle-objc-list](https://github.com/mulle-objc/mulle-objc-list)             | 📒 Lists mulle-objc runtime information contained in executables.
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



