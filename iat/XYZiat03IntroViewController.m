//
//  XYZiat03IntroViewController.m
//  iat
//
//  Created by simo on 24/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZiat03IntroViewController.h"

@interface XYZiat03IntroViewController ()

@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat03IntroLeftLabel_A;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat03IntroLeftLabel_OR;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat03IntroLeftLabel_B;

@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat03IntroRightLabel_A;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat03IntroRightLabel_OR;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat03IntroRightLabel_B;

@property(nonatomic, readwrite, weak)IBOutlet UITextView *intro3;

@property(nonatomic, readwrite, weak)IBOutlet UIButton *leftButtonIAT3;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *rightButtonIAT3;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *continueButtonIAT03;

@end

@implementation XYZiat03IntroViewController

- (id)initWithNibName:(NSString *)nibNameOrNil bundle:(NSBundle *)nibBundleOrNil
{
    self = [super initWithNibName:nibNameOrNil bundle:nibBundleOrNil];
    if (self) {
        // Custom initialization
    }
    return self;
}

- (void)viewDidLoad
{
    [super viewDidLoad];
	// Do any additional setup after loading the view.
    
    NSArray *tempLeftLabel = [[[NSUserDefaults standardUserDefaults] objectForKey:@"iat3_and_4_label_left"]
                              componentsSeparatedByString:@" "];
    _iat03IntroLeftLabel_A.text = tempLeftLabel[0];
    _iat03IntroLeftLabel_OR.text = tempLeftLabel[1];
    _iat03IntroLeftLabel_B.text = tempLeftLabel[2];
    
    NSArray *tempRightLabel = [[[NSUserDefaults standardUserDefaults] objectForKey:@"iat3_and_4_label_right"]
                              componentsSeparatedByString:@" "];
    _iat03IntroRightLabel_A.text = tempRightLabel[0];
    _iat03IntroRightLabel_OR.text = tempRightLabel[1];
    _iat03IntroRightLabel_B.text = tempRightLabel[2];
    
    
    
    
//    _iat3_intro_left_label.text = [[NSUserDefaults standardUserDefaults] objectForKey:@"iat3_and_4_label_left"];
//    _iat3_intro_right_label.text = [[NSUserDefaults standardUserDefaults] objectForKey:@"iat3_and_4_label_right"];
    _intro3.text = [[NSUserDefaults standardUserDefaults] objectForKey:@"intro3"];
    
    [_continueButtonIAT03 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"continue_button"] forState:UIControlStateNormal];
    [_leftButtonIAT3 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_left"] forState:UIControlStateNormal];
    [_rightButtonIAT3 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_right"] forState:UIControlStateNormal];

}

- (void)didReceiveMemoryWarning
{
    [super didReceiveMemoryWarning];
    // Dispose of any resources that can be recreated.
}

- (BOOL)prefersStatusBarHidden
{
    return YES;
}

@end
