# Window hierarchy


The MulleUI programmer usually interacts only with **UIWindow**.  The actual
window management is usually either done with **MulleSDL** or **MulleGLFW**.
These two projects use different cross-platform libraries, to achieve the same
objectives:

* handle windows
* process events
* create graphics context (OpenGL)
* access monitor (display) information

![](window-hierarchy.svg)

The actual OS Window (orange) is often only known as an opaque handle. The
mapping to the representative window (`SDL_Window`) of the cross-platform
library (blue) is done by that libary.

The Objective-C part (green) gives access to the cross-platform library
window, making them interchangeable.

