//
//  XYZBaseViewController.h
//  iat
//
//  The screens were laid out in 2013 with fixed frames for a 20pt status bar
//  (plus a 44pt navigation bar and 30pt prompt when the bar is visible) and no
//  home indicator. This base class moves the storyboard content into a container
//  that is inset by however much larger the real safe area is, so the original
//  layouts keep clear of the notch / Dynamic Island, taller modern bars and the
//  home indicator without redesigning every scene.
//

#import <UIKit/UIKit.h>

@interface XYZBaseViewController : UIViewController
@end
