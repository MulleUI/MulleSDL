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

- (instancetype) initWithDisplayIndex:(NSUInteger) index
{
   char   *name;

   _displayIndex = index;
   _infoLock     = [NSLock new];

   [self updateScreenInfo];

   name = [self os_nameUTF8String];
   if( ! name)
      name = MulleObjC_asprintf( "Unnamed monitor %td", _displayIndex);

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
   char              bits[ 5];   // r g b a x
   unsigned char     idx[ 5];   // r g b a x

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
         _info.frame.origin  = CGPointMakeWithIntegerPoint( [self os_position]);
         _info.frame.size    = CGSizeMake( mode.w, mode.h);
         _info.canvas        = CGRectMakeWithIntegerRect( [self os_canvas]);
         _info.contentScale  = [self os_contentScale];
         _info.physicalSize  = [self os_physicalSize];
         _info.dpi           = [self os_dpi];

#define R 0
#define G 1
#define B 2
#define A 3
#define X 4

         memset( bits, 0, sizeof( bits));
         memset( idx, X, sizeof( idx));

         switch( SDL_PIXELORDER( mode.format))
         {
         case SDL_PACKEDORDER_XRGB : idx[ 0] = 4; idx[ 1] = R; idx[ 2] = G; idx[ 3] = B; break;
         case SDL_PACKEDORDER_RGBX : idx[ 0] = R; idx[ 1] = G; idx[ 2] = B; idx[ 3] = X; break;
//         case SDL_ARRAYORDER_ARGB  :
         case SDL_PACKEDORDER_ARGB : idx[ 0] = A; idx[ 1] = R; idx[ 2] = G; idx[ 3] = B; break;
//         case SDL_ARRAYORDER_RGBA  :
         case SDL_PACKEDORDER_RGBA : idx[ 0] = R; idx[ 1] = G; idx[ 2] = B; idx[ 3] = A; break;
//         case SDL_ARRAYORDER_RGB   :
         case SDL_PACKEDORDER_XBGR : idx[ 0] = X; idx[ 1] = B; idx[ 2] = G; idx[ 3] = R; break;
//         case SDL_ARRAYORDER_BGR   :
         case SDL_PACKEDORDER_BGRX : idx[ 0] = B; idx[ 1] = G; idx[ 2] = R; idx[ 3] = X; break;
//         case SDL_ARRAYORDER_ABGR  :
         case SDL_PACKEDORDER_ABGR : idx[ 0] = A; idx[ 1] = B; idx[ 2] = G; idx[ 3] = R; break;
//         case SDL_ARRAYORDER_BGRA  :
         case SDL_PACKEDORDER_BGRA : idx[ 0] = B; idx[ 1] = G; idx[ 2] = R; idx[ 3] = A; break;
         }

         switch( SDL_PIXELLAYOUT( mode.format))
         {
         case SDL_PACKEDLAYOUT_332     : bits[ idx[ 0]] = 3;  bits[ idx[ 1]] = 3;  bits[ idx[ 2]] = 2;  break;
         case SDL_PACKEDLAYOUT_4444    : bits[ idx[ 0]] = 4;  bits[ idx[ 1]] = 4;  bits[ idx[ 2]] = 4;  bits[ idx[ 3]] = 4; break;
         case SDL_PACKEDLAYOUT_1555    : bits[ idx[ 0]] = 1;  bits[ idx[ 1]] = 5;  bits[ idx[ 2]] = 5;  bits[ idx[ 3]] = 5; break;
         case SDL_PACKEDLAYOUT_5551    : bits[ idx[ 0]] = 5;  bits[ idx[ 1]] = 5;  bits[ idx[ 2]] = 5;  bits[ idx[ 3]] = 1; break;
         case SDL_PACKEDLAYOUT_565     : bits[ idx[ 0]] = 5;  bits[ idx[ 1]] = 6;  bits[ idx[ 2]] = 5;  break;
         case SDL_PACKEDLAYOUT_8888    : bits[ idx[ 0]] = 8;  bits[ idx[ 1]] = 8;  bits[ idx[ 2]] = 8;  bits[ idx[ 3]] = 8; break;
         case SDL_PACKEDLAYOUT_2101010 : bits[ idx[ 0]] = 2;  bits[ idx[ 1]] = 10; bits[ idx[ 2]] = 10; bits[ idx[ 3]] = 10; break;
         case SDL_PACKEDLAYOUT_1010102 : bits[ idx[ 0]] = 10; bits[ idx[ 1]] = 10; bits[ idx[ 2]] = 10; bits[ idx[ 3]] = 2; break;
         }

         _info.colorBits[ 0] = bits[ 0];
         _info.colorBits[ 1] = bits[ 1];
         _info.colorBits[ 2] = bits[ 2];
         _info.colorBits[ 3] = bits[ 3];
                               // assume "ink" has a zero refresh rate
         _info.refreshRate   = mode.refresh_rate == 0.0 ? 0.0 : 1.0 / mode.refresh_rate;
      }
   }
   [_infoLock unlock];
}


- (void) getScreenInfo:(struct UIScreenInfo *) info
{
   NSLockingDo( _infoLock)
   {
      *info = _info;
   }
}

- (mulle_relativetime_t) refreshRate
{
   mulle_relativetime_t   refreshRate;

   NSLockingDo( _infoLock)
   {
      refreshRate = _info.refreshRate;
   }

   return( refreshRate);
}

- (CGRect) frame
{
   CGRect   rect;

   NSLockingDo( _infoLock)
   {
      rect = _info.frame;
   }

   return( rect);
}

- (CGRect) canvas
{
   CGRect   rect;

   NSLockingDo( _infoLock)
   {
      rect = _info.canvas;
   }

   return( rect);
}}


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
- (char *) os_nameUTF8String
{
   assert( [NSThread mulleIsMainThread]);

   return( (char *) SDL_GetDisplayName( _displayIndex));
}


- (CGVector) os_contentScale
{
   assert( [NSThread mulleIsMainThread]);

   return( CGVectorMake( 1, 1));
}

- (CGFloat) os_dpi
{
   float   hdpi, vdpi;

   if( SDL_GetDisplayDPI( _displayIndex, NULL, &hdpi, &vdpi))
   {
      fprintf( stderr, "SDL_GetDisplayDPI( %td): %s\n", _displayIndex, SDL_GetError());
      return( 72.0);  // Return a default value instead of -1.0
   }
   return( hdpi < vdpi ? hdpi : vdpi);
}


- (CGSize) os_physicalSize
{
   float       hdpi, vdpi;
   SDL_Rect    rect;

   assert( [NSThread mulleIsMainThread]);

   if( SDL_GetDisplayDPI( _displayIndex, NULL, &hdpi, &vdpi))
   {
      fprintf( stderr, "SDL_GetDisplayDPI( %td): %s\n", _displayIndex, SDL_GetError());
      return( CGSizeMake(42.0, 23.6) );  // Default to 19" monitor size like GLFW
   }

   if( SDL_GetDisplayBounds( _displayIndex, &rect))
   {
      fprintf( stderr, "SDL_GetDisplayBounds( %td): %s\n", _displayIndex, SDL_GetError());
      return( CGSizeMake(42.0, 23.6) );  // Default to 19" monitor size like GLFW
   }

   // dpi = dots per inch, rect.w = pixels (dots)
   return( CGSizeMake( rect.w / hdpi * 2.54 / 100.0,
                       rect.h / vdpi * 2.54 / 100.0));
}

- (CGPixelRect) os_canvas
{
   SDL_Rect   rect;

   assert( [NSThread mulleIsMainThread]);

   if( SDL_GetDisplayUsableBounds( _displayIndex, &rect))
   {
      fprintf( stderr, "%s\n", SDL_GetError());
      return( CGPixelRectZero);
   }

   return( CGPixelRectMake( rect.x, rect.y, rect.w, rect.h));
}


- (CGPixelPoint) os_position
{
   SDL_Rect   rect;

   assert( [NSThread mulleIsMainThread]);

   if( SDL_GetDisplayBounds( _displayIndex, &rect))
   {
      fprintf( stderr, "%s\n", SDL_GetError());
      return( CGPixelPointZero);
   }

   return( CGPixelPointMake( rect.x, rect.y));
}


- (BOOL) os_isPrimaryScreen
{
   assert( [NSThread mulleIsMainThread]);

   return( _displayIndex == 0);
}

@end

- (char *) UTF8String
{
   char   *s;

   s = MulleObjC_asprintf( "<%s %p \"%s\">",
                           MulleObjCInstanceGetClassNameUTF8String( self),
                           self,
                           _nameUTF8String);
   return( s);
}
