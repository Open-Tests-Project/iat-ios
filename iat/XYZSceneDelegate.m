//
//  XYZSceneDelegate.m
//  iat
//

#import "XYZSceneDelegate.h"

@implementation XYZSceneDelegate

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions
{
    if (![scene isKindOfClass:[UIWindowScene class]]) {
        return;
    }

    // The app ships one storyboard per device family, as it did with UIMainStoryboardFile(~ipad).
    BOOL isPad = [UIDevice currentDevice].userInterfaceIdiom == UIUserInterfaceIdiomPad;
    UIStoryboard *storyboard = [UIStoryboard storyboardWithName:(isPad ? @"Main_iPad" : @"Main_iPhone") bundle:nil];

    self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    self.window.rootViewController = [storyboard instantiateInitialViewController];
    [self.window makeKeyAndVisible];

#ifdef DEBUG
    // Debug-only: IAT_SCREEN=<storyboard id> opens that screen directly (for layout checks).
    NSString *screen = NSProcessInfo.processInfo.environment[@"IAT_SCREEN"];
    if (screen.length > 0) {
        UINavigationController *nav = (UINavigationController *)self.window.rootViewController;
        dispatch_async(dispatch_get_main_queue(), ^{
            // In the real flow the bar is hidden from iat01Intro onwards.
            nav.navigationBarHidden = !([screen isEqualToString:@"info"] || [screen isEqualToString:@"explanation"]);
            [nav pushViewController:[storyboard instantiateViewControllerWithIdentifier:screen] animated:NO];
        });
    }
#endif
}

@end
