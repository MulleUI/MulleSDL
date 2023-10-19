//
// Copyright (c) 2020 Nat!, Mulle kybernetiK
//
#ifdef __has_include
# if __has_include( "UIApplication.h")
#  import "UIApplication.h"
# endif
#endif


#import "import-private.h"

#import "SDLOSScreen.h"


@interface UIApplication( UIScreenPrivate)

- (void) _addScreen:(id <UIScreen>) screen;
// does not call [UIWindow terminate]
- (void) _removeScreen:(id <UIScreen>) screen;

@end


@implementation UIApplication ( SDL)


+ (void) os_initialize
{
   assert( [NSThread mulleIsMainThread]);

   if( SDL_Init( SDL_INIT_VIDEO))
   {
      fprintf( stderr, "Couldn't get SDL initialized: \"%s\"\n", SDL_GetError());
      abort();
   }
   // calling glSwapInterval here is too early, as the window isn't there yet
}


+ (void) os_deinitialize
{
   // this doesn't exit the app,

	SDL_Quit();
}


- (void) os_init
{
   NSUInteger     i, n;
   SDLOSScreen   *screen;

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
   default                       : sdlShape = SDL_SYSTEM_CURSOR_ARROW; break;
   case UICursorTextInput        : sdlShape = SDL_SYSTEM_CURSOR_IBEAM; break;
   case UICursorDrag             : sdlShape = SDL_SYSTEM_CURSOR_HAND; break;
   case UICursorHorizontalResize : sdlShape = SDL_SYSTEM_CURSOR_SIZEWE; break;
   case UICursorVerticalResize   : sdlShape = SDL_SYSTEM_CURSOR_SIZENS; break;
   case UICursorDiagonalResize   : sdlShape = SDL_SYSTEM_CURSOR_SIZENWSE; break;
   }

   return( SDL_CreateSystemCursor( sdlShape));
}


- (void) os_destroyCursor:(void *) cursor
{
   assert( [NSThread mulleIsMainThread]);

   SDL_FreeCursor( cursor);
}

@end
