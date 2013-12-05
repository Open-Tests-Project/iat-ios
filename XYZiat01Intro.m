//
//  XYZiat01Intro.m
//  iat
//
//  Created by simo on 07/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZViewController.h"
#import "XYZiat01Intro.h"
#import "XYZiat01.h"


@interface XYZiat01Intro ()
    


//@property(nonatomic,retain)IBOutlet UILabel *iat1_intro_left_label;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat1_intro_left_label;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat1_intro_right_label;
@property(nonatomic, readwrite, weak)IBOutlet UITextView *intro1;

@property(nonatomic, readwrite, weak)IBOutlet UIButton *leftButtonIAT01;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *rightButtonIAT01;

@property(nonatomic, readwrite, weak)IBOutlet UIButton *continueButtonIAT01;

-(IBAction)buttonsClickedIAT01Intro:(id)sender;

@end

@implementation XYZiat01Intro

//@synthesize iat1_intro_left_label;
//@synthesize iat1_intro_left_label_text;
//@synthesize iat1_intro_right_label;
//@synthesize iat1_intro_right_label_text;

-(IBAction)buttonsClickedIAT01Intro:(id)sender
{
    XYZiat01 *iat01Task = [self.storyboard instantiateViewControllerWithIdentifier:@"IAT01Task"];
    [self.navigationController pushViewController:iat01Task animated:YES];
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
//    _iat1_intro_left_label.text = _iat1_intro_left_label_text;
//    _iat1_intro_right_label.text = _iat1_intro_right_label_text;
//    _intro1.text = _intro1Text;
//    [_leftButton setTitle:_leftButtonText forState:UIControlStateNormal];
//    [_rightButton setTitle:_rightButtonText forState:UIControlStateNormal];
    
    self.navigationController.navigationBar.hidden = YES;
    
    _iat1_intro_left_label.text = [[NSUserDefaults standardUserDefaults] objectForKey:@"iat1_label_left"];
    _iat1_intro_right_label.text = [[NSUserDefaults standardUserDefaults] objectForKey:@"iat1_label_right"];
    
    _intro1.text = [[NSUserDefaults standardUserDefaults] objectForKey:@"intro1"];
    
    [_continueButtonIAT01 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"continue_button"] forState:UIControlStateNormal];
    [_leftButtonIAT01 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_left"] forState:UIControlStateNormal];
    [_rightButtonIAT01 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_right"] forState:UIControlStateNormal];

    
//     NSLog(@"%@", _passingStimuli);

}

//- (void)prepareForSegue:(UIStoryboardSegue *)segue sender:(id)sender
//{
//    //    XYZText *Text = [[XYZText alloc] init];
//    //    [Text initTask];
//    //    [Text debug];
//    
//    if ([segue.identifier isEqualToString:@"iat1_intro_iat1_task_segue"])
//    {
//        //NSIndexPath *indexPath = [self.tableView indexPathForSelectedRow];
//        XYZiat01 *destViewController = segue.destinationViewController;
//        
//        destViewController.stimuliArray1 = _passingStimuli1;
//        
//    }
//    
//}

- (void)didReceiveMemoryWarning
{
    [super didReceiveMemoryWarning];
    // Dispose of any resources that can be recreated.
}

- (BOOL)prefersStatusBarHidden
{
    return YES;
}

//- (BOOL)prefersNa
//{
//    return YES;
//}

@end
