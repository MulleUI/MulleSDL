
//
//  SDLOSGamepad.m
//  MulleSDL
//
//  Copyright (c) 2024 Nat! - Mulle kybernetiK.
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
#import "SDLOSGamepad.h"

#import "import-private.h"

#import <MulleObjC/NSDebug.h>


// AI sez: This implementation:
//
// Provides both GameController and Joystick support (SDL has two APIs)
// Properly maps buttons, axes, and hat directions
// Handles device filtering similar to GLFW
// Implements all required methods from the UIGamepad protocol
// Provides thread-safe access to gamepad state
// Follows the same style and patterns as the GLFW implementation
// The main differences from GLFW are:
//
// SDL has separate GameController and Joystick APIs, so we handle both
// SDL uses different constants and scaling for axes and buttons
// SDL has a different method for getting GUIDs
// But functionally, it should provide the same capabilities as the GLFW implementation.


@implementation SDLOSGamepad

// SDL also finds too much junk, similar to GLFW
// Filter out non-gamepad devices
+ (BOOL)isValidJoystickInfo:(struct UIGamepadInfo *)info
                     osName:(char *)name
                     osGuid:(char *)guid {
   if (!name || !guid)
      return (NO);

   if (!info->isJoystick)  // gamepad is not suspicious
      return (YES);

   if (info->numberOfButtons == 0)
      return (NO);
   if (info->numberOfSticks == 0 && info->numberOfAxes == 0)
      return (NO);

   // Filter out common non-gamepad devices
   if (strstr(name, "LED") ||
       strstr(name, "Mouse") ||
       strstr(name, "Touchpad") ||
       strstr(name, "Keyboard"))
      return (NO);

   return (YES); // MAYBE
}


- (instancetype)initWithOSGamepad:(void *)handle {
   char *osName;
   char *osGuid;
   char *name;
   int  deviceIndex;

   deviceIndex  = (int) (intptr_t) handle;
   _deviceIndex = deviceIndex;

   // Check if this is a game controller
   if (SDL_IsGameController(deviceIndex))
   {
      _controller = SDL_GameControllerOpen(deviceIndex);
      if (!_controller)
      {
         fprintf(stderr, "Failed to open game controller: %s\n", SDL_GetError());
         [self release];
         return (nil);
      }
      _joystick = SDL_GameControllerGetJoystick(_controller);
   } else
   {
      _joystick = SDL_JoystickOpen(deviceIndex);
      if (!_joystick)
      {
         fprintf(stderr, "Failed to open joystick: %s\n", SDL_GetError());
         [self release];
         return (nil);
      }
   }

   // Get device info
   osName = [self os_nameUTF8String];
   osGuid = [self os_guidUTF8String];
   [self os_pollGamepadInfo];

   if( ! [[self class] isValidJoystickInfo:&_info
                                    osName:osName
                                    osGuid:osGuid])
   {
      if (NSDebugEnabled)
      {
         MulleUILog("\"%s\" does not look like a valid joystick", osName ? osName : (osGuid ? osGuid : "???"));
      }

      if (_controller)
         SDL_GameControllerClose(_controller);
      else if (_joystick)
         SDL_JoystickClose(_joystick);

      [self release];
      return (nil);
   }

   name = osName ? osName : MulleObjC_asprintf("Gamepad #%d", deviceIndex);
   MulleObjCObjectSetDuplicatedUTF8String(self, &_nameUTF8String, name);
   if (osGuid)
      MulleObjCObjectSetDuplicatedUTF8String(self, &_guidUTF8String, osGuid);

   _infoLock = [NSLock new];

   return (self);
}


- (void)finalize {
   [super finalize];
}


- (void)dealloc {
   MulleObjCObjectSetDuplicatedUTF8String(self, &_guidUTF8String, NULL);
   MulleObjCObjectSetDuplicatedUTF8String(self, &_nameUTF8String, NULL);

   if (_controller)
      SDL_GameControllerClose(_controller);
   else if (_joystick)
      SDL_JoystickClose(_joystick);

   [_infoLock release];
   [super dealloc];  // call at end
}


static inline CADirection
CADirectionMakeWithSDLHatDirection(Uint8
sdlHat)
{
   CADirection direction = 0;

   if (sdlHat & SDL_HAT_UP)
      direction |= CADirectionUp;
   if (sdlHat & SDL_HAT_RIGHT)
      direction |= CADirectionRight;
   if (sdlHat & SDL_HAT_DOWN)
      direction |= CADirectionDown;
   if (sdlHat & SDL_HAT_LEFT)
      direction |= CADirectionLeft;

   return direction;
}


- (void)os_pollGamepadInfo {
   assert([NSThread mulleIsMainThread]);

   NSLockingDo(_infoLock)
   {
      _previousInfo = _info;
      memset(&_info, 0, sizeof(_info));

      _info.isJoystick = (_controller == NULL);

      // Handle as game controller (modern API)
      if (_controller)
      {
         // Update controller state
         SDL_GameControllerUpdate();

         // Map buttons from SDL to our format
         _info.buttons[UIGamepadButtonA]           = SDL_GameControllerGetButton(_controller, SDL_CONTROLLER_BUTTON_A);
         _info.buttons[UIGamepadButtonB]           = SDL_GameControllerGetButton(_controller, SDL_CONTROLLER_BUTTON_B);
         _info.buttons[UIGamepadButtonX]           = SDL_GameControllerGetButton(_controller, SDL_CONTROLLER_BUTTON_X);
         _info.buttons[UIGamepadButtonY]           = SDL_GameControllerGetButton(_controller, SDL_CONTROLLER_BUTTON_Y);
         _info.buttons[UIGamepadButtonLeftBumper]  = SDL_GameControllerGetButton(_controller,
                                                                                 SDL_CONTROLLER_BUTTON_LEFTSHOULDER);
         _info.buttons[UIGamepadButtonRightBumper] = SDL_GameControllerGetButton(_controller,
                                                                                 SDL_CONTROLLER_BUTTON_RIGHTSHOULDER);
         _info.buttons[UIGamepadButtonBack]        = SDL_GameControllerGetButton(_controller,
                                                                                 SDL_CONTROLLER_BUTTON_BACK);
         _info.buttons[UIGamepadButtonStart]       = SDL_GameControllerGetButton(_controller,
                                                                                 SDL_CONTROLLER_BUTTON_START);
         _info.buttons[UIGamepadButtonGuide]       = SDL_GameControllerGetButton(_controller,
                                                                                 SDL_CONTROLLER_BUTTON_GUIDE);
         _info.buttons[UIGamepadButtonLeftThumb]   = SDL_GameControllerGetButton(_controller,
                                                                                 SDL_CONTROLLER_BUTTON_LEFTSTICK);
         _info.buttons[UIGamepadButtonRightThumb]  = SDL_GameControllerGetButton(_controller,
                                                                                 SDL_CONTROLLER_BUTTON_RIGHTSTICK);

         // Map axes
         _info.axes[0] = SDL_GameControllerGetAxis(_controller, SDL_CONTROLLER_AXIS_LEFTX) / 32767.0f;
         _info.axes[1] = SDL_GameControllerGetAxis(_controller, SDL_CONTROLLER_AXIS_LEFTY) / 32767.0f;
         _info.axes[2] = SDL_GameControllerGetAxis(_controller, SDL_CONTROLLER_AXIS_RIGHTX) / 32767.0f;
         _info.axes[3] = SDL_GameControllerGetAxis(_controller, SDL_CONTROLLER_AXIS_RIGHTY) / 32767.0f;
         _info.axes[4] = SDL_GameControllerGetAxis(_controller, SDL_CONTROLLER_AXIS_TRIGGERLEFT) / 32767.0f;
         _info.axes[5] = SDL_GameControllerGetAxis(_controller, SDL_CONTROLLER_AXIS_TRIGGERRIGHT) / 32767.0f;

         // Create D-pad from buttons
         _info.sticks[0] = (SDL_GameControllerGetButton(_controller, SDL_CONTROLLER_BUTTON_DPAD_UP) ? CADirectionUp : 0)
                           |
                           (SDL_GameControllerGetButton(_controller, SDL_CONTROLLER_BUTTON_DPAD_DOWN) ? CADirectionDown
                                                                                                      : 0)
                           |
                           (SDL_GameControllerGetButton(_controller, SDL_CONTROLLER_BUTTON_DPAD_LEFT) ? CADirectionLeft
                                                                                                      : 0)
                           | (SDL_GameControllerGetButton(_controller, SDL_CONTROLLER_BUTTON_DPAD_RIGHT)
                              ? CADirectionRight : 0);

         _info.numberOfButtons = 14;
         _info.numberOfSticks  = 1;
         _info.numberOfAxes    = 6;
      }
         // Handle as joystick (legacy API)
      else if (_joystick)
      {
         // Update joystick state
         SDL_JoystickUpdate();

         // Get button states
         int numButtons = SDL_JoystickNumButtons(_joystick);
         if (numButtons > UIGamepadInfoMaxButtons)
            numButtons = UIGamepadInfoMaxButtons;

         for (int i = 0; i < numButtons; i++)
            _info.buttons[i] = SDL_JoystickGetButton(_joystick, i);

         // Get hat states (digital sticks)
         int numHats = SDL_JoystickNumHats(_joystick);
         if (numHats > UIGamepadInfoMaxSticks)
            numHats = UIGamepadInfoMaxSticks;

         for (int i = 0; i < numHats; i++)
            _info.sticks[i] = CADirectionMakeWithSDLHatDirection(SDL_JoystickGetHat(_joystick, i));

         // Get axis states
         int numAxes = SDL_JoystickNumAxes(_joystick);
         if (numAxes > UIGamepadInfoMaxAxes)
            numAxes = UIGamepadInfoMaxAxes;
         for (int i = 0; i < numAxes; i++)
            _info.axes[i] = SDL_JoystickGetAxis(_joystick, i) / 32767.0f;

         _info.numberOfButtons = numButtons;
         _info.numberOfSticks  = numHats;
         _info.numberOfAxes    = numAxes;
      }
   }
}


- (void)getGamepadInfo:(struct UIGamepadInfo *)info {
   NSLockingDo(_infoLock)
   {
      *info = _info;
   }
}


+ (NSUInteger)numberOfGamepads {
   int n;

   assert([NSThread mulleIsMainThread]);

   n = SDL_NumJoysticks();
   return (n);
}


+ (id <UIGamepad>)gamepadAtOSIndex:(NSUInteger)i {
   id <UIGamepad> gamepad;
   int            deviceIndex;

   assert([NSThread mulleIsMainThread]);

   deviceIndex = (int) i;
   if (deviceIndex < 0 || deviceIndex >= SDL_NumJoysticks())
      return (nil);

   // Create a new gamepad instance
   gamepad = [[[SDLOSGamepad alloc] initWithOSGamepad:(void *) (intptr_t) deviceIndex] autorelease];

   return (gamepad);
}


+ (NSRange)osIndexRange {
   int count = SDL_NumJoysticks();
   return (NSRangeMake(0, count));
}


- (NSInteger)osIndex {
   return ((NSInteger) _deviceIndex);
}


- (BOOL)isJoystick {
   BOOL flag;

   NSLockingDo(_infoLock)
   {
      flag = _info.isJoystick;
   }
   return (flag);
}


- (BOOL)stateOfGamepadButton:(UIGamepadButton)button {
   BOOL flag;

   NSLockingDo(_infoLock)
   {
      flag = UIGamepadInfoGetButton(&_info, button);
   }
   return (flag);
}


- (CADirection)direction {
   CADirection direction;

   NSLockingDo(_infoLock)
   {
      direction = UIGamepadInfoGetDPad(&_info);
   }
   return (direction);
}


- (BOOL)getDigitalStickWithIndex:(NSUInteger)index
                       direction:(CADirection *)direction {
   BOOL flag;

   NSLockingDo(_infoLock)
   {
      flag = index < _info.numberOfSticks;
      if (flag)
         *direction = UIGamepadInfoGetDigitalStick(&_info, index);
   }
   return (flag);
}


- (BOOL)getAnalogStickWithIndex:(NSUInteger)index
                           axes:(float[3])axes {
   BOOL flag;

   NSLockingDo(_infoLock)
   {
      flag = index < _info.numberOfAxes * 3;
      if (flag)
         UIGamepadInfoGetAnalogStick(&_info, index, axes);
   }
   return (flag);
}


- (char *)os_nameUTF8String {
   assert([NSThread mulleIsMainThread]);

   if (_controller)
      return ((char *) SDL_GameControllerName(_controller));
   else if (_joystick)
      return ((char *) SDL_JoystickName(_joystick));

   return (NULL);
}


- (char *)os_guidUTF8String {
   assert([NSThread mulleIsMainThread]);

   static char guidStr[64];

   if (_joystick)
   {
      SDL_JoystickGUID guid = SDL_JoystickGetGUID(_joystick);
      SDL_JoystickGetGUIDString(guid, guidStr, sizeof(guidStr));
      return (guidStr);
   }

   return (NULL);
}


- (char *)UTF8String {
   char *s;

   s = MulleObjC_asprintf("<%s %p \"%s\">",
                          MulleObjCInstanceGetClassNameUTF8String(self),
                          self,
                          _nameUTF8String);
   return (s);
}

@end
