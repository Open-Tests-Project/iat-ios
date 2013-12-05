//
//  XYZiat05Intro.m
//  iat
//
//  Created by simo on 25/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZiat05Intro.h"

@interface XYZiat05Intro ()

@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat05IntroLeftLabel;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat05IntroRightLabel;
@property(nonatomic, readwrite, weak)IBOutlet UITextView *intro05;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *leftButtonIAT05Intro;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *rightButtonIAT05Intro;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *continueButtonIAT05;

//-(IBAction)buttonsClickedIAT05Intro:(id)sender;

@end

@implementation XYZiat05Intro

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
    
    _iat05IntroLeftLabel.text = [[NSUserDefaults standardUserDefaults] objectForKey:@"iat5_label_left"];
    _iat05IntroRightLabel.text = [[NSUserDefaults standardUserDefaults] objectForKey:@"iat5_label_right"];
    _intro05.text = [[NSUserDefaults standardUserDefaults] objectForKey:@"intro5"];
    
    [_continueButtonIAT05 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"continue_button"] forState:UIControlStateNormal];
    [_leftButtonIAT05Intro setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_left"] forState:UIControlStateNormal];
    [_rightButtonIAT05Intro setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_right"] forState:UIControlStateNormal];
    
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
