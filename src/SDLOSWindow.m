//
//  SDLOSWindow.m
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
#import "SDLOSWindow.h"

#import "import-private.h"

#import "SDLOSWindow+UIEvent.h"

#if defined( MULLE_SDL_USE_SOFTGLES2)
# include <mulle-aex-gl/gl_es2_impl.h>
# define HAVE_MULLE_AEX_GL 1
#endif

#ifdef MULLE_CG_BACKEND_D3D11
# define SDLOSWindowD3D11API  4
#endif


#if defined( MULLE_SDL_USE_SOFTGLES2) && defined( HAVE_MULLE_AEX_GL)
static int   aex_window_init( SDLOSWindow *self, int *width, int *height)
{
   struct UIOSWindowInfo   info;
   CGPixelSize             size;
   int                     h;
   int                     rc;
   int                     w;

   [self getOSWindowInfo:&info];
   size = UIOSWindowInfoGetFramebufferSize( &info);

   w = (int) size.width;
   h = (int) size.height;
   if( w < 1 || h < 1)
      return( -1);

   if( w == *width && h == *height)
      return( 0);

   rc = aex_gl_es2_context_init( 32, 16, 32, w, h);
   if( rc)
   {
      mulle_fprintf( stderr, "aex_gl_es2_context_init failed: %d\n", rc);
      *width  = 0;
      *height = 0;
      return( -1);
   }

   *width  = w;
   *height = h;
   return( 0);
}
#endif



@interface SDLOSWindow( UIEventFuture) < MulleObjCFuture>

- (void) _windowFramebufferResizeCallback:(CGPixelSize) size;

@end



#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wprotocol"
@implementation SDLOSWindow
#pragma clang diagnostic pop

struct mulle_allocator   SDL_allocator;

static void   free_bounce( void *block, struct mulle_allocator *allocator)
{
   SDL_free( block);
}

- (BOOL) __isUIOSWindow
{
   return( YES);
}


static struct
{
   mulle_atomic_pointer_t   shareIds;
   NSUInteger               _debuggingFlags;
} ClassStatic;



+ (void) initialize
{
   char   *s;

   // don't run again for subclass
   if( MulleObjCClassGetID( self) != @selector( SDLOSWindow))
      return;

   s = getenv( MULLE_C_STRINGIFY( SDLOSWindow) "DebuggingFlags");
   if( ! s)
      s = getenv( "UIOSWindowDebuggingFlags");
   if( ! s)
      s = getenv( "UIDebuggingFlags");
   if( s)
      ClassStatic._debuggingFlags = strtol( s, NULL, 0);
}


+ (void) setDebuggingFlags:(NSUInteger) flag   MULLE_OBJC_THREADSAFE_METHOD
{
   ClassStatic._debuggingFlags = flag;
}


+ (BOOL) usesSoftwareGLES2
{
#if defined( MULLE_SDL_USE_SOFTGLES2) && defined( HAVE_MULLE_AEX_GL)
   return( YES);
#else
   return( NO);
#endif
}



+ (void) load
{
   SDL_allocator.free = free_bounce;
}


// as we don't know, if we even use OpenGL here
static UIWindowDisplayBits   defaultFrameCallback( id <UIOSWindow> window_in)
{
   mulle_fprintf( stderr, "The SDL window needs a frameCallback.\n"
"Typically you can use something like this with OpenGL:\n"
"   static UIWindowDisplayBits  frameCallback( id <UIOSWindow> window_in)\n"
"   {\n"
"      SDLOSWindow   *window = MULLE_OBJC_CLASS_CAST( SDLOSWindow, window_in);\n"
"      CGPixelSize   framebufferSize;\n"
"\n"
"      framebufferSize = [window os_framebufferSize];\n"
"      glViewport( 0, 0, framebufferSize.width, framebufferSize.height);\n"
"      glClearColor( 0, 0, 0, 0);\n"
"      glClear( GL_COLOR_BUFFER_BIT);\n"
"      return( 0);  // or 1, if you are animating\n"
"   }\n"
"\n"
"   [window setFrameCallback:frameCallback];\n"
"\n");
   abort();
}


+ (instancetype) windowWithFrame:(CGRect) frame
                titleUTF8String:(char *) title
                      styleMask:(NSUInteger) styleMask
{
   SDLOSWindow *obj;

   obj = [self alloc];
   obj = [obj initWithFrame:frame
              titleUTF8String:title
                    styleMask:styleMask];
   obj = [obj autorelease];
   return(obj);
}

+ (instancetype) windowWithFrame:(CGRect) frame
                titleUTF8String:(char *) title
                      styleMask:(NSUInteger) styleMask
                  graphicsHints:(SDLGraphicsHints) graphicsHints
{
   SDLOSWindow *obj;

   obj = [self alloc];
   obj = [obj initWithFrame:frame
              titleUTF8String:title
                    styleMask:styleMask
                graphicsHints:graphicsHints];
   obj = [obj autorelease];
   return(obj);
}

// sharingWindow is retained. We will be able to share textures with it
+ (instancetype) windowWithFrame:(CGRect) frame
                titleUTF8String:(char *) title
                      styleMask:(NSUInteger) styleMask
                  graphicsHints:(SDLGraphicsHints) graphicsHints
                  sharingWindow:(id <UIOSWindow>) sharingWindow
{
   SDLOSWindow *obj;

   obj = [self alloc];
   obj = [obj initWithFrame:frame
              titleUTF8String:title
                    styleMask:styleMask
                graphicsHints:graphicsHints
                sharingWindow:sharingWindow];
   obj = [obj autorelease];
   return(obj);
}


#ifdef DEBUG
static void   break_on_me( void)
{
}
#endif



static UIGraphicsBackend  getWindowBackend( SDLOSWindow *window)
{
   int   forward;
   int   major;
   int   minor;
   int   flags;
   int   profile;

#ifdef MULLE_CG_BACKEND_D3D11
   if( window->_d3d11Device)
      return( UIGraphicsBackendDirectX11);
#endif

   if( window->_haveGraphicsContext)
   {
      SDL_GL_GetAttribute( SDL_GL_CONTEXT_MAJOR_VERSION, &major);
      SDL_GL_GetAttribute( SDL_GL_CONTEXT_MINOR_VERSION, &minor);
      SDL_GL_GetAttribute( SDL_GL_CONTEXT_PROFILE_MASK, &profile);

      if( profile == SDL_GL_CONTEXT_PROFILE_ES)
         return( major >= 3 ? UIGraphicsBackendGLES3 : UIGraphicsBackendGLES2);

      SDL_GL_GetAttribute( SDL_GL_CONTEXT_FLAGS, &flags);
      forward = (flags & SDL_GL_CONTEXT_FORWARD_COMPATIBLE_FLAG) ? YES : NO;

      if( (major == 3 && minor >= 2) || major > 3)
         return( forward ? UIGraphicsBackendGL3_2Forward : UIGraphicsBackendGL3_2);
      return( forward ? UIGraphicsBackendGL3Forward : UIGraphicsBackendGL3);
   }
   return( UIGraphicsBackendNone);
}



#define SDLOSWindowNoAPI        1
#define SDLOSWindowOpenGLESAPI  2
#define SDLOSWindowOpenGLAPI    3

// steal from:
//   https://cpp.hotexamples.com/examples/-/-/SDL_GL_SetAttribute/cpp-sdl_gl_setattribute-function-examples.html
//
// hope for fractional positioning in future ?
//
// gdb:
// b initWithFrame:titleUTF8String:styleMask:graphicsHints:sharingWindow:
//
- (instancetype) initWithFrame:(CGRect) frame
               titleUTF8String:(char *) title
                     styleMask:(NSUInteger) styleMask
                 graphicsHints:(SDLGraphicsHints) hints
                 sharingWindow:(id <UIOSWindow>) sharingWindow
{
   int          profile;
   int          major;
   int          minor;
   int          sharedFlags;
   int          sharedMajor;
   int          sharedMinor;
   int          sharedProfile;
   int          x;
   int          y;
   int          contextFlags;
   BOOL         haveActivated;
   int          windowFlags;

   assert( [NSThread mulleIsMainThread]);

   // convenience for code that doesn't call [UIApplication sharedInstance]
   // at the very start.
   if( ! UIApp)
   {
      [UIApplication sharedInstance];
      assert( UIApp);
   }

#ifdef DEBUG
   break_on_me();
#endif

#ifdef SDL_OS_WINDOW_DEBUGGING_FLAGS
   _debuggingFlags = SDL_OS_WINDOW_DEBUGGING_FLAGS;
#else
   _debuggingFlags = ClassStatic._debuggingFlags;
#endif

   // TODO: create windows invisible always, but make visible after first
   //       render call. pro: window won't show up empty for an unknown
   //       amount of time. con: window won't show up at all for an unknown
   //       amount of time.
   assert( ! sharingWindow || [sharingWindow isKindOfClass:[SDLOSWindow class]]);
   assert( ! sharingWindow || ((SDLOSWindow *) sharingWindow)->_window);

   if( ! styleMask)
      styleMask = SDLOSWindowStyleMaskDefault;

   if( SDLGraphicsHintsGetAPI( hints) != SDLOSWindowNoAPI)
      switch( SDLGraphicsHintsGetAPILibrary( hints))
      {
      case 0 :
      case 1 :
         break;

      case 2 :
      case 3 :
         mulle_fprintf( stderr, "error: SDL backend does not support explicit context creation API selection (requested lib=%d)\n",
                        SDLGraphicsHintsGetAPILibrary( hints));
         [self release];
         return( nil);

      default :
         mulle_fprintf( stderr, "error: unsupported context creation API selector lib=%d\n",
                        SDLGraphicsHintsGetAPILibrary( hints));
         [self release];
         return( nil);
      }

   // On Apple's OS X you must set the NSHighResolutionCapable Info.plist
   // property to YES, otherwise you will not receive a High DPI OpenGL canvas.

   windowFlags = SDL_WINDOW_HIDDEN | SDL_WINDOW_HIGH_PIXEL_DENSITY;

   if( SDLGraphicsHintsGetAPI( hints) != SDLOSWindowNoAPI)  // 1 == NO context!
#ifdef MULLE_CG_BACKEND_D3D11
      if( SDLGraphicsHintsGetAPI( hints) != SDLOSWindowD3D11API)
#endif
         windowFlags |= SDL_WINDOW_OPENGL;
   if( styleMask & UIWindowStyleBare)
      windowFlags |= SDL_WINDOW_BORDERLESS;
   if( styleMask & UIWindowStyleFloating)
      abort(); // don't have it
   if( styleMask & UIWindowStyleResizable)
      windowFlags |= SDL_WINDOW_RESIZABLE;

   // zero origin means: let window manager choose
   x = (int) frame.origin.x;
   y = (int) frame.origin.y;

   if( CGPointEqualToPoint( frame.origin, CGPointZero))
   {
      x = SDL_WINDOWPOS_UNDEFINED;
      y = SDL_WINDOWPOS_UNDEFINED;
   }
   else
      if( CGPointEqualToPoint( frame.origin, CGPointNull))
      {
         x = SDL_WINDOWPOS_CENTERED;
         y = SDL_WINDOWPOS_CENTERED;
      }


   /*
    * OpenGL Context Hints https://wiki.libsdl.org/
    */

   /*
    * Window Styling Hints
    */
//
// These function can only be called from main thread (see above)
//
// SDL_OPENGL_FORWARD_COMPAT specifies whether the OpenGL context has
// deprecated functionality removed.
// SDL_OPENGL_CORE_PROFILE is a subset of OpenGL similiar to OpenGLES
//
   if( SDLGraphicsHintsGetAPI( hints) != SDLOSWindowNoAPI)  // 1 == NO context!
   {
      if( styleMask & UIWindowOpenGLDeprecated)
      {
         hints = SDLGraphicsHintsBySettingAPI( hints, 3);     // setOpenGL
         hints = SDLGraphicsHintsBySettingProfile( hints, 0); // no core profile (guess)
         hints = SDLGraphicsHintsBySettingForward( hints, 0); // no forward

         assert( ! (styleMask & UIWindowOpenGLForward));
         assert( ! (styleMask & UIWindowOpenGLCoreProfile)) ;
      }

      //
      // theory here, if we acivate the sharingWindow context, i assume
      // that we will reuse th SDL_GL settings so we don't reset them
      // here or ?
      //
      haveActivated = NO;
      if( sharingWindow)
      {
         haveActivated = [sharingWindow os_tryActivateGraphicsContext];
         SDL_GL_SetAttribute( SDL_GL_SHARE_WITH_CURRENT_CONTEXT, 1);
         if( haveActivated)
         {
            sharedMajor   = 0;
            sharedMinor   = 0;
            sharedFlags   = 0;
            sharedProfile = 0;

            SDL_GL_GetAttribute( SDL_GL_CONTEXT_MAJOR_VERSION, &sharedMajor);
            SDL_GL_GetAttribute( SDL_GL_CONTEXT_MINOR_VERSION, &sharedMinor);
            SDL_GL_GetAttribute( SDL_GL_CONTEXT_FLAGS, &sharedFlags);
            SDL_GL_GetAttribute( SDL_GL_CONTEXT_PROFILE_MASK, &sharedProfile);

            if( SDLGraphicsHintsGetMajor( hints) != sharedMajor
                || SDLGraphicsHintsGetMinor( hints) != sharedMinor)
               mulle_fprintf( stderr, "warning: shared context forces version %d.%d\n",
                              sharedMajor,
                              sharedMinor);

            hints.major = sharedMajor;
            hints.minor = sharedMinor;
            hints = SDLGraphicsHintsBySettingForward( hints,
                                                      (sharedFlags & SDL_GL_CONTEXT_FORWARD_COMPATIBLE_FLAG) ? 1 : 0);
            switch( sharedProfile)
            {
            case SDL_GL_CONTEXT_PROFILE_CORE :
               hints = SDLGraphicsHintsBySettingAPI( hints, SDLOSWindowOpenGLAPI);
               hints = SDLGraphicsHintsBySettingProfile( hints, 1);
               break;

            case SDL_GL_CONTEXT_PROFILE_ES :
               hints = SDLGraphicsHintsBySettingAPI( hints, SDLOSWindowOpenGLESAPI);
               hints = SDLGraphicsHintsBySettingProfile( hints, 0);
               break;

            default :
               hints = SDLGraphicsHintsBySettingAPI( hints, SDLOSWindowOpenGLAPI);
               hints = SDLGraphicsHintsBySettingProfile( hints, 2);
            }
         }
      }
      else
      {
         SDL_GL_SetAttribute( SDL_GL_SHARE_WITH_CURRENT_CONTEXT, 0);
      }

      major = SDLGraphicsHintsGetMajor( hints);
      if( major)
      {
         SDL_GL_SetAttribute( SDL_GL_CONTEXT_MAJOR_VERSION, major);
         minor = SDLGraphicsHintsGetMinor( hints);
         SDL_GL_SetAttribute( SDL_GL_CONTEXT_MINOR_VERSION, minor);
      }

      // For OpenGL 3+ there is no "gimme" what you got, we demand :)
      if( (major > 3 || (major == 3 && minor >= 2)) &&
          ((SDLGraphicsHintsGetAPI( hints) == SDLOSWindowOpenGLAPI) ||
           (SDLGraphicsHintsGetAPI( hints) == SDLOSWindowOpenGLESAPI)))
      {
         if( styleMask & UIWindowOpenGLCoreProfile)
            hints = SDLGraphicsHintsBySettingProfile( hints, 1);
         else
            hints = SDLGraphicsHintsBySettingProfile( hints, 2);
      }

      // forward compatibility is actually fairly restrictive
      // https://www.glfw.org/docs/3.3/window_guide.html#SDL_OPENGL_FORWARD_COMPAT_hint

      contextFlags = 0;
      if( SDLGraphicsHintsGetForward( hints))
         contextFlags = SDL_GL_CONTEXT_FORWARD_COMPATIBLE_FLAG;
#ifdef DEBUG
      contextFlags |= SDL_GL_CONTEXT_DEBUG_FLAG;
#endif
      SDL_GL_SetAttribute( SDL_GL_CONTEXT_FLAGS, contextFlags);  // why not ?


      profile = SDL_GL_CONTEXT_PROFILE_COMPATIBILITY;
      switch( SDLGraphicsHintsGetProfile( hints))
      {
      case 1  : profile = SDL_GL_CONTEXT_PROFILE_CORE; break;
      }

      switch( SDLGraphicsHintsGetAPI( hints))
      {
      case 2  : profile = SDL_GL_CONTEXT_PROFILE_ES; break;
      }
      SDL_GL_SetAttribute( SDL_GL_CONTEXT_PROFILE_MASK, profile);
      SDL_GL_SetAttribute( SDL_GL_DOUBLEBUFFER, (styleMask & UIWindowStyleSingleBuffer) ? 0 : 1);
      SDL_GL_SetAttribute( SDL_GL_STENCIL_SIZE, 4); // needed for nanovg ?
      SDL_GL_SetAttribute( SDL_GL_ALPHA_SIZE, (styleMask & UIWindowStyleTransparent) ? 4 : 0);
   }

   // supposedly SDL_GL_SetAttribute must be set begore SDL_CreateWindow
   //
   _window = SDL_CreateWindow( title ? title : "", (int) frame.size.width, (int) frame.size.height, windowFlags);
   if( ! _window)
   {
      mulle_fprintf( stderr, "SDL_CreateWindow failed \"%s\"\n", SDL_GetError());
      [self release];
      return( nil);
   }

   // Set window position after creation in SDL3
   if( x != SDL_WINDOWPOS_UNDEFINED && x != SDL_WINDOWPOS_CENTERED)
      SDL_SetWindowPosition( _window, x, y);

   /*
    * Now create the context
    */
   if( SDLGraphicsHintsGetAPI( hints) != SDLOSWindowNoAPI)  // 1 == NO context!
   {
#ifdef MULLE_CG_BACKEND_D3D11
      if( SDLGraphicsHintsGetAPI( hints) == SDLOSWindowD3D11API)
      {
         _renderer = SDL_CreateRenderer( _window, "direct3d11");
         if( ! _renderer)
         {
            mulle_fprintf( stderr, "SDL_CreateRenderer(direct3d11) failed \"%s\"\n", SDL_GetError());
            [self release];
            return( nil);
         }
         SDL_PropertiesID props = SDL_GetRendererProperties( _renderer);
         _d3d11Device = SDL_GetPointerProperty( props, SDL_PROP_RENDERER_D3D11_DEVICE_POINTER, NULL);
         mulle_fprintf( stderr, "window %p created (D3D11 device %p)\n", _window, _d3d11Device);
      }
      else
#endif
      {
         _context = SDL_GL_CreateContext( _window);

         if( haveActivated)
            [sharingWindow os_deactivateGraphicsContext];

         if( ! _context)
         {
            mulle_fprintf( stderr, "SDL_GL_CreateContext failed \"%s\"\n", SDL_GetError());
            [self release];
            return( nil);
         }

         _sharingWindow = (SDLOSWindow *) [sharingWindow retain];
         if( ! _sharingWindow)
            _shareId = (NSInteger) _mulle_atomic_pointer_increment( &ClassStatic.shareIds) + 1;

         if( _sharingWindow)
            mulle_fprintf( stderr, "window %p (sharing with %p) created\n", _window, _sharingWindow);
         else
            mulle_fprintf( stderr, "window %p created\n", _window);
      }
   }

   // this is basically the "rendezvous" point where nanoVG latches unto
   // its also the receiver for OpenGL calls. That's why we need a window
   // to draw stuff
   //
   SDL_SetPointerProperty(SDL_GetWindowProperties(_window), "UIOSWindow", self);

   _mulle_atomic_pointer_nonatomic_write( &_needsRefresh, (void *) 1);

   _haveGraphicsContext         = (_context
#ifdef MULLE_CG_BACKEND_D3D11
                                  || _d3d11Device
#endif
                                  ) ? YES : NO;
   _backend                     = getWindowBackend( self);
#if defined( MULLE_SDL_USE_SOFTGLES2) && defined( HAVE_MULLE_AEX_GL)
   if( SDLGraphicsHintsGetAPI( hints) == SDLOSWindowNoAPI)
      _backend = UIGraphicsBackendGLES2;
#endif
   _frameCallback               = defaultFrameCallback;
   _otherRetainedEventsCallback = SDLOSWindowRetainedEventDefaultCallback;
   _scrollWheelSensitivity      = 20.0;
   _styleMask                   = styleMask;
   _uninitializedFramebuffer    = YES;
   _windowEventsCallback        = SDLOSWindowEventDefaultCallback;

// get initial state for some demos
   {
       float mx, my;
       SDL_GetMouseState(&mx, &my);
       _inputState.locationInWindow.x = mx;
       _inputState.locationInWindow.y = my;
   }

   assert( (SDLGraphicsHintsGetAPI( hints) == SDLOSWindowNoAPI && ! _haveGraphicsContext)
           || _haveGraphicsContext);

   if( ! (styleMask & UIWindowStyleHidden))
      [self os_show];

#ifdef DEBUG
   mulle_fprintf( stderr, "window style            : %s\n", [self os_windowInfoUTF8String]);
   mulle_fprintf( stderr, "window graphics context : %s\n", [self os_contextInfoUTF8String]);
#endif

   // read values once, afterwards these values are just updated by events
   // framerate by default
   _windowInfo.frameRate = UIWindowFrameRateAsync;

   [self updateWindowInfo];

   _contextLock = [NSLock new];     // NSRecursiveLock ?
   SDL_GL_MakeCurrent( NULL, NULL); // turn off to be consistent with lock

   // init afterwards
   _windowInfoLock  = [NSLock new];
   _inputStateLock  = [NSLock new];

   return( self);
}


- (instancetype) initWithFrame:(CGRect) frame
               titleUTF8String:(char *) title
                     styleMask:(NSUInteger) styleMask
                 graphicsHints:(SDLGraphicsHints) hints
{
   return( [self initWithFrame:frame
               titleUTF8String:title
                     styleMask:styleMask
                 graphicsHints:hints
                 sharingWindow:nil]);
}


- (instancetype) initWithFrame:(CGRect) frame
               titleUTF8String:(char *) title
                     styleMask:(NSUInteger) styleMask
{
   return( [self initWithFrame:frame
                titleUTF8String:title
                      styleMask:styleMask
                  graphicsHints:SDLGraphicsHintsDefault
                  sharingWindow:nil]);
}


- (void) finalize
{
   // keep render context locked. As the window/context will be unusuable
   // a deadlock seems preferable and easier to debug for misbehavers
   if( [_contextLock tryLock]) // if already locked don't deadlock here
      _mulle_atomic_pointer_write( &_atomicActiveThread, [NSThread currentThread]);

   [_sharingWindow autorelease];
   _sharingWindow = nil;

   if( _window)
      [self os_destroyWindow];

   [super finalize];
}


- (void) dealloc
{
   [_contextLock release];
   [_windowInfoLock release];
   [_inputStateLock release];

   SDL_free( _softwarePixels);

   [super dealloc];
}


- (id <UIOSWindow>) OSWindow
{
   return( self);
}


- (NSInteger) shareID
{
   return( _sharingWindow ? [_sharingWindow shareID] : _shareId);
}


- (NSThread *) activeThread
{
   return( _mulle_atomic_pointer_read( &_atomicActiveThread));
}


- (void) getOSWindowInfo:(struct UIOSWindowInfo *) info
{
   [_windowInfoLock lock];
   {
      *info = _windowInfo;
   }
   [_windowInfoLock unlock];
}


- (BOOL) frameRateLimiter
{
   BOOL   flag;

   [_windowInfoLock lock];
   {
      flag = _windowInfo.frameRateLimiter;
   }
   [_windowInfoLock unlock];

   return( flag);
}


- (void) setFrameRateLimiter:(BOOL) flag
{
   [_windowInfoLock lock];
   {
      _windowInfo.frameRateLimiter = flag;
   }
   [_windowInfoLock unlock];
}


- (mulle_relativetime_t) frameRate
{
   mulle_relativetime_t   frameRate;

   [_windowInfoLock lock];
   {
      frameRate = _windowInfo.frameRate;
   }
   [_windowInfoLock unlock];

   return( frameRate);
}


- (void) setFrameRate:(mulle_relativetime_t) frameRate
{
   [_windowInfoLock lock];
   {
      _windowInfo.frameRate = frameRate;
   }
   [_windowInfoLock unlock];
}



- (void) setFrameRateHz:(CGFloat) hz
{
   [self setFrameRate:hz <= 0.0 ? 0.0 : 1.0 / hz];
}


- (CGFloat) frameRateHz
{
   double   frameRate;

   frameRate = [self frameRate];
   if( frameRate <= 0.0f)
      return( 0.0f);
   if( isinf( frameRate)) // make positive infinity
      return( INFINITY);
   return( (CGFloat) (1.0 / frameRate));
}



- (NSUInteger) discardEventsMask
{
   void   *mask;

   mask = _mulle_atomic_pointer_read( &_discardEventsMask);
   return( (NSUInteger) mask);
}

- (void) setDiscardEventsMask:(NSUInteger) mask
{
    _mulle_atomic_pointer_write( &_discardEventsMask, (void *) mask);
}


- (id <UIScreen>) screenOrPrimaryScreen:(BOOL) flag
{
   struct UIOSWindowInfo   info;

   [self getOSWindowInfo:&info];

   // should work for fullscreen as well I believe
   return( [UIApp screenForFrame:info.base.frame
           primaryIfNoneMatches:flag]);
}


- (id <UIScreen>) screen
{
   return( [self screenOrPrimaryScreen:NO]);
}


- (void) os_destroyWindow
{
   if( _window)
   {
      SDL_DestroyWindow( _window);
      _window = NULL;
   }
}


- (void *) os_window
{
   return( _window);
}


- (BOOL) os_tryActivateGraphicsContext
{
   // can be called from any thread
   assert( _window);

   if( ! [_contextLock tryLock])
      return( NO);

   if( _haveGraphicsContext)
   {
      SDL_GL_MakeCurrent( _window, _context);
      _mulle_atomic_pointer_write( &_atomicActiveThread, [NSThread currentThread]);
   }
#if defined( MULLE_SDL_USE_SOFTGLES2) && defined( HAVE_MULLE_AEX_GL)
   else
   {
      if( _softwareThread != [NSThread currentThread])
      {
         _softwareWidth  = 0;
         _softwareHeight = 0;
         _softwareThread = [NSThread currentThread];
      }
      if( aex_window_init( self, &_softwareWidth, &_softwareHeight))
      {
         [_contextLock unlock];
         return( NO);
      }
      _mulle_atomic_pointer_write( &_atomicActiveThread, [NSThread currentThread]);
   }
#endif
   return( YES);
}


// bind GL context of the window to the current thread
- (void) os_activateGraphicsContext
{
   // can be called from any thread
   assert( _window);

   [_contextLock lock];
   if( _haveGraphicsContext)
   {
      SDL_GL_MakeCurrent( _window, _context);
      _mulle_atomic_pointer_write( &_atomicActiveThread, [NSThread currentThread]);
   }
#if defined( MULLE_SDL_USE_SOFTGLES2) && defined( HAVE_MULLE_AEX_GL)
   else
   {
      if( _softwareThread != [NSThread currentThread])
      {
         _softwareWidth  = 0;
         _softwareHeight = 0;
         _softwareThread = [NSThread currentThread];
      }
      if( ! aex_window_init( self, &_softwareWidth, &_softwareHeight))
         _mulle_atomic_pointer_write( &_atomicActiveThread, [NSThread currentThread]);
   }
#endif
}


- (void) os_deactivateGraphicsContext
{
   // can be called from any thread
   assert( _window);

   if( _haveGraphicsContext)
   {
      SDL_GL_MakeCurrent( _window, NULL);
      _mulle_atomic_pointer_write( &_atomicActiveThread, NULL);
   }
#if defined( MULLE_SDL_USE_SOFTGLES2) && defined( HAVE_MULLE_AEX_GL)
   else
      _mulle_atomic_pointer_write( &_atomicActiveThread, NULL);
#endif
   [_contextLock unlock];
}


- (void) os_setTitleUTF8String:(char *) s
{
   assert( [NSThread mulleIsMainThread]);
   assert( _window);

   s = s ? s : "";

   SDL_SetWindowTitle( _window, s);
}



static char  *context_api_utf8string( int value)
{
   switch( value)
   {
   case 0   : return( "NONE");
   case 1   : return( "GLES");
   default  : return( "GL");
   }
}


static char  *context_profile_utf8string( int value)
{
   switch( value)
   {
   case SDL_GL_CONTEXT_PROFILE_COMPATIBILITY : return( "Full_API");
   case SDL_GL_CONTEXT_PROFILE_CORE          : return( "Core_API");
   case SDL_GL_CONTEXT_PROFILE_ES            : return( "ES_API");
   default                                   : return( "?");
   }
}


struct os_context_info
{
   int    api;
   int    profile;
   int    major;
   int    minor;
   int    forward;
};


- (void *) backendDevicePointer
{
#ifdef MULLE_CG_BACKEND_D3D11
   return( _d3d11Device);
#else
   return( NULL);
#endif
}


- (char *) os_contextInfoUTF8String
{
   struct os_context_info   info;
   int                      flags;
   int                      samples;
   char                     *s;
   char                     *profile_s;
   char                     *profile_prefix;
   char                     *forward_s;
   char                     *forward_prefix;
   char                     *msaa_s;
   char                     *renderer;
   int                      sdl_version;
   BOOL                     haveActivated;

   assert( [NSThread mulleIsMainThread]);

   memset( &info, 0, sizeof( info));
   samples  = 0;
   renderer = NULL;

   if( _context)
   {
      // need context active here
      haveActivated = [self os_tryActivateGraphicsContext];
      {
         SDL_GL_GetAttribute( SDL_GL_CONTEXT_MAJOR_VERSION, &info.major);
         SDL_GL_GetAttribute( SDL_GL_CONTEXT_MINOR_VERSION, &info.minor);
         SDL_GL_GetAttribute( SDL_GL_CONTEXT_PROFILE_MASK, &info.profile);
         SDL_GL_GetAttribute( SDL_GL_CONTEXT_FLAGS, &flags);
         SDL_GL_GetAttribute( SDL_GL_MULTISAMPLESAMPLES, &samples);

         // get renderer string while context is active (GL_RENDERER = 0x1F01)
         {
            typedef const char *(*gl_get_string_f)( unsigned int);
            gl_get_string_f   glGetString;
            const char        *tmp;

            glGetString = (gl_get_string_f) SDL_GL_GetProcAddress( "glGetString");
            if( glGetString)
            {
               tmp = (*glGetString)( 0x1F01);
               if( tmp)
                  renderer = MulleObjC_asprintf( "%s", tmp);
            }
         }
      }
      if( haveActivated)
         [self os_deactivateGraphicsContext];

      if( ! renderer)
         renderer = "unknown";

      info.forward  = (flags & SDL_GL_CONTEXT_FORWARD_COMPATIBLE_FLAG) ? 1 : NO;

      if( info.profile == SDL_GL_CONTEXT_PROFILE_ES)
         info.api = 1;
      else
         info.api = 2;
   }
   else
      renderer = "none";

   profile_s      = context_profile_utf8string( info.profile);
   profile_prefix = *profile_s ? " " : "";
   forward_s      = info.forward ? "forward" : "";
   forward_prefix = *forward_s ? " " : "";

   if( samples > 0)
      msaa_s = MulleObjC_asprintf( "MSAA%d", samples);
   else
      msaa_s = "NOAA";

   sdl_version = SDL_GetVersion();

   s = MulleObjC_asprintf( "%s %u.%u.%u%s%s%s%s %s [%s] - SDL v%d.%d.%d",
                           context_api_utf8string( info.api),
                           info.major,
                           info.minor,
                           0,
                           profile_prefix,
                           profile_s,
                           forward_prefix,
                           forward_s,
                           msaa_s,
                           renderer,
                           SDL_VERSIONNUM_MAJOR( sdl_version),
                           SDL_VERSIONNUM_MINOR( sdl_version),
                           SDL_VERSIONNUM_MICRO( sdl_version));
   return( s);
}


static struct
{
   unsigned int  key;
   char          *value;
   char          *inv_value;
} attribute_map[] =
{
   { SDL_WINDOW_RESIZABLE,        "resizable",   "fixed"     },
   { SDL_WINDOW_BORDERLESS,       "bare",        "decorated" },
};


- (char *) os_windowInfoUTF8String
{
   char           *values[ 5];
   unsigned int   i;
   char           *s;
   Uint64         flags;
   int            v;
   BOOL           haveActivated;
   float          opacity;

   assert( [NSThread mulleIsMainThread]);

   flags = SDL_GetWindowFlags( _window);

   for( i = 0; i < 2; i++)
      values[ i] = (flags & attribute_map[ i].key)
                     ? attribute_map[ i].value
                     : attribute_map[ i].inv_value;

   values[ 2] = SDL_GetWindowFlags(_window) & SDL_WINDOW_HIDDEN ? "invisible" : "visible";
   
   opacity = SDL_GetWindowOpacity( _window);
   values[ 3] = opacity < 1.00 ? "transparent" : "opaque";

   v = 0;
   if( _context)
   {
      // need context active here
      haveActivated = [self os_tryActivateGraphicsContext];
      {
         SDL_GL_GetAttribute( SDL_GL_DOUBLEBUFFER, &v);
      }
      if( haveActivated)
         [self os_deactivateGraphicsContext];
   }

   values[ 4] = v == 0 ? "single" : "double";


   s = MulleObjC_asprintf( "%s,%s,%s,%s,%s",
                           values[ 0],
                           values[ 1],
                           values[ 2],
                           values[ 3],
                           values[ 4]);
   return( s);
}


- (void) os_swapBuffers
{
   // can be called from any thread
   // it'as assume that context need not be active here, but is it true ?
   assert( _window);

#if defined( MULLE_SDL_USE_SOFTGLES2) && defined( HAVE_MULLE_AEX_GL)
   if( _softwareWidth > 0 && _softwareHeight > 0)
   {
      unsigned char   *p0;
      unsigned char   *p1;
      unsigned char   tmp;
      NSUInteger      needed;
      int             i;
      int             x;
      int             y;

      needed = (NSUInteger) _softwareWidth * _softwareHeight * 4;
      if( needed > _softwarePixelCapacity)
      {
         p0 = SDL_realloc( _softwarePixels, needed);
         if( ! p0)
         {
            mulle_fprintf( stderr, "could not allocate software framebuffer\n");
            return;
         }
         _softwarePixels         = p0;
         _softwarePixelCapacity  = needed;
      }

      aex_gl_es2_ReadPixels( 0, 0,
                             _softwareWidth, _softwareHeight,
                             GL_ES2_RGBA, GL_ES2_UNSIGNED_BYTE,
                             _softwarePixels);

      for( y = 0; y < _softwareHeight / 2; y++)
         for( x = 0; x < _softwareWidth; x++)
         {
            p0 = (unsigned char *) _softwarePixels
                 + ((NSUInteger) y * _softwareWidth + x) * 4;
            p1 = (unsigned char *) _softwarePixels
                 + ((NSUInteger) (_softwareHeight - 1 - y) * _softwareWidth + x) * 4;
            for( i = 0; i < 4; i++)
            {
               tmp  = p0[ i];
               p0[ i] = p1[ i];
               p1[ i] = tmp;
            }
         }

      [self os_presentRGBABytes:_softwarePixels
                           size:CGPixelSizeMake( _softwareWidth, _softwareHeight)];
      _lastSwapBuffersTimestamp = mulle_absolutetime_now();
      return;
   }
#endif

   // On macOS, make sure you bind 0 to the draw framebuffer before swapping
   // the window, otherwise nothing will happen. If you aren't using
   // glBindFramebuffer(), this is the default and you won't have to do
   // anything extra.
   if( _haveGraphicsContext)
   {
      // https://github.com/glfw/glfw/issues/2109
      if( ! (SDL_GetWindowFlags( _window) & SDL_WINDOW_HIDDEN))
      {
         SDL_GL_SwapWindow( _window);
         _lastSwapBuffersTimestamp = mulle_absolutetime_now();
      }
   }
}


- (BOOL) os_presentRGBABytes:(void *) bytes
                        size:(CGPixelSize) size
{
   SDL_Surface   *destination;
   SDL_Surface   *source;

   // can be called from any thread, but normally from the render thread
   assert( _window);

   if( ! bytes || size.width < 1.0 || size.height < 1.0)
      return( NO);

   destination = SDL_GetWindowSurface( _window);
   if( ! destination)
   {
      mulle_fprintf( stderr, "SDL_GetWindowSurface failed \"%s\"\n", SDL_GetError());
      return( NO);
   }

   source = SDL_CreateSurfaceFrom( (int) size.width,
                                   (int) size.height,
                                   SDL_PIXELFORMAT_RGBA32,
                                   bytes,
                                   (int) size.width * 4);
   if( ! source)
   {
      mulle_fprintf( stderr, "SDL_CreateSurfaceFrom failed \"%s\"\n", SDL_GetError());
      return( NO);
   }

   if( ! SDL_BlitSurface( source, NULL, destination, NULL))
   {
      mulle_fprintf( stderr, "SDL_BlitSurface failed \"%s\"\n", SDL_GetError());
      SDL_DestroySurface( source);
      return( NO);
   }

   SDL_DestroySurface( source);

   if( ! SDL_UpdateWindowSurface( _window))
   {
      mulle_fprintf( stderr, "SDL_UpdateWindowSurface failed \"%s\"\n", SDL_GetError());
      return( NO);
   }

   return( YES);
}

// hmm, need to thread protect this...
- (mulle_absolutetime_t) lastSwapBuffersTimestamp
{
   return( _lastSwapBuffersTimestamp);
}



- (void) os_setSwapInterval:(NSUInteger) value
{
   // can be called from any thread
   if( _haveGraphicsContext)
      SDL_GL_SetSwapInterval( (int) value);  // need for smooth pointer/control sync
}


- (void) os_requestClose
{
   SDL_Event    event;

   // can be called from any thread
   assert( _window);

   event.type             = SDL_EVENT_WINDOW_CLOSE_REQUESTED;
   event.window.windowID  = SDL_GetWindowID( _window);

   SDL_PushEvent( &event);
}


- (BOOL) os_windowShouldClose
{
   // can be called from any thread
   assert( _window);

   return( _windowShouldClose);
}


- (void) os_cancelClose
{
   // can be called from any thread
   _windowShouldClose = NO;
}


- (void) applicationDidAddWindow:(UIApplication *) app
{
   assert( [NSThread mulleIsMainThread]);
   // ignore
}


- (void) applicationDidRemoveWindow:(UIApplication *) app
{
   assert( [NSThread mulleIsMainThread]);
   [self mullePerformFinalize];
}



- (BOOL) shouldClose
{
   return( _windowShouldClose);
}


- (void) os_show
{
   assert( [NSThread mulleIsMainThread]);
   assert( _window);

   SDL_ShowWindow( _window);
}


- (void) os_hide
{
   assert( [NSThread mulleIsMainThread]);
   assert( _window);

   SDL_HideWindow( _window);
}


- (CGPoint) os_windowPosition
{
   int   x;
   int   y;

   assert( [NSThread mulleIsMainThread]);
   assert( _window);

   SDL_GetWindowPosition( _window, &x, &y);
   return( CGPointMake( x, y));
}


- (CGSize) os_windowSize
{
   int   w;
   int   h;

   assert( [NSThread mulleIsMainThread]);
   assert( _window);

   SDL_GetWindowSize( _window, &w, &h);
   return( CGSizeMake( w, h));
}


- (CGRect) os_windowFrame
{
   int      x;
   int      y;
   int      w;
   int      h;
   CGRect   frame;

   assert( [NSThread mulleIsMainThread]);
   assert( _window);

   SDL_GetWindowPosition( _window, &x, &y);
   SDL_GetWindowSize( _window, &w, &h);  // just to be sure...

   frame.origin = CGPointMake( x, y);
   frame.size   = CGSizeMake( w, h);
   return( frame);
}


- (void) os_setWindowPosition:(CGPoint) origin
{
   assert( [NSThread mulleIsMainThread]);
   assert( _window);

   SDL_SetWindowPosition( _window, (int) origin.x, (int) origin.y);
}


- (void) os_setWindowSize:(CGSize) size
{
   assert( [NSThread mulleIsMainThread]);
   assert( _window);

   SDL_SetWindowSize( _window, (int) size.width, (int) size.height);
}


- (void) os_setWindowFrame:(CGRect) rect
{
   assert( [NSThread mulleIsMainThread]);
   assert( _window);

   SDL_SetWindowPosition( _window, (int) rect.origin.x, (int) rect.origin.y);
   SDL_SetWindowSize( _window, (int) rect.size.width, (int) rect.size.height);
}


- (CGPixelSize) os_framebufferSize
{
   int   w;
   int   h;

   assert( [NSThread mulleIsMainThread]);
   assert( _window);

   SDL_GetWindowSizeInPixels( _window, &w, &h);
   return( CGPixelSizeMake( w, h));
}


- (CGVector) os_UIScale
{
//   float xscale, yscale;

//   glfwGetWindowContentScale( _window, &xscale, &yscale);
//   return( CGVectorMake( xscale, yscale));
   return( CGVectorMake( 1.0, 1.0));
}


- (void) os_setCursor:(UICursor *) cursor
{
   assert( [NSThread mulleIsMainThread]);
   assert( _window);

   SDL_SetCursor( cursor);
}


- (void) os_setCursorCaptured:(BOOL) captured
{
   assert( [NSThread mulleIsMainThread]);
   assert( _window);

   SDL_SetWindowRelativeMouseMode( _window, captured ? true : false);
}


//
// OS Pasteboard
// prefix with os ?
- (char *) pasteboardCString
{
   char   *s;

   assert( [NSThread mulleIsMainThread]);
   assert( _window);

   s = (char *) SDL_GetClipboardText();
   if( s)
      s = MulleObjCAutoreleaseAllocation( s, &SDL_allocator);
   return( s);
}


- (void) setPasteboardCString:(char *) s
{
   assert( [NSThread mulleIsMainThread]);
   assert( _window);

   SDL_SetClipboardText( s ? s : "");
}


//
// This flag is set by the OS (or the window thread) to indicate that
// either the most current offscreen buffer should be now copied to the
// foreground window (thread) or that everything needs to be drawn
// (direct)
//
- (void) setNeedsRefresh
{
   _mulle_atomic_pointer_write( &_needsRefresh, (void *) 1);

   //
   // this should preempt a waiting UIApplication (unless busy executing
   // events, which it shouldn't :) and then it will ask us if we need
   // to draw the frame...
   //
   [[UIApplication sharedInstance] os_sendEmptyEvent];
}


- (mulle_relativetime_t) displayFrameIfNeeded:(mulle_absolutetime_t) now
{
   mulle_relativetime_t   diff;
   mulle_relativetime_t   left;
   mulle_relativetime_t   frameRate;
   NSUInteger             displayBits;

   assert( [NSThread mulleIsMainThread]);

   frameRate = [self frameRate];

   if( _mulle_atomic_pointer_read( &_needsRefresh) == NULL)
   {
      // if we don't need a refresh, check if we can wait another frame.
      // if yes, return the temporal distance.
      //
      diff = (now - _lastSwapBuffersTimestamp);
      assert( now > _lastSwapBuffersTimestamp);

      left = frameRate - diff;

//      mulle_fprintf( stderr, "%p - frameRate:%.4f now:%.4f last:%.4f diff:%.4f left %.4fs\n",
//                           self, _frameRate, now, _lastSwapBuffersTimestamp, diff, left);

      if( left > 0.0)
         return( left);
   }

   // reset to 0, if this fails.. hmm a) it shouldn't b) it should if we
   // are framerate refreshing c) if it physically fails, just redraw again
   // next time, someone wants it maybe
   _mulle_atomic_pointer_cas( &_needsRefresh, (void *) 0, (void *) 1);

   [self os_activateGraphicsContext];
   {
     displayBits = (*self->_frameCallback)( self);
     [self os_swapBuffers];
   }
   [self os_deactivateGraphicsContext];

//   mulle_fprintf( stderr, "%p - swapped now:%.4f really:%.4f\n",
//                           self, now, mulle_absolutetime_now());

   return( (displayBits & UIWindowDisplayNeedsAnimation)
           ? _windowInfo.frameRate
           : frameRate);
}


- (void) setWindowEventsCallback:(SDLOSWindowEventCallback_t) callback
{
   _windowEventsCallback = callback;
   if( callback)
      [self os_initWindowEvents];
}


- (void) setOtherRetainedEventsCallback:(SDLOSWindowRetainedEventCallback_t) callback
{
   _otherRetainedEventsCallback = callback;
   if( callback)
      [self os_initInputEvents];
}


- (void) eventHandlingWithFrameRate:(mulle_relativetime_t) frameRate
{
   MULLE_C_UNUSED( frameRate);
   // SDLOS windows handles events immediately
   // with the above callbacks
}



- (void) syncOSWindowPropertyChangesIfNeeded
{
   // SDLOS windows property changes immediately
}


- (void) os_initEvents
{
   [self os_initWindowEvents];
   [self os_initInputEvents];
}


- (void) os_finalizeEvents
{
   [self os_finalizeInputEvents];
   [self os_finalizeWindowEvents];
}


- (void) os_pollInputState:(struct UIInputState *) state
{
   float        x, y;
   Uint32       sdlMouseButtons;
   SDL_Keymod   sdlModifierState;

   memset( state, 0, sizeof( struct UIInputState));

   sdlMouseButtons           = SDL_GetMouseState( &x, &y);

   state->locationInWindow.x = x;
   state->locationInWindow.y = y;
   state->buttonStates       = mapMouseButtons( sdlMouseButtons);

   sdlModifierState          = SDL_GetModState();
   state->keyModifiers       = mapModifierState( sdlModifierState);

   state->keyStates._count   = [self os_pressedKeys:state->keyStates._keys
                                              count:UIKeyStatesMaxKeys];
}



- (struct UIInputState) inputState
{
   struct UIInputState  rval;

   NSLockingDo( _inputStateLock)
   {
      rval = _inputState;
   }
   return( rval);
}


- (CGPoint) mouseLocation
{
   CGPoint  rval;

   NSLockingDo( _inputStateLock)
   {
      rval = _inputState.locationInWindow;
   }
   return( rval);
}


- (NSUInteger) buttonStates
{
   NSUInteger  rval;

   NSLockingDo( _inputStateLock)
   {
      rval = _inputState.buttonStates;
   }
   return( rval);
}


- (NSUInteger) keyModifiers
{
   NSUInteger  rval;

   NSLockingDo( _inputStateLock)
   {
      rval = _inputState.keyModifiers;
   }
   return( rval);
}



- (struct UIKeyStates) keyStates
{
   struct UIKeyStates  rval;

   NSLockingDo( _inputStateLock)
   {
      rval = _inputState.keyStates;
   }
   return( rval);
}


- (NSUInteger) pressedKeys:(NSUInteger *) keys
                     count:(NSUInteger) count
{
   NSUInteger   n;

   NSLockingDo( _inputStateLock)
   {
      n = UIKeyStatesGetPressedKeys( UIInputStateGetKeyStates( &_inputState), keys, count);
   }
   return( n);
}


#pragma mark - UIWindow / UIEventReceiver protocol stubs


- (void) applicationDidChangeWindowCount:(NSUInteger) count
{
   // no-op: SDLOSWindow delegates window-level behaviour to UIWindow
}


+ (NSUInteger) effectiveWindowStyleMask:(NSUInteger) styleMask
                          graphicsHints:(UIOSWindowGraphicsHints) hints
{
   // SDL backend: honor the requested styleMask unchanged for now. If an SDL
   // renderer (e.g. D3D11/Metal) turns out to lack the retained shared-texture
   // path, drop those bits here the way GLFWOSWindow does.
   return( styleMask);
}


- (id) firstResponder
{
   return( nil);
}


- (UIWindowEvent *) handleWindowEvent:(UIWindowEvent *) event
{
   return( event);
}


- (void) receiveRetainedEvent:(UIEvent *) event
{
   [event release];
}

@end
