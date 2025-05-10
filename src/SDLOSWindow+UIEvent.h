//
// Copyright (c) 2021 Nat!, Mulle kybernetiK
//
// prefer a local SDLOSWindow over one in import.h
#ifdef __has_include
# if __has_include( "SDLOSWindow.h")
#  import "SDLOSWindow.h"
# endif
#endif

// we want "import.h" always anyway
#import "import.h"


@interface SDLOSWindow( UIEvent)

// convenience for os_initWindowEvents and os_initInputEvents
- (void) os_initEvents;

- (void) os_initWindowEvents;
- (void) os_initInputEvents;

- (void) updateWindowInfo;

- (void) os_finalizeEvents;

- (void) os_pollInputState:(struct UIInputState *) state;

@end

void  UIEventDispatchSDLEvent( SDL_Event *sdlEvent);
