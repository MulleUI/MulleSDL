//
// Copyright (c) 2021 Nat!, Mulle kybernetiK
//
#import "SDLOSWindow+UIEvent.h"
#import "import-private.h"
#import <MulleUIApplication/UIOSWindow+DebugPrivate.h>
#define CALLBACK_DEBUG


//#define MOUSE_MOTION_CALLBACK_DEBUG  // enable and turn CALLBACK_DEBUG on

@interface SDLOSWindow( UIEventFuture)

- (void) _windowMoveCallback:(SDL_WindowEvent *) position;
- (void) _windowResizeCallback:(SDL_WindowEvent *) size;
- (void) _windowCloseCallback;
- (void) _windowRefreshCallback;

- (void) _updateWindowRefreshRate;

@end

@implementation SDLOSWindow ( UIEvent)


static inline int shouldDiscardEvent(SDLOSWindow *self, NSUInteger eventType)
{
   NSUInteger mask;

   mask = (NSUInteger)_mulle_atomic_pointer_read(&self->_discardEventsMask);
   return(mask & eventType);
}



void   SDLOSWindowEventDefaultCallback( SDLOSWindow *window, UIWindowEvent *event)
{
   [window->_windowEventsReceiver handleWindowEvent:event];
}


void   SDLOSWindowRetainedEventDefaultCallback( SDLOSWindow *window,
                                                 NS_CONSUMED UIEvent *retainedEvent)
{
   [window->_eventsReceiver receiveRetainedEvent:retainedEvent];
}



- (void) os_initWindowEvents
{
   assert( _window);

   assert( [NSThread mulleIsMainThread]);
}


- (void) os_finalizeWindowEvents
{
   assert( _window);

   assert( [NSThread mulleIsMainThread]);
}




- (void) _updateWindowRefreshRate
{
   id <UIScreen>   screen;

   if(!UIApp)
      UIOSWindowLog("UIApp is not available, as +sharedInstance hasn't been called.");

   screen = [UIApp screenForFrame:_windowInfo.base.frame
             primaryIfNoneMatches:YES];

   _windowInfo.refreshRate = screen ? [screen refreshRate] : UIScreenAssumedRefreshRate;
}


- (void) updateWindowInfo
{
   struct CGWindowInfo     info;

   info = CGWindowInfoSFMakeVector( [self os_windowFrame],
                                    [self os_framebufferSize],
                                    [self os_UIScale]);
   [_windowInfoLock lock];
   {
      _windowInfo.base = info;
      [self _updateWindowRefreshRate];
   }
   [_windowInfoLock unlock];
}



/*
 * Special window events to be handled by UIApplication
 */
//
// callbacks from window events (via SDL). It is NOT known if the event coming
// in is a direct callback from the host OS or if it has been queued by glfw
// and released during "waitForEvents" or "pollEvents." (See glfw3 events dox)
//
// What is unknown is, if the executing thread of a callback is always the
// mainThread. It is assumed here, though. The "core" windows events are
// handled immediately and they are handled on the main thread (or the main
// UIEvent thread).
//
//
// Move callback like refresh callback induces flicker
//
- (void) _windowMoveCallback:(SDL_WindowEvent *) sdlEvent
{
   UIWindowEvent          *event;
   CGPixelPoint   position;
   UIOSWindowEventLog("");
   position = CGPixelPointMake( sdlEvent->data1, sdlEvent->data2);

//   fprintf( stderr, "%p moved: x=%d y=%d\n", self, xpos, ypos);
   [_windowInfoLock lock];
   {
      _windowInfo.base.frame.origin = CGPointMakeWithPixelPoint( position);
      [self _updateWindowRefreshRate];
   }
   [_windowInfoLock unlock];

   event = [[[UIWindowMoveEvent alloc] initWithOrigin:position] autorelease];
   _windowEventsCallback( self, event);
}

- (void) _windowResizeCallback:(SDL_WindowEvent *) sdlEvent
{
     UIWindowEvent         *event;
     CGPixelSize   size;

     UIOSWindowEventLog("w=%d h=%d", sdlEvent->data1, sdlEvent->data2);

     size = CGPixelSizeMake(sdlEvent->data1, sdlEvent->data2);

     [_windowInfoLock lock];
     {
       _windowInfo.base.frame.size = CGSizeMakeWithPixelSize(size);
       [self _updateWindowRefreshRate];
       _uninitializedFramebuffer = YES;  // Add this line
     }
     [_windowInfoLock unlock];

     event = [[[UIWindowResizeEvent alloc] initWithSize:size] autorelease];
     _windowEventsCallback(self, event);
}

//
//- (void) _windowFramebufferResizeCallback:(CGPixelSize) size
//{
//   UIWindowEvent   *event;
//
//#if defined( CALLBACK_DEBUG) || defined( RESIZE_CALLBACK_DEBUG)
//    MulleUILog( "w=%td h=%td", size.width, size.height);
//#endif
//   [_windowInfoLock lock];
//   {
//      _windowInfo.base.framebufferSize = size;
//   }
//   [_windowInfoLock unlock];
//
//   event = [[[UIWindowFramebufferResizeEvent alloc] initWithSize:size] autorelease];
//
//   // TODO: we should do this atomically
//   //
//   _windowEventsCallback( self, event);
//}


- (void) _windowRefreshCallback
{
   UIWindowEvent   *event;

#if defined( CALLBACK_DEBUG) || defined( RESIZE_CALLBACK_DEBUG)
   MulleUILog("");
#endif

   event = [[[UIWindowRefreshEvent alloc] init] autorelease];
//   [self receiveRetainedEvent:event];
   _uninitializedFramebuffer = YES;
   _windowEventsCallback( self, event);
}


- (void) _windowCloseCallback
{
   UIWindowEvent   *event;

#ifdef CALLBACK_DEBUG
   MulleUILog("");
#endif

   _windowShouldClose = YES;

   event = [[[UIWindowCloseEvent alloc] init] autorelease];
  _windowEventsCallback( self, event);
}


static NSUInteger  mapScanCode( NSUInteger code)
{
   return( code);
}


static NSUInteger  mapKeyCode( NSUInteger key)
{
   // printable keys need no mapping
   if( key >= ' ' && key < 127)
      return( key);

   switch( key)
   {
   case SDLK_RETURN       : return( UIEventKeyEnter);
   case SDLK_ESCAPE       : return( UIEventKeyEscape);
   case SDLK_BACKSPACE    : return( UIEventKeyBackspace);
   case SDLK_TAB          : return( UIEventKeyTab);

   case SDLK_CAPSLOCK     : return( UIEventKeyCapsLock);

   case SDLK_F1           : return( UIEventKeyF1);
   case SDLK_F2           : return( UIEventKeyF2);
   case SDLK_F3           : return( UIEventKeyF3);
   case SDLK_F4           : return( UIEventKeyF4);
   case SDLK_F5           : return( UIEventKeyF5);
   case SDLK_F6           : return( UIEventKeyF6);
   case SDLK_F7           : return( UIEventKeyF7);
   case SDLK_F8           : return( UIEventKeyF8);
   case SDLK_F9           : return( UIEventKeyF9);
   case SDLK_F10          : return( UIEventKeyF10);
   case SDLK_F11          : return( UIEventKeyF11);
   case SDLK_F12          : return( UIEventKeyF12);
   case SDLK_F13          : return( UIEventKeyF13);
   case SDLK_F14          : return( UIEventKeyF14);
   case SDLK_F15          : return( UIEventKeyF15);
   case SDLK_F16          : return( UIEventKeyF16);
   case SDLK_F17          : return( UIEventKeyF17);
   case SDLK_F18          : return( UIEventKeyF18);
   case SDLK_F19          : return( UIEventKeyF19);
   case SDLK_F20          : return( UIEventKeyF20);
   case SDLK_F21          : return( UIEventKeyF21);
   case SDLK_F22          : return( UIEventKeyF22);
   case SDLK_F23          : return( UIEventKeyF23);
   case SDLK_F24          : return( UIEventKeyF24);

   case SDLK_PRINTSCREEN  : return( UIEventKeyPrintScreen);
   case SDLK_SCROLLLOCK   : return( UIEventKeyScrollLock);
   case SDLK_PAUSE        : return( UIEventKeyPause);
   case SDLK_INSERT       : return( UIEventKeyInsert);
   case SDLK_HOME         : return( UIEventKeyHome);
   case SDLK_PAGEUP       : return( UIEventKeyPageUp);
   case SDLK_DELETE       : return( UIEventKeyDelete);
   case SDLK_END          : return( UIEventKeyEnd);
   case SDLK_PAGEDOWN     : return( UIEventKeyPageDown);
   case SDLK_RIGHT        : return( UIEventKeyRight);
   case SDLK_LEFT         : return( UIEventKeyLeft);
   case SDLK_DOWN         : return( UIEventKeyDown);
   case SDLK_UP           : return( UIEventKeyUp);

   case SDLK_KP_DIVIDE    : return( UIEventKeyKeypadDivide);
   case SDLK_KP_MULTIPLY  : return( UIEventKeyKeypadMultiply);
   case SDLK_KP_MINUS     : return( UIEventKeyKeypadSubtract);
   case SDLK_KP_PLUS      : return( UIEventKeyKeypadAdd);
   case SDLK_KP_ENTER     : return( UIEventKeyKeypadEnter);
   case SDLK_KP_1         : return( UIEventKeyKeypad1);
   case SDLK_KP_2         : return( UIEventKeyKeypad2);
   case SDLK_KP_3         : return( UIEventKeyKeypad3);
   case SDLK_KP_4         : return( UIEventKeyKeypad4);
   case SDLK_KP_5         : return( UIEventKeyKeypad5);
   case SDLK_KP_6         : return( UIEventKeyKeypad6);
   case SDLK_KP_7         : return( UIEventKeyKeypad7);
   case SDLK_KP_8         : return( UIEventKeyKeypad8);
   case SDLK_KP_9         : return( UIEventKeyKeypad9);
   case SDLK_KP_0         : return( UIEventKeyKeypad0);
   case SDLK_KP_PERIOD    : return( UIEventKeyKeypadDecimal);  // guess
   case SDLK_KP_EQUALS    : return( UIEventKeyKeypadEqual);
   case SDLK_KP_COMMA     : return( UIEventKeyKeypadDecimal);  // guess

   case SDLK_MENU         : return( UIEventKeyMenu);
   case SDLK_LCTRL        : return( UIEventKeyLeftControl);
   case SDLK_LSHIFT       : return( UIEventKeyLeftShift);
   case SDLK_LALT         : return( UIEventKeyLeftAlt);
   case SDLK_LGUI         : return( UIEventKeyLeftSuper);
   case SDLK_RCTRL        : return( UIEventKeyRightControl);
   case SDLK_RSHIFT       : return( UIEventKeyRightShift);
   case SDLK_RALT         : return( UIEventKeyRightAlt);
   case SDLK_RGUI         : return( UIEventKeyRightSuper);
   }

   return( UIEventKeyUnknown);
}


static NSUInteger   mapModifierState( NSUInteger sdlModifiers)
{
   NSUInteger   modifiers;

   modifiers = 0;
   if( sdlModifiers & KMOD_SHIFT)
      modifiers |= UIEventKeyModifierShift;
   if( sdlModifiers & KMOD_CTRL)
      modifiers |= UIEventKeyModifierControl;
   if( sdlModifiers & KMOD_ALT)
      modifiers |= UIEventKeyModifierAlt;
   if( sdlModifiers & KMOD_GUI)
      modifiers |= UIEventKeyModifierSuper;
   return( modifiers);
}

static NSUInteger   os_modifierState()
{
   SDL_Keymod   sdlModifiers;

   sdlModifiers = SDL_GetModState();
   return( mapModifierState( sdlModifiers));
}


static void  UIEventDispatchSDLWindowEvent( SDL_WindowEvent *sdlEvent, SDLOSWindow *sdlOSWindow)
{
   switch( sdlEvent->event)
   {
   case SDL_WINDOWEVENT_MOVED   : [sdlOSWindow _windowMoveCallback:sdlEvent]; break;
   case SDL_WINDOWEVENT_RESIZED : [sdlOSWindow _windowResizeCallback:sdlEvent]; break;
   case SDL_WINDOWEVENT_EXPOSED : [sdlOSWindow _windowRefreshCallback]; break;
   case SDL_WINDOWEVENT_CLOSE   : [sdlOSWindow _windowCloseCallback]; break;
   }
}


static SDLOSWindow   *getWindowFromID( NSUInteger windowID)
{
   SDLOSWindow    *sdlOSWindow;
   SDL_Window     *sdlWindow;

   // the windowID we are getting has to be mapped to the SDL window
   sdlWindow   = SDL_GetWindowFromID( windowID);
   // NULL window will return NULL
   sdlOSWindow = SDL_GetWindowData( sdlWindow, "UIOSWindow");

   if( ! sdlOSWindow)
   {
      fprintf( stderr, "discarding event without known window %td\n", windowID);
   }
   return( sdlOSWindow);
}


void  UIEventDispatchSDLEvent( SDL_Event *sdlEvent)
{
   SDLOSWindow    *sdlOSWindow;

   assert( [NSThread mulleIsMainThread]);

   // MEMO: unfortunately not ever event has a windowID and sometimes
   //       the windowID is at a different offset (though not in the events
   //       we do for now)
   switch( sdlEvent->type)
   {
   case SDL_MOUSEBUTTONUP   :
   case SDL_MOUSEBUTTONDOWN :
      sdlOSWindow = getWindowFromID( sdlEvent->button.windowID);
      [sdlOSWindow _mouseButtonCallback:&sdlEvent->button];
      return;

   case SDL_MOUSEMOTION     :
      sdlOSWindow = getWindowFromID( sdlEvent->motion.windowID);
      [sdlOSWindow _mouseMotionCallback:&sdlEvent->motion];
      return;

   case SDL_MOUSEWHEEL      :
      sdlOSWindow = getWindowFromID( sdlEvent->wheel.windowID);
      [sdlOSWindow _mouseScrollCallback:&sdlEvent->wheel];
      return;

   case SDL_KEYDOWN         :
   case SDL_KEYUP           :
      sdlOSWindow = getWindowFromID( sdlEvent->key.windowID);
      [sdlOSWindow _keyCallback:&sdlEvent->key];
      return;

   case SDL_WINDOWEVENT     :
      sdlOSWindow = getWindowFromID( sdlEvent->window.windowID);
      UIEventDispatchSDLWindowEvent( &sdlEvent->window, sdlOSWindow);
      return;
   }

   // other events pass us by
}


- (void) os_initInputEvents
{
   assert( _window);

   assert( [NSThread mulleIsMainThread]);

   // input device events
}


- (void) os_finalizeInputEvents
{
   assert( _window);

   assert( [NSThread mulleIsMainThread]);

   // input device events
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



//// dunno
//- (void) _charCallback:(unsigned int) codepoint
//{
//   UIEvent    *event;
//
//#ifdef CALLBACK_DEBUG
//   MulleUILog("");
//#endif
//
//   if( self->_discardEventsMask & UIEventTypeUnicode)
//      return;
//
//   event = [[UIUnicodeEvent alloc] initWithLocationInWindow:self->_mouseLocation
//                                                  modifiers:self->_modifiers
//                                                  character:codepoint];
//  _otherRetainedEventsCallback( self, event);
//}

static inline void  _UIInputStateInitWithSDLMouseButtonEvent( struct UIInputState *state, 
                                                              SDL_MouseButtonEvent * sdlEvent,
                                                              CGPoint locationInWindow)
{
   state->locationInWindow  = locationInWindow;
   state->buttonStates      = 0;
   if( sdlEvent->state & SDL_BUTTON_LMASK)
      state->buttonStates  |= UIEventMouseButtonLeft;
   if( sdlEvent->state & SDL_BUTTON_RMASK)
      state->buttonStates  |= UIEventMouseButtonRight;
   if( sdlEvent->state & SDL_BUTTON_MMASK)
      state->buttonStates  |= UIEventMouseButtonMiddle;

   if( sdlEvent->state & SDL_BUTTON_X1MASK)
      state->buttonStates  |= 1L << SDL_BUTTON_X1;
   if( sdlEvent->state & SDL_BUTTON_X2MASK)
      state->buttonStates  |= 1L << SDL_BUTTON_X2;
   state->keyModifiers      = os_modifierState(); 
}


- (void) _mouseButtonCallback:(SDL_MouseButtonEvent *) sdlEvent
{
   UIEvent               *event;
   NSUInteger            button;
   struct UIInputState   inputState;


   button = sdlEvent->button;

   switch( sdlEvent->button)
   {
   case SDL_BUTTON_LEFT   : button = UIEventMouseButtonLeft; break;
   case SDL_BUTTON_MIDDLE : button = UIEventMouseButtonMiddle; break;
   case SDL_BUTTON_RIGHT  : button = UIEventMouseButtonRight; break;
   }

   UIOSWindowEventLog( "%td", button);

   // hmm ...
   // i think we are not doing "chorded" mouse clicks correctly here
   _UIInputStateInitWithSDLMouseButtonEvent( &inputState, sdlEvent, CGPointMake( sdlEvent->x, sdlEvent->y));

   if( shouldDiscardEvent( self, UIEventTypeTouches))
   {
      UIOSWindowEventLogVerbose("discarded event");
      return;
   }

   event = [[UIMouseButtonEvent alloc] initWithInputState:&inputState
                                                   button:button
                                                   action:sdlEvent->type == SDL_MOUSEBUTTONDOWN
                                                                  ? UIEventButtonActionDown
                                                                  : UIEventButtonActionUp];
  _otherRetainedEventsCallback( self, event);

   // [self dump];
}


static NSUInteger   mapMouseButtons( int sdlState)
{
   NSUInteger  buttonStates;

   buttonStates = 0;

   if( sdlState & SDL_BUTTON_LMASK)
      buttonStates |= UIEventMouseButtonLeft;
   if( sdlState & SDL_BUTTON_RMASK)
      buttonStates |= UIEventMouseButtonRight;
   if( sdlState & SDL_BUTTON_MMASK)
      buttonStates |= UIEventMouseButtonMiddle;

   if( sdlState & SDL_BUTTON_X1MASK)
      buttonStates |= 0x8;
   if( sdlState & SDL_BUTTON_X2MASK)
      buttonStates |= 0x10;

   return( state);
}


static inline void  _UIInputStateInitWithSDLMouseMotionEvent( struct UIInputState *state, 
                                                              SDL_MouseMotionEvent * sdlEvent,
                                                              CGPoint locationInWindow)
{
   state->locationInWindow  = locationInWindow;
   state->buttonStates      = mapMouseButtons( sdlEvent->buttonStates);
   state->keyModifiers      = os_modifierState(); 
}


- (void) _mouseMotionCallback:(SDL_MouseMotionEvent *) sdlEvent
{
   UIEvent               *event;
   struct UIInputState   inputState;

   UIOSWindowMouseMotionEventLog( "%d, %d", sdlEvent->x, sdlEvent->y);
   _UIInputStateInitWithSDLMouseMotionEvent( &inputState, sdlEvent, CGPointMake( sdlEvent->x, sdlEvent->y));

   //
   // Observed behaviour on linux: Depending on mouse sensitivity, it may
   // become obvious that there is a rounding bug in the Linux mouse handling
   // where certain integer values are never returned. In my case this
   // turned out to be 200,200. So don't expect the mouse to provide all
   // possible integer coordinates for every pixel on the screen.
   //
   if( shouldDiscardEvent( self, UIEventTypeMotion))
   {
      UIOSWindowMouseMotionEventLog( "discarded event");
      return;
   }

   // TODO: wrap in autorelease pool ?
   //       + event don't leak if someone throws
   //       - latency
   event = [[UIMouseMotionEvent alloc] initWithInputState:&inputState];
  _otherRetainedEventsCallback( self, event);
}


static inline void  _UIInputStateInitWithSDLMouseWheelEvent( struct UIInputState *state, 
                                                             SDL_MouseWheelEvent * sdlEvent,
                                                             CGPoint locationInWindow,
                                                             int sdlButtonStates)
{
   state->locationInWindow  = locationInWindow;
   state->buttonStates      = mapMouseButtons( sdlButtonStates);
   state->keyModifiers      = os_modifierState(); 
}


- (void) _mouseScrollCallback:(SDL_MouseWheelEvent *) sdlEvent
{
   UIEvent               *event;
   CGPoint               offset;
   CGPoint               scrollOffset;
   CGFloat               sensitivity;
   int                   x, y;
   struct UIInputState   inputState;
   int                   sdlButtonStates;

   UIOSWindowEventLog("");

   offset = CGPointMake(sdlEvent->preciseX, sdlEvent->preciseY);

   sensitivity = [self scrollWheelSensitivity];
   if( sensitivity != 0.0)
   {
      offset.x *= sensitivity;
      offset.y *= sensitivity;
   }

   // Use isScrollWheelNatural if available, otherwise fall back to SDL direction
   if([self respondsToSelector:@selector(isScrollWheelNatural)] && [self isScrollWheelNatural])
      scrollOffset = CGPointMake(offset.x, offset.y);
   else if(sdlEvent->direction == SDL_MOUSEWHEEL_NORMAL)
      scrollOffset = CGPointMake(offset.x, offset.y);
   else
      scrollOffset = CGPointMake(-offset.x, -offset.y);

   sdlButtonStates = SDL_GetMouseState( &x, &y);

   _UIInputStateInitWithSDLMouseWheelEvent( &inputState, sdlEvent, CGPointMake(x, y), sdlButtonStates);

   if( shouldDiscardEvent(self, UIEventTypeScroll))
   {
      UIOSWindowEventLogVerbose("discarded event");
      return;
   }

   event = [[UIMouseScrollEvent alloc] initWithInputState:&inputState
                                             scrollOffset:scrollOffset];
   _otherRetainedEventsCallback(self, event);
}


static inline void  _UIInputStateInitWithSDLKeyboardEvent( struct UIInputState *state, 
                                                           SDL_KeyboardEvent *sdlEvent,
                                                           CGPoint locationInWindow)
{
   state->locationInWindow  = locationInWindow;
   state->buttonStates      = 0;
   state->keyModifiers      = mapModifierState( sdlEvent->keysym.mod); 
}


- (void) _keyCallback:(SDL_KeyboardEvent *) sdlEvent
{
   UIEvent               *event;
   int                   x, y;
   NSUInteger            key;
   NSUInteger            scanCode;
   NSUInteger            action;
   struct UIInputState   inputState;

#ifdef CALLBACK_DEBUG
   MulleUILog("");
#endif

   key       = mapKeyCode( sdlEvent->keysym.sym);
   scanCode  = mapScanCode( sdlEvent->keysym.scancode);
   action    = sdlEvent->state == SDL_RELEASED
                  ? UIEventButtonActionUp
                  : (sdlEvent->repeat ? UIEventButtonActionRepeat
                                      : UIEventButtonActionDown);

   SDL_GetMouseState( &x, &y);
   _UIInputStateInitWithSDLKeyboardEvent( &inputState, sdlEvent, CGPointMake( x, y));

   if( shouldDiscardEvent( self, UIEventTypePresses))
      return;

   event = [[UIKeyboardEvent alloc] initWithInputState:&inputState
                                                   key:key
                                              scanCode:scanCode
                                                action:action
                                             isARepeat:NO];
  _otherRetainedEventsCallback( self, event);
}


- (void) os_pollInputState:(struct UIInputState *) state
{
    int          x, y;
    Uint32       sdlMouseButtons;
    SDL_Keymod   sdlModifierState;

    // Get mouse position
    sdlMouseButtons           = SDL_GetMouseState(&x, &y);

    state->locationInWindow.x = x;
    state->locationInWindow.y = y;
    state->buttonStates       = mapMouseButtons( sdlMouseButtons);

    sdlModifierState          = SDL_GetModState();
    state->keyModifiers       = mapModifierState( sdlModifierState);
}

@end

