//
//  XYZiat01_introViewController.m
//  iat
//
//  Created by simo on 07/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZiat01_introViewController.h"

@interface XYZiat01_introViewController ()

@end

@implementation XYZiat01_introViewController

@synthesize iat1_intro_left_label;
@synthesize iat1_intro_left_label_text;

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
    self.iat1_intro_left_label.text = iat1_intro_left_label_text;
}

- (void)didReceiveMemoryWarning
{
    [super didReceiveMemoryWarning];
    // Dispose of any resources that can be recreated.
}

@end
