//
//  XYZiat01.m
//  iat
//
//  Created by simo on 06/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZiat01.h"
//#import "XYZViewController.h"
//#import "XYZiat01_introViewController.h"
//#import "XYZText.h"

@interface XYZiat01 () {
    NSArray *stimuli1;
    
}

@property(nonatomic, readwrite, weak)IBOutlet UIButton *leftButton;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *rightButton;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *stimuliLabel;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat1LabelLeft;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat1LabelRight;

-(IBAction)buttonsClicked:(id)sender;

@end


@implementation XYZiat01

int count = 0;
//@synthesize button_left;
//@synthesize button_right;


// :(NSInteger)buttonIndex

-(IBAction)buttonsClicked:(id)sender {
    
    // 2 ways to retrieve the label of the button
    // sender è un puntatore all'oggetto
    // che ha fatto la chiamata
    // il bottone premuto   
    UIButton *button = (UIButton *)sender;
    
    // NSString *buttonTitle = button.currentTitle;
    // NSLog(@"Button title: %@", buttonTitleShort);
    
    // NSString *buttonTitleShort = [[sender titleLabel] text];
    // NSLog(@"Button title: %@", buttonTitle);
    
    // NSLog(@"Button tag: %ld", (long)button.tag);
    
    // +++
    // string comparison
    //NSString *hat = @"cappello";
    //if([hat isEqualToString:@"Sombrero"]) {
    //}
    NSArray *correctAnswerIAt1 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"correctAnswerIat1"];

    
//    NSLog(@"%@", stimuli1);
    
    switch (button.tag) {
        // left button
        case 1:
            if([correctAnswerIAt1[count] isEqualToString:@"left"]) {
                NSLog(@"correct");
                count += 1;
                _stimuliLabel.text = stimuli1[count];
            }
            else {
                NSLog(@"error");
            }
            
            break;
        // right button
        case 2:
            if([correctAnswerIAt1[count] isEqualToString:@"right"]) {
                NSLog(@"correct");
                count += 1;
                _stimuliLabel.text = stimuli1[count];

            }
            else {
                NSLog(@"error");
            }
            break;
        default:
            break;
    }
    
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
    
//    rounded buttons
//    _leftButton.layer.borderWidth=1.0f;
//    // #34AADC
//    _leftButton.layer.borderColor = [UIColor blueColor].CGColor;
//    // button_left.layer.borderWidth = 1.0;
//    _leftButton.layer.cornerRadius = 10;
    
    [_leftButton setTitle:[[NSUserDefaults standardUserDefaults] stringForKey:@"button_left"] forState:UIControlStateNormal];
    [_rightButton setTitle:[[NSUserDefaults standardUserDefaults] stringForKey:@"button_right"] forState:UIControlStateNormal];
    _iat1LabelLeft.text = [[NSUserDefaults standardUserDefaults] stringForKey:@"iat1_label_left"];
    _iat1LabelRight.text = [[NSUserDefaults standardUserDefaults] stringForKey:@"iat1_label_right"];
    
    stimuli1 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"stimuli1"];
    _stimuliLabel.text = stimuli1[count];

    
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
