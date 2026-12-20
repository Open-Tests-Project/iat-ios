//
//  XYZBaseViewController.m
//  iat
//

#import "XYZBaseViewController.h"

static const CGFloat kLegacyStatusBarHeight = 20.0;
static const CGFloat kLegacyNavigationBarHeight = 44.0;
static const CGFloat kLegacyPromptHeight = 30.0;

@interface XYZBaseViewController ()
@property (nonatomic, strong) UIView *legacyContentView;
@end

@implementation XYZBaseViewController

- (void)viewDidLoad
{
    [super viewDidLoad];

    UIView *container = [[UIView alloc] initWithFrame:self.view.bounds];
    container.backgroundColor = [UIColor clearColor];
    container.autoresizingMask = UIViewAutoresizingNone;
    for (UIView *subview in [self.view.subviews copy]) {
        [container addSubview:subview];
    }
    [self.view addSubview:container];
    self.legacyContentView = container;
}

- (void)viewDidLayoutSubviews
{
    [super viewDidLayoutSubviews];

    // Top inset the original layout already accounts for.
    CGFloat legacyTop = kLegacyStatusBarHeight;
    UINavigationController *nav = self.navigationController;
    if (nav != nil && !nav.navigationBarHidden && !nav.navigationBar.hidden) {
        legacyTop += kLegacyNavigationBarHeight;
        if (self.navigationItem.prompt.length > 0) {
            legacyTop += kLegacyPromptHeight;
        }
    }

    UIEdgeInsets safe = self.view.safeAreaInsets;
    CGFloat top = MAX(0.0, safe.top - legacyTop);
    CGRect bounds = self.view.bounds;
    self.legacyContentView.frame = CGRectMake(safe.left,
                                              top,
                                              CGRectGetWidth(bounds) - safe.left - safe.right,
                                              CGRectGetHeight(bounds) - top - safe.bottom);
}

@end
