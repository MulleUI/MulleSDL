//
// Copyright (c) 2020 Nat!, Mulle kybernetiK
//
#ifdef __has_include
# if __has_include( "UIEvent.h")
#  import "UIEvent.h"
# endif
#endif

#import "import-private.h"

#import "SDLOSWindow+UIEvent.h"


@implementation UIEvent ( SDL)

static void   UIEventDispatchAllPendingSDLEvents()
{
   int          rval;
   SDL_Event    events[ 8];
   int          i;

   for(;;)
   {
      rval = SDL_PeepEvents( events,
                             sizeof( events) / sizeof( events[ 0]),
                             SDL_GETEVENT,
                             SDL_FIRSTEVENT,
                             SDL_LASTEVENT);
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
+ (void) os_waitEventsWithTimeout:(mulle_relativetime_t) timeout
{
   SDL_Event   event;
   int         rval;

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
+ (void) os_pollEvents
{
   SDL_Event   event;
   int         rval;

   assert( [NSThread mulleIsMainThread]);

   rval = SDL_PollEvent( &event);
   if( rval == 0)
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


+ (void) os_sendEmptyEvent
{
   SDL_Event    sdlevent = { emptyEventNumber };

   SDL_PushEvent( &sdlevent);
}

@end
