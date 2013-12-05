//
//  XYZiat07Intro.m
//  iat
//
//  Created by simo on 25/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZiat07Intro.h"

@interface XYZiat07Intro ()

@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat07IntroLeftLabel_A;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat07IntroLeftLabel_OR;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat07IntroLeftLabel_B;

@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat07IntroRightLabel_A;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat07IntroRightLabel_OR;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat07IntroRightLabel_B;

@property(nonatomic, readwrite, weak)IBOutlet UITextView *intro07;

@property(nonatomic, readwrite, weak)IBOutlet UIButton *leftButtonIAT07;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *rightButtonIAT07;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *continueButtonIAT07;

@end

@implementation XYZiat07Intro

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
    
    NSArray *tempLeftLabel = [[[NSUserDefaults standardUserDefaults] objectForKey:@"iat6_and_7_label_left"]
                              componentsSeparatedByString:@" "];
    _iat07IntroLeftLabel_A.text = tempLeftLabel[0];
    _iat07IntroLeftLabel_OR.text = tempLeftLabel[1];
    _iat07IntroLeftLabel_B.text = tempLeftLabel[2];
    
    NSArray *tempRightLabel = [[[NSUserDefaults standardUserDefaults] objectForKey:@"iat6_and_7_label_right"]
                               componentsSeparatedByString:@" "];
    _iat07IntroRightLabel_A.text = tempRightLabel[0];
    _iat07IntroRightLabel_OR.text = tempRightLabel[1];
    _iat07IntroRightLabel_B.text = tempRightLabel[2];
    
    _intro07.text = [[NSUserDefaults standardUserDefaults] objectForKey:@"intro7"];
    
    [_continueButtonIAT07 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"continue_button"] forState:UIControlStateNormal];
    [_leftButtonIAT07 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_left"] forState:UIControlStateNormal];
    [_rightButtonIAT07 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_right"] forState:UIControlStateNormal];
    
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
