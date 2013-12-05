//
//  XYZiat02ViewController.m
//  iat
//
//  Created by simo on 23/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZiat02ViewController.h"
#import "XYZRunTheTask.h"
#import "XYZiat03IntroViewController.h"

@interface XYZiat02ViewController () {
    NSArray *correctAnswerIAT02;
    NSArray *stimuliIAT02;
}

@property(nonatomic, readwrite, weak)IBOutlet UIButton *leftButtonIAT2;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *rightButtonIAT2;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *stimuliLabelIAT2;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat2LabelLeft;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat2LabelRight;

@property (weak, nonatomic) IBOutlet UIImageView *errorImageIAT2;

-(IBAction)buttonsClickedIAT2:(id)sender;

@end



@implementation XYZiat02ViewController

int countIAT02 = 0;
double delayInSecondsIAT02 = 0.25;
NSDate *startTimeIAT02;
XYZRunTheTask *runTheTaskIAT02;
//bool canTapButtonIAT2 = YES;
bool measuresTimesIAT02 = NO;
bool changeStimuliLabelIAT02 = NO;


-(IBAction)buttonsClickedIAT2:(id)sender
{
    
    UIButton *buttonsIAT02 = (UIButton *)sender;
    
//    NSArray *correctAnswerIAT02 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"correctAnswerIat2"];
    
    XYZiat03IntroViewController *iat03Intro;
    NSDate *stopTimeIAT02 = [NSDate date];
    
    
    countIAT02 = [runTheTaskIAT02   run : [[NSUserDefaults standardUserDefaults] boolForKey:@"canTapButton"]
                                   size : 1 // default 19
                                buttons : buttonsIAT02
                                stimuli : stimuliIAT02
                         correctAnswers : correctAnswerIAT02
                                  count : countIAT02
                             errorImage : _errorImageIAT2
                           stimuliLabel : _stimuliLabelIAT2
                               nextView : iat03Intro
                     nextViewIdentifier : @"iat03Intro"
                                  delay : delayInSecondsIAT02
                          originContext : self
                          measuresTimes : measuresTimesIAT02
                        displayViewTime : (NSDate*)startTimeIAT02
                               stopTime : (NSDate*)stopTimeIAT02
                        timesArrayLabel : nil
                     changeColorStimuli : changeStimuliLabelIAT02
                 colorStimuliLabelArray : nil];
    
//    if (canTapButtonIAT2) {
//        
//        switch (buttonsIAT2.tag) {
//                // left button
//            case 1:
//                if([correctAnswerIAT2[countIAT2] isEqualToString:@"left"]) {
//                    
//                    canTapButtonIAT2 = NO;
//                    [_errorImageIAT2 setHidden:YES];
//                    [_stimuliLabelIAT2 setHidden:YES];
//                    
//                    // go to the next view if the task is finish
//                    // +++ poi metti >= 19
//                    if (countIAT2 >= size)
//                    {
//                        NSLog(@"ok");
//                        XYZiat03IntroViewController *iat03Intro = [self.storyboard instantiateViewControllerWithIdentifier:@"iat03Intro"];
//                        [self.navigationController pushViewController:iat03Intro animated:YES];
//                        return;
//                    }
//                    
//                    countIAT2 += 1;
//                    
//                    dispatch_time_t popTime = dispatch_time(DISPATCH_TIME_NOW, delayInSecondsIAT2 * NSEC_PER_SEC);
//                    dispatch_after(popTime, dispatch_get_main_queue(), ^(void){
//                        
//                        [_stimuliLabelIAT2 setHidden:NO];
//                        _stimuliLabelIAT2.text = stimuli2[countIAT2];
//                        NSLog(@"%d", countIAT2);
//                        
//                        canTapButtonIAT2 = YES;
//                        
//                    });
//                    
//                }
//                
//                else {
//                    
//                    //                NSLog(@"error");
//                    [_errorImageIAT2 setHidden:NO];
//                    
//                }
//                
//                break;
//                // right button
//            case 2:
//                if([correctAnswerIAT2[countIAT2] isEqualToString:@"right"]) {
//                    
//                    canTapButtonIAT2 = NO;
//                    [_errorImageIAT2 setHidden:YES];
//                    [_stimuliLabelIAT2 setHidden:YES];
//                    
//                    // go to the next view if the task is finish
//                    if (countIAT2 >= size)
//                    {
//                        NSLog(@"ok");
//                        XYZiat03IntroViewController *iat03Intro = [self.storyboard instantiateViewControllerWithIdentifier:@"iat03Intro"];
//                        [self.navigationController pushViewController:iat03Intro animated:YES];
//                        return;
//                    }
//                    
//                    countIAT2 += 1;
//                    
//                    dispatch_time_t popTime = dispatch_time(DISPATCH_TIME_NOW, delayInSecondsIAT2 * NSEC_PER_SEC);
//                    dispatch_after(popTime, dispatch_get_main_queue(), ^(void) {
//                        
//                        [_stimuliLabelIAT2 setHidden:NO];
//                        _stimuliLabelIAT2.text = stimuli2[countIAT2];
//                        NSLog(@"%d", countIAT2);
//                        
//                        canTapButtonIAT2 = YES;
//                        
//                    });
//                    
//                }
//                else {
//                    
//                    //                NSLog(@"error");
//                    [_errorImageIAT2 setHidden:NO];
//                    
//                }
//                break;
//            default:
//                break;
//        }
//        
//    } // end if (canTapButtonIAT2)
    
    
    

    
    
    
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
    
    runTheTaskIAT02 = [[XYZRunTheTask alloc] init];

    
    [_leftButtonIAT2 setTitle:[[NSUserDefaults standardUserDefaults] stringForKey:@"button_left"] forState:UIControlStateNormal];
    [_rightButtonIAT2 setTitle:[[NSUserDefaults standardUserDefaults] stringForKey:@"button_right"] forState:UIControlStateNormal];
    
    correctAnswerIAT02 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"correctAnswerIat2"];
    
    stimuliIAT02 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"stimuli2"];
    _stimuliLabelIAT2.text = stimuliIAT02[countIAT02];
    
    _iat2LabelLeft.text = [[NSUserDefaults standardUserDefaults] stringForKey:@"iat2_label_left"];
    _iat2LabelRight.text = [[NSUserDefaults standardUserDefaults] stringForKey:@"iat2_label_right"];
    
    startTimeIAT02 = [NSDate date];
    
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
