//
//  XYZiat02_intro.m
//  iat
//
//  Created by simo on 22/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZiat02_intro.h"
#import "XYZiat02ViewController.h"

@interface XYZiat02_intro ()

@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat2_intro_left_label;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat2_intro_right_label;
@property(nonatomic, readwrite, weak)IBOutlet UITextView *intro2;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *leftButtonIAT2;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *rightButtonIAT2;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *continueButtonIAT02;

-(IBAction)buttonsClickedIAT2Intro:(id)sender;

@end

@implementation XYZiat02_intro

-(IBAction)buttonsClickedIAT2Intro:(id)sender
{
    XYZiat02ViewController *iat2Task = [self.storyboard instantiateViewControllerWithIdentifier:@"IAT02Task"];
    [self.navigationController pushViewController:iat2Task animated:YES];
    return;
}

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
    
    _iat2_intro_left_label.text = [[NSUserDefaults standardUserDefaults] objectForKey:@"iat2_label_left"];
    _iat2_intro_right_label.text = [[NSUserDefaults standardUserDefaults] objectForKey:@"iat2_label_right"];
    _intro2.text = [[NSUserDefaults standardUserDefaults] objectForKey:@"intro2"];
    
    [_continueButtonIAT02 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"continue_button"] forState:UIControlStateNormal];
    [_leftButtonIAT2 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_left"] forState:UIControlStateNormal];
    [_rightButtonIAT2 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_right"] forState:UIControlStateNormal];
    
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
