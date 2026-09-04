//
//  UIApplication+SDL.m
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
#import "import-private.h"

#import "SDLOSScreen.h"
#import "SDLOSGamepad.h"
#import "SDLOSWindow+UIEvent.h"


@interface UIApplication( UIScreenPrivate)

- (void) _addScreen:(id <UIScreen>) screen;
// does not call [UIWindow terminate]
- (void) _removeScreen:(id <UIScreen>) screen;

@end


@implementation UIApplication ( SDL)


+ (void) os_initialize
{
   assert( [NSThread mulleIsMainThread]);

   //
   // By default SDL installs its own SIGINT/SIGTERM handlers and converts
   // them into SDL_QUIT events. This swallows Ctrl-C, making it impossible
   // to kill the process from the terminal — unlike GLFW which leaves signal
   // disposition alone. Disable SDL's signal handlers so both backends
   // behave consistently: Ctrl-C triggers the default SIGINT and terminates
   // the process immediately.
   //
   SDL_SetHint( SDL_HINT_NO_SIGNAL_HANDLERS, "1");

   if( ! SDL_Init( SDL_INIT_VIDEO))
   {
      fprintf( stderr, "Couldn't get SDL initialized: \"%s\"\n", SDL_GetError());
      abort();
   }
   // calling glSwapInterval here is too early, as the window isn't there yet
}


+ (void) os_deinitialize
{
   // this doesn't exit the app,
   // doesn't deregister event

	SDL_Quit();
}


- (void) os_init
{
   NSUInteger     i, n;
   id <UIScreen>  screen;

   n = [SDLOSScreen numberOfScreens];
   for( i = 0; i < n; i++)
   {
      screen = [SDLOSScreen screenAtIndex:i];
      [self _addScreen:screen];
   }
}


- (void) os_finalize
{
}



- (void *) os_createStandardCursor:(UICursorStandardShape) shape
{
   int   sdlShape;

   assert( [NSThread mulleIsMainThread]);

   switch( shape)
   {
   default                       : sdlShape = SDL_SYSTEM_CURSOR_DEFAULT; break;
   case UICursorTextInput        : sdlShape = SDL_SYSTEM_CURSOR_TEXT; break;
   case UICursorDrag             : sdlShape = SDL_SYSTEM_CURSOR_POINTER; break;
   case UICursorHorizontalResize : sdlShape = SDL_SYSTEM_CURSOR_EW_RESIZE; break;
   case UICursorVerticalResize   : sdlShape = SDL_SYSTEM_CURSOR_NS_RESIZE; break;
   case UICursorDiagonalResize   : sdlShape = SDL_SYSTEM_CURSOR_NWSE_RESIZE; break;
   }

   return( SDL_CreateSystemCursor( sdlShape));
}


- (void) os_destroyCursor:(void *) cursor
{
   assert( [NSThread mulleIsMainThread]);

   SDL_DestroyCursor( cursor);
}


static void   UIEventDispatchAllPendingSDLEvents()
{
   bool         rval;
   SDL_Event    events[ 8];
   int          i;

   for(;;)
   {
      rval = SDL_PeepEvents( events,
                             sizeof( events) / sizeof( events[ 0]),
                             SDL_GETEVENT,
                             SDL_EVENT_FIRST,
                             SDL_EVENT_LAST);
      if( ! rval)
         return;
      for( i = 0; i < rval; i++)
         UIEventDispatchSDLEvent( &events[ i]);
   }
}

//
// don't use this manually on UIWindow, since we are using a queuing mechanism
// with our own timeout code. Use pollEvents on UIWindow, or maybe better
// use UIApplication run
//
- (void) os_waitEventsWithTimeout:(mulle_relativetime_t) timeout
{
   SDL_Event   event;
   bool        rval;

   assert( [NSThread mulleIsMainThread]);

   event.type = 0;

   // glfw can't cope with infinity and don't like < 0.0
   if( isinf( timeout))
      rval = SDL_WaitEvent( &event);
   else
      if( timeout <= 0.0)
         rval = SDL_PollEvent( &event);
      else
      {
         assert( timeout < (INT_MAX / 1000));
         rval = SDL_WaitEventTimeout( &event, (int) ((1000 * timeout) + 0.5));
      }

   if( rval)
   {
      UIEventDispatchSDLEvent( &event);
      UIEventDispatchAllPendingSDLEvents();
   }
}


// we poll as many as there are
- (void) os_pollEvents
{
   SDL_Event   event;
   bool        rval;

   assert( [NSThread mulleIsMainThread]);

   rval = SDL_PollEvent( &event);
   if( ! rval)
      return;

   UIEventDispatchSDLEvent( &event);
   UIEventDispatchAllPendingSDLEvents();
}


static Uint32   emptyEventNumber;

+ (void) load
{
   // this can be called without any SDL_Init having run
   emptyEventNumber = SDL_RegisterEvents( 1);
}


- (void) os_sendEmptyEvent
{
   SDL_Event   sdlevent = { emptyEventNumber };

   SDL_PushEvent( &sdlevent);
}


- (void) os_pollGamepads
{
   id <UIGamepad>  gamepad;
   int             i;

   assert( [NSThread mulleIsMainThread]);

   // SDL implementation for gamepad polling
   int count;
   SDL_JoystickID *joysticks = SDL_GetJoysticks(&count);
   if (!joysticks)
      return;

   for (i = 0; i < count; i++)
   {
      // Use the existing SDLOSGamepad class to get the gamepad object
      gamepad = [SDLOSGamepad gamepadAtOSIndex:i];
      if (gamepad)
      {
         [gamepad os_pollGamepadInfo];
      }
   }
   SDL_free(joysticks);
}

@end
