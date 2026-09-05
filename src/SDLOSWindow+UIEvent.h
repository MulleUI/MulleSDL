//
//  SDLOSWindow+UIEvent.h
//  MulleSDL
//
//  Copyright (c) 2022 Nat! - Mulle kybernetiK.
//  All rights reserved.
//
//
//  Redistribution and use in source and binary forms, with or without
//  modification, are permitted provided that the following conditions are met:
//
//  Redistributions of source code must retain the above copyright notice, this
//  list of conditions and the following disclaimer.
//
//  Redistributions in binary form must reproduce the above copyright notice,
//  this list of conditions and the following disclaimer in the documentation
//  and/or other materials provided with the distribution.
//
//  Neither the name of Mulle kybernetiK nor the names of its contributors
//  may be used to endorse or promote products derived from this software
//  without specific prior written permission.
//
//  THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
//  AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
//  IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
//  ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
//  LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
//  CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
//  SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
//  INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
//  CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
//  ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
//  POSSIBILITY OF SUCH DAMAGE.
//
#ifdef __has_include
# if __has_include( "SDLOSWindow.h")
#  import "SDLOSWindow.h"
# endif
#endif

// we want "import.h" always anyway
#import "import.h"


@interface SDLOSWindow( UIEvent)

- (void) os_initWindowEvents;
- (void) os_initInputEvents;
- (void) os_finalizeWindowEvents;
- (void) os_finalizeInputEvents;

- (void) updateWindowInfo;

- (NSUInteger) os_pressedKeys:(NSUInteger *) keys
                        count:(NSUInteger) count;

@end

MULLE_SDL_GLOBAL
void  UIEventDispatchSDLEvent( SDL_Event *sdlEvent);


static inline NSUInteger   mapModifierState( NSUInteger sdlModifiers)
{
   NSUInteger   modifiers;

   modifiers = 0;
   if( sdlModifiers & SDL_KMOD_SHIFT)
      modifiers |= UIEventKeyModifierShift;
   if( sdlModifiers & SDL_KMOD_CTRL)
      modifiers |= UIEventKeyModifierControl;
   if( sdlModifiers & SDL_KMOD_ALT)
      modifiers |= UIEventKeyModifierAlt;
   if( sdlModifiers & SDL_KMOD_GUI)
      modifiers |= UIEventKeyModifierSuper;
   return( modifiers);
}


static inline NSUInteger   mapMouseButtons( int sdlState)
{
   NSUInteger  buttonStates;

   buttonStates = 0;

   if( sdlState & SDL_BUTTON_MASK(SDL_BUTTON_LEFT))
      buttonStates |= UIEventMouseButtonLeft;
   if( sdlState & SDL_BUTTON_MASK(SDL_BUTTON_RIGHT))
      buttonStates |= UIEventMouseButtonRight;
   if( sdlState & SDL_BUTTON_MASK(SDL_BUTTON_MIDDLE))
      buttonStates |= UIEventMouseButtonMiddle;

   if( sdlState & SDL_BUTTON_MASK(SDL_BUTTON_X1))
      buttonStates |= 0x8;
   if( sdlState & SDL_BUTTON_MASK(SDL_BUTTON_X2))
      buttonStates |= 0x10;

   return( buttonStates);
}
