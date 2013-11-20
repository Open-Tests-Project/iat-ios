//
//  XYZiat01_introViewController.m
//  iat
//
//  Created by simo on 07/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZViewController.h"
#import "XYZiat01_introViewController.h"
#import "XYZiat01.h"


@interface XYZiat01_introViewController ()
    


//@property(nonatomic,retain)IBOutlet UILabel *iat1_intro_left_label;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat1_intro_left_label;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat1_intro_right_label;
@property(nonatomic, readwrite, weak)IBOutlet UITextView *intro1;

@property(nonatomic, readwrite, weak)IBOutlet UIButton *leftButton;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *rightButton;



@end

@implementation XYZiat01_introViewController

//@synthesize iat1_intro_left_label;
//@synthesize iat1_intro_left_label_text;
//@synthesize iat1_intro_right_label;
//@synthesize iat1_intro_right_label_text;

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
    _iat1_intro_left_label.text = _iat1_intro_left_label_text;
    _iat1_intro_right_label.text = _iat1_intro_right_label_text;
    _intro1.text = _intro1Text;
    
    [_leftButton setTitle:_leftButtonText forState:UIControlStateNormal];
    [_rightButton setTitle:_rightButtonText forState:UIControlStateNormal];
    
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

@end
