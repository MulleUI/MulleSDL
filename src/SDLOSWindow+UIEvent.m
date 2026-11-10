//
//  SDLOSWindow+UIEvent.m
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
#import "SDLOSWindow+UIEvent.h"
#import "import-private.h"
#import <MulleUIApplication/UIOSWindow+DebugPrivate.h>


@interface SDLOSWindow( UIEventFuture) < MulleObjCFuture>

- (void) _windowMoveCallback:(SDL_WindowEvent *) position;
- (void) _windowResizeCallback:(SDL_WindowEvent *) size;
- (void) _windowCloseCallback;
- (void) _windowRefreshCallback;
- (void) _windowFocusCallback:(BOOL) focused;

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

   if( ! UIApp)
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
   UIWindowMoveEvent      *event;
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

   event = [UIWindowMoveEvent alloc];
   event = [event initWithOrigin:position];
   event = [event autorelease];
   _windowEventsCallback( self, event);
}

- (void) _windowResizeCallback:(SDL_WindowEvent *) sdlEvent
{
     UIWindowResizeEvent   *event;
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

     event = [UIWindowResizeEvent alloc];
   event = [event initWithSize:size];
   event = [event autorelease];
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
//   event = [UIWindowFramebufferResizeEvent alloc];
//   event = [event initWithSize:size];
//   event = [event autorelease];
//
//   // TODO: we should do this atomically
//   //
//   _windowEventsCallback( self, event);
//}


- (void) _windowRefreshCallback
{
   UIWindowEvent   *event;

   UIOSWindowEventLog("");

   event = [UIWindowRefreshEvent alloc];
   event = [event init];
   event = [event autorelease];
//   [self receiveRetainedEvent:event];
   _uninitializedFramebuffer = YES;
   _windowEventsCallback( self, event);
}


- (void) _windowCloseCallback
{
   UIWindowEvent   *event;

   UIOSWindowEventLog("");

   _windowShouldClose = YES;

   event = [UIWindowCloseEvent alloc];
   event = [event init];
   event = [event autorelease];
  _windowEventsCallback( self, event);
}


- (void) _windowFocusCallback:(BOOL) focused
{
   UIWindowEvent   *event;

   UIOSWindowEventLog( "focused=%d", (int) focused);

   if( focused)
   {
      NSLockingDo( _inputStateLock)
      {
         UIKeyStatesResync( UIInputStateGetKeyStates( &_inputState), self);
      }
      UIOSWindowEventLogVerbose( "resync: %ld keys pressed", (long) _inputState.keyStates._count);
      event = [UIWindowFocusGainedEvent alloc];
      event = [event init];
      event = [event autorelease];
   }
   else
   {
      NSLockingDo( _inputStateLock)
      {
         UIKeyStatesReset( UIInputStateGetKeyStates( &_inputState));
      }
      UIOSWindowEventLogVerbose( "reset keyboard state");
      event = [UIWindowFocusLostEvent alloc];
      event = [event init];
      event = [event autorelease];
   }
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


static NSUInteger   os_modifierState()
{
   SDL_Keymod   sdlModifiers;

   sdlModifiers = SDL_GetModState();
   return( mapModifierState( sdlModifiers));
}


static SDLOSWindow   *getWindowFromID( NSUInteger windowID)
{
   SDLOSWindow    *sdlOSWindow;
   SDL_Window     *sdlWindow;

   // the windowID we are getting has to be mapped to the SDL window
   sdlWindow   = SDL_GetWindowFromID( windowID);
   // NULL window will return NULL
   sdlOSWindow = SDL_GetPointerProperty(SDL_GetWindowProperties(sdlWindow), "UIOSWindow", NULL);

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

   // SDL3 has moved window events to top level
   switch( sdlEvent->type)
   {
   case SDL_EVENT_MOUSE_BUTTON_UP   :
   case SDL_EVENT_MOUSE_BUTTON_DOWN :
      sdlOSWindow = getWindowFromID( sdlEvent->button.windowID);
      [sdlOSWindow _mouseButtonCallback:&sdlEvent->button];
      return;

   case SDL_EVENT_MOUSE_MOTION     :
      sdlOSWindow = getWindowFromID( sdlEvent->motion.windowID);
      [sdlOSWindow _mouseMotionCallback:&sdlEvent->motion];
      return;

   case SDL_EVENT_MOUSE_WHEEL      :
      sdlOSWindow = getWindowFromID( sdlEvent->wheel.windowID);
      [sdlOSWindow _mouseScrollCallback:&sdlEvent->wheel];
      return;

   case SDL_EVENT_KEY_DOWN         :
   case SDL_EVENT_KEY_UP           :
      sdlOSWindow = getWindowFromID( sdlEvent->key.windowID);
      [sdlOSWindow _keyCallback:&sdlEvent->key];
      return;

   case SDL_EVENT_WINDOW_MOVED   :
      sdlOSWindow = getWindowFromID( sdlEvent->window.windowID);
      [sdlOSWindow _windowMoveCallback:&sdlEvent->window];
      return;

   case SDL_EVENT_WINDOW_RESIZED :
      sdlOSWindow = getWindowFromID( sdlEvent->window.windowID);
      [sdlOSWindow _windowResizeCallback:&sdlEvent->window];
      return;

   case SDL_EVENT_WINDOW_EXPOSED :
      sdlOSWindow = getWindowFromID( sdlEvent->window.windowID);
      [sdlOSWindow _windowRefreshCallback];
      return;

   case SDL_EVENT_WINDOW_CLOSE_REQUESTED   :
      sdlOSWindow = getWindowFromID( sdlEvent->window.windowID);
      [sdlOSWindow _windowCloseCallback];
      return;

   case SDL_EVENT_WINDOW_FOCUS_GAINED :
      sdlOSWindow = getWindowFromID( sdlEvent->window.windowID);
      [sdlOSWindow _windowFocusCallback:YES];
      return;

   case SDL_EVENT_WINDOW_FOCUS_LOST :
      sdlOSWindow = getWindowFromID( sdlEvent->window.windowID);
      [sdlOSWindow _windowFocusCallback:NO];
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

- (void) _mouseButtonCallback:(SDL_MouseButtonEvent *) sdlEvent
{
   UIEvent               *event;
   NSUInteger            button;
   struct UIInputState   inputState;
   Uint32                mouseState;

   button = sdlEvent->button;
   switch( sdlEvent->button)
   {
   case SDL_BUTTON_LEFT   : button = UIEventMouseButtonLeft; break;
   case SDL_BUTTON_MIDDLE : button = UIEventMouseButtonMiddle; break;
   case SDL_BUTTON_RIGHT  : button = UIEventMouseButtonRight; break;
   }

   UIOSWindowEventLog( "%td", button);

   mouseState = SDL_GetMouseState( NULL, NULL);

   NSLockingDo( _inputStateLock)
   {
      _inputState.timestamp        = mulle_absolutetime_now();
      _inputState.locationInWindow = CGPointMake( sdlEvent->x, sdlEvent->y);
      _inputState.buttonStates     = mapMouseButtons( mouseState);
      _inputState.keyModifiers     = os_modifierState();

      // ctrl+left click -> right click (macOS convention, on by default)
      button = UIEventMouseButtonWithModifiers( button, &_inputState.keyModifiers);
      _inputState.buttonStates = UIEventButtonStatesWithModifiers( _inputState.buttonStates,
                                                                   &_inputState.keyModifiers);
      inputState = _inputState;
   }

   if( shouldDiscardEvent( self, UIEventTypeTouches))
   {
      UIOSWindowEventLogVerbose("discarded event");
      return;
   }

   if( sdlEvent->type == SDL_EVENT_MOUSE_BUTTON_DOWN)
   {
      CGFloat  dx  = inputState.locationInWindow.x - _lastMouseButtonPressLocation.x;
      CGFloat  dy  = inputState.locationInWindow.y - _lastMouseButtonPressLocation.y;
      BOOL     isMultiClick;

      isMultiClick = dx * dx + dy * dy < 5.0 * 5.0
                     && inputState.timestamp - _lastMouseButtonPressTime < [UIMouseButtonEvent doubleClickInterval];
      if( ! isMultiClick)
         _mouseButtonClickCount = 0;
      ++_mouseButtonClickCount;

      _lastMouseButtonPressTime     = inputState.timestamp;
      _lastMouseButtonPressLocation = inputState.locationInWindow;
   }

   event = [[UIMouseButtonEvent alloc] initWithInputState:&inputState
                                                   button:button
                                                   action:sdlEvent->type == SDL_EVENT_MOUSE_BUTTON_DOWN
                                                                  ? UIEventButtonActionDown
                                                                  : UIEventButtonActionUp
                                               clickCount:_mouseButtonClickCount];
  _otherRetainedEventsCallback( self, event);
}


- (void) _mouseMotionCallback:(SDL_MouseMotionEvent *) sdlEvent
{
   UIEvent               *event;
   struct UIInputState   inputState;

   UIOSWindowMouseMotionEventLog( "%d, %d", sdlEvent->x, sdlEvent->y);

   NSLockingDo( _inputStateLock)
   {
      _inputState.timestamp        = mulle_absolutetime_now();
      _inputState.locationInWindow = CGPointMake( sdlEvent->x, sdlEvent->y);
      _inputState.buttonStates     = mapMouseButtons( sdlEvent->state);
      _inputState.keyModifiers     = os_modifierState();

      // ctrl+left drag -> right drag (consistent with ctrl+click emulation)
      _inputState.buttonStates = UIEventButtonStatesWithModifiers( _inputState.buttonStates,
                                                                   &_inputState.keyModifiers);
      inputState = _inputState;
   }

   if( shouldDiscardEvent( self, UIEventTypeMotion))
   {
      UIOSWindowMouseMotionEventLog( "discarded event");
      return;
   }

   event = [[UIMouseMotionEvent alloc] initWithInputState:&inputState];
  _otherRetainedEventsCallback( self, event);
}


- (void) _mouseScrollCallback:(SDL_MouseWheelEvent *) sdlEvent
{
   UIEvent               *event;
   CGPoint               offset;
   CGPoint               scrollOffset;
   CGFloat               sensitivity;
   float                 x, y;
   struct UIInputState   inputState;
   Uint32                sdlButtonStates;

   UIOSWindowEventLog("");

   offset = CGPointMake(sdlEvent->x, sdlEvent->y);

   sensitivity = [self scrollWheelSensitivity];
   if( sensitivity != 0.0)
   {
      offset.x *= sensitivity;
      offset.y *= sensitivity;
   }

   //
   // SDL reports y positive away from the user. Our scroll offset is the
   // other way around (see UIMouseScrollEvent and UIScrollView, which adds the
   // offset to the content offset): negative means the wheel turned away from
   // the user. So unless the user asked for natural scrolling, the value has
   // to be negated - SDL_MOUSEWHEEL_FLIPPED already is the opposite of that.
   // The GLFW backend does the same.
   //
   if([self respondsToSelector:@selector(isScrollWheelNatural)] && [self isScrollWheelNatural])
      scrollOffset = CGPointMake(offset.x, offset.y);
   else if(sdlEvent->direction == SDL_MOUSEWHEEL_NORMAL)
      scrollOffset = CGPointMake(-offset.x, -offset.y);
   else
      scrollOffset = CGPointMake(offset.x, offset.y);

   sdlButtonStates = SDL_GetMouseState( &x, &y);

   NSLockingDo( _inputStateLock)
   {
      _inputState.timestamp        = mulle_absolutetime_now();
      _inputState.locationInWindow = CGPointMake( x, y);
      _inputState.buttonStates     = mapMouseButtons( sdlButtonStates);
      _inputState.keyModifiers     = os_modifierState();

      inputState = _inputState;
   }

   if( shouldDiscardEvent(self, UIEventTypeScroll))
   {
      UIOSWindowEventLogVerbose("discarded event");
      return;
   }

   event = [[UIMouseScrollEvent alloc] initWithInputState:&inputState
                                             scrollOffset:scrollOffset];
   _otherRetainedEventsCallback(self, event);
}


- (void) _keyCallback:(SDL_KeyboardEvent *) sdlEvent
{
   UIEvent               *event;
   float                 x, y;
   NSUInteger            key;
   NSUInteger            scanCode;
   NSUInteger            action;
   struct UIInputState   inputState;

#ifdef CALLBACK_DEBUG
   MulleUILog("");
#endif

   key       = mapKeyCode( sdlEvent->key);
   scanCode  = mapScanCode( sdlEvent->scancode);
   action    = ! sdlEvent->down
                  ? UIEventButtonActionUp
                  : (sdlEvent->repeat ? UIEventButtonActionRepeat
                                      : UIEventButtonActionDown);

   SDL_GetMouseState( &x, &y);

   NSLockingDo( _inputStateLock)
   {
      _inputState.timestamp        = mulle_absolutetime_now();
      _inputState.locationInWindow = CGPointMake( x, y);
      _inputState.buttonStates     = 0;
      _inputState.keyModifiers     = mapModifierState( sdlEvent->mod);

      if( action == UIEventButtonActionDown)
         UIKeyStatesHandleKeyDown( UIInputStateGetKeyStates( &_inputState), key);
      else if( action == UIEventButtonActionUp)
         UIKeyStatesHandleKeyUp( UIInputStateGetKeyStates( &_inputState), key);

      inputState = _inputState;
   }

   if( shouldDiscardEvent( self, UIEventTypePresses))
      return;

   event = [[UIKeyboardEvent alloc] initWithInputState:&inputState
                                                   key:key
                                              scanCode:scanCode
                                                action:action
                                             isARepeat:NO];
  _otherRetainedEventsCallback( self, event);
}


#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wobjc-protocol-method-implementation"
- (NSUInteger) os_pressedKeys:(NSUInteger *) keys
                        count:(NSUInteger) count
{
   const bool     *state;
   int            numkeys;
   int            i;
   NSUInteger     n;
   SDL_Keycode    keycode;
   NSUInteger     mapped;

   state = SDL_GetKeyboardState( &numkeys);
   n     = 0;
   for( i = 0; i < numkeys; i++)
   {
      if( n >= count)
         break;
      if( ! state[ i])
         continue;

      keycode = SDL_GetKeyFromScancode( (SDL_Scancode) i, 0, false);
      mapped  = mapKeyCode( (NSUInteger) keycode);
      if( mapped != UIEventKeyUnknown)
         keys[ n++] = mapped;
   }
   return( n);
}
#pragma clang diagnostic pop

@end

