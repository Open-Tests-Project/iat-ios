//
//  XYZiat06Intro.m
//  iat
//
//  Created by simo on 25/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZiat06Intro.h"

@interface XYZiat06Intro ()

@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat06IntroLeftLabel_A;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat06IntroLeftLabel_OR;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat06IntroLeftLabel_B;

@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat06IntroRightLabel_A;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat06IntroRightLabel_OR;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat06IntroRightLabel_B;

@property(nonatomic, readwrite, weak)IBOutlet UITextView *intro06;

@property(nonatomic, readwrite, weak)IBOutlet UIButton *leftButtonIAT06;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *rightButtonIAT06;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *continueButtonIAT06;

@end

@implementation XYZiat06Intro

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
    _iat06IntroLeftLabel_A.text = tempLeftLabel[0];
    _iat06IntroLeftLabel_OR.text = tempLeftLabel[1];
    _iat06IntroLeftLabel_B.text = tempLeftLabel[2];
    
    NSArray *tempRightLabel = [[[NSUserDefaults standardUserDefaults] objectForKey:@"iat6_and_7_label_right"]
                               componentsSeparatedByString:@" "];
    _iat06IntroRightLabel_A.text = tempRightLabel[0];
    _iat06IntroRightLabel_OR.text = tempRightLabel[1];
    _iat06IntroRightLabel_B.text = tempRightLabel[2];
    
    _intro06.text = [[NSUserDefaults standardUserDefaults] objectForKey:@"intro6"];
    
    [_continueButtonIAT06 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"continue_button"] forState:UIControlStateNormal];
    [_leftButtonIAT06 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_left"] forState:UIControlStateNormal];
    [_rightButtonIAT06 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_right"] forState:UIControlStateNormal];
    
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
