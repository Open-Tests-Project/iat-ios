//
//  XYZiat01.m
//  iat
//
//  Created by simo on 06/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZiat01.h"


@interface XYZiat01 ()

@end


@implementation XYZiat01

@synthesize button_left;
@synthesize button_right;
@synthesize stimulus_label;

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
    
    switch (button.tag) {
        case 1:
            NSLog(@"button left (by tag)");
            stimulus_label.text = @"left";
            break;
        
        case 2:
            NSLog(@"button right (by tag)");
            stimulus_label.text = @"right";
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
    
    button_left.layer.borderWidth=1.0f;
    // #34AADC
    button_left.layer.borderColor = [UIColor blueColor].CGColor;
    // button_left.layer.borderWidth = 1.0;
    button_left.layer.cornerRadius = 10;
    
    
}

- (void)didReceiveMemoryWarning
{
    [super didReceiveMemoryWarning];
    // Dispose of any resources that can be recreated.
}

@end
