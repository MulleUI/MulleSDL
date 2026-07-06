#import <MulleSDL/MulleSDL.h>


int   main( void)
{
   UIApplication   *app;
   SDLOSWindow     *window;

   app    = [UIApplication sharedInstance];

   window = [[[SDLOSWindow alloc] initWithFrame:CGRectMake( 0, 0, 128, 128)
                               titleUTF8String:"Foo"
                                     styleMask:UIWindowStyleBare|UIWindowStyleHidden
                                 graphicsHints:SDLGraphicsHintsDefault
                                 sharingWindow:nil] autorelease];
   if( ! window)
   {
      fprintf( stderr, "initWithFrame: failed\n");
      exit( 1);
   }
   [window mullePerformFinalize];

   [app terminate];
   return( 0);
}
