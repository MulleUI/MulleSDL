//
//  SDLOSScreen.m
//  MulleSDL
//
//  Copyright (c) 2022 Nat! - Mulle kybernetiK.
//  Copyright (c) 2022 Codeon GmbH.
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
#import "SDLOSScreen.h"

#import "import-private.h"



@implementation SDLOSScreen

- (instancetype) initWithIndex:(NSUInteger) index
{
   char   *name;

   _infoLock = [NSLock new];

   [self updateScreenInfo];

   name = [self os_name];
   if( ! name)
      name = MulleObjC_asprintf( "Unnamed monitor %td", index);

   MulleObjCObjectSetDuplicatedUTF8String( self, &_nameUTF8String, name);

   return( self);
}


- (void) dealloc
{
   MulleObjCObjectSetDuplicatedUTF8String( self, &_nameUTF8String, NULL);

   [_infoLock release];

   [super dealloc];  // call at end
}


- (void) updateScreenInfo
{
   SDL_DisplayMode   mode;

   assert( [NSThread mulleIsMainThread]);

   [_infoLock lock];
   {
      if( SDL_GetCurrentDisplayMode( _displayIndex, &mode))
      {
         // screen seems to be gone (?)
         memset( &_info, 0, sizeof( _info));
      }
      else
      {
         _info.frame.origin  = CGBitmapPointGetPoint( [self os_position]);
         _info.frame.size    = CGSizeMake( mode.w, mode.h);
         _info.canvas        = CGBitmapRectGetRect( [self os_canvas]);
         _info.contentScale  = [self os_contentScale];
         _info.physicalSize  = [self os_physicalSize];
         _info.colorBits[ 0] =
         _info.colorBits[ 1] =
         _info.colorBits[ 2] = SDL_BITSPERPIXEL( mode.format);
         _info.colorBits[ 3] = SDL_ISPIXELFORMAT_ALPHA( mode.format) ? SDL_BITSPERPIXEL( mode.format) : 0;
         _info.refreshRate   = 1.0 / (mode.refresh_rate == 0 ? 60 : mode.refresh_rate);
      }
   }
   [_infoLock unlock];
}


- (void) getScreenInfo:(struct UIScreenInfo *) info
{
   [_infoLock lock];
   {
      *info = _info;
   }
   [_infoLock unlock];
}



- (mulle_relativetime_t) refreshRate
{
   mulle_relativetime_t   refreshRate;

   [_infoLock lock];
   {
      refreshRate = _info.refreshRate;
   }
   [_infoLock unlock];

   return( refreshRate);
}


- (CGRect) frame
{
   CGRect   rect;

   [_infoLock lock];
   {
      rect = _info.frame;
   }
   [_infoLock unlock];

   return( rect);
}


- (CGRect) canvas
{
   CGRect   rect;

   [_infoLock lock];
   {
      rect = _info.canvas;
   }
   [_infoLock unlock];

   return( rect);
}


+ (NSUInteger) numberOfScreens
{
   int   n;

   assert( [NSThread mulleIsMainThread]);

   n = SDL_GetNumVideoDisplays();
   if( ! n)
      fprintf( stderr, "%s\n", SDL_GetError());
   return( n);
}


+ (id <UIScreen>) screenAtIndex:(NSUInteger) i
{
   int            n;
   id <UIScreen>  screen;

   assert( [NSThread mulleIsMainThread]);

   n = SDL_GetNumVideoDisplays();
   if( i >= n)
      return( nil);

   screen = [[[SDLOSScreen alloc] initWithDisplayIndex:i] autorelease];

   return( screen);
}


// example method
//- (id) method:(id) argument
//{
//   return( self);
//}
- (char *) os_name
{
   assert( [NSThread mulleIsMainThread]);

   return( (char *) SDL_GetDisplayName( _displayIndex));
}


- (CGVector) os_contentScale;
{
   assert( [NSThread mulleIsMainThread]);

   return( CGVectorMake( 1, 1));
}


- (CGSize) os_physicalSize;
{
   float       hdpi, vdpi;
   SDL_Rect    rect;

   assert( [NSThread mulleIsMainThread]);

   if( SDL_GetDisplayDPI( _displayIndex, NULL, &hdpi, &vdpi))
   {
      fprintf( stderr, "%s\n", SDL_GetError());
      return( CGSizeZero);
   }

   SDL_GetDisplayBounds( _displayIndex, &rect);
   {
      fprintf( stderr, "%s\n", SDL_GetError());
      return( CGSizeZero);
   }

   return( CGSizeMake( rect.w / hdpi, rect.h / vdpi));
}


- (struct CGBitmapRect) os_canvas
{
   SDL_Rect   rect;

   assert( [NSThread mulleIsMainThread]);

   if( SDL_GetDisplayUsableBounds( _displayIndex, &rect))
   {
      fprintf( stderr, "%s\n", SDL_GetError());
      return( CGBitmapRectZero);
   }

   return( CGBitmapRectMake( rect.x, rect.y, rect.w, rect.h));
}


- (struct CGBitmapPoint) os_position
{
   SDL_Rect   rect;

   assert( [NSThread mulleIsMainThread]);

   if( SDL_GetDisplayUsableBounds( _displayIndex, &rect))
   {
      fprintf( stderr, "%s\n", SDL_GetError());
      return( CGBitmapPointZero);
   }

   return( CGBitmapPointMake( rect.x, rect.y));
}


- (BOOL) os_isPrimaryScreen
{
   assert( [NSThread mulleIsMainThread]);

   return( _displayIndex == 0);
}

@end
