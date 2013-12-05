//
//  XYZiat04Intro.m
//  iat
//
//  Created by simo on 25/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZiat04Intro.h"

@interface XYZiat04Intro ()

@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat04IntroLeftLabel_A;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat04IntroLeftLabel_OR;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat04IntroLeftLabel_B;

@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat04IntroRightLabel_A;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat04IntroRightLabel_OR;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat04IntroRightLabel_B;

@property(nonatomic, readwrite, weak)IBOutlet UITextView *intro04;

@property(nonatomic, readwrite, weak)IBOutlet UIButton *leftButtonIAT04;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *rightButtonIAT04;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *continueButtonIAT04;

@end

@implementation XYZiat04Intro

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
    _iat04IntroLeftLabel_A.text = tempLeftLabel[0];
    _iat04IntroLeftLabel_OR.text = tempLeftLabel[1];
    _iat04IntroLeftLabel_B.text = tempLeftLabel[2];
    
    NSArray *tempRightLabel = [[[NSUserDefaults standardUserDefaults] objectForKey:@"iat3_and_4_label_right"]
                               componentsSeparatedByString:@" "];
    _iat04IntroRightLabel_A.text = tempRightLabel[0];
    _iat04IntroRightLabel_OR.text = tempRightLabel[1];
    _iat04IntroRightLabel_B.text = tempRightLabel[2];
    
    _intro04.text = [[NSUserDefaults standardUserDefaults] objectForKey:@"intro4"];
    
    [_continueButtonIAT04 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"continue_button"] forState:UIControlStateNormal];
    [_leftButtonIAT04 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_left"] forState:UIControlStateNormal];
    [_rightButtonIAT04 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_right"] forState:UIControlStateNormal];
    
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
