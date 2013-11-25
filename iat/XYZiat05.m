//
//  XYZiat05.m
//  iat
//
//  Created by simo on 25/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZiat05.h"
#import "XYZRunTheTask.h"
#import "XYZiat06Intro.h"

@interface XYZiat05 () {
     NSArray *stimuliIAT05;
}

@property(nonatomic, readwrite, weak)IBOutlet UIButton *leftButtonIAT05;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *rightButtonIAT05;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *stimuliLabelIAT05;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat05LabelLeft;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat05LabelRight;

@property (weak, nonatomic) IBOutlet UIImageView *errorImageIAT05;

-(IBAction)buttonsClickedIAT05:(id)sender;

@end

@implementation XYZiat05

int countIAT05 = 0;
double delayInSecondsIAT05 = 0.25;
NSDate *startTimeIAT05;
XYZRunTheTask *runTheTaskIAT05;


-(IBAction)buttonsClickedIAT05:(id)sender
{
    
    UIButton *buttonsIAT05 = (UIButton *)sender;
    NSArray *correctAnswerIAT05 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"correctAnswerIat5"];
    
    // the next view
    XYZiat06Intro *iat06Intro;
    
    NSDate *stopTimeIAT05 = [NSDate date];
    
    bool canTapButtonIAT05 = YES;
    bool measuresTimesIAT05 = NO;
    //    NSLog(measuresTimesIAT02 ? @"Yes" : @"No");
    
    
    countIAT05 = [runTheTaskIAT05   run : canTapButtonIAT05
                                   size : 1 // default 19
                                buttons : buttonsIAT05
                                stimuli : stimuliIAT05
                         correctAnswers : correctAnswerIAT05
                                  count : countIAT05
                             errorImage : _errorImageIAT05
                           stimuliLabel : _stimuliLabelIAT05
                               nextView : iat06Intro
                     nextViewIdentifier : @"iat06Intro"
                                  delay : delayInSecondsIAT05
                          originContext : self
                          measuresTimes : measuresTimesIAT05
                        displayViewTime : (NSDate*)startTimeIAT05
                               stopTime : (NSDate*)stopTimeIAT05
                        timesArrayLabel : nil];
    
    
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
    
    
    startTimeIAT05 = [NSDate date];
    
    runTheTaskIAT05 = [[XYZRunTheTask alloc] init];
    
    [_leftButtonIAT05 setTitle:[[NSUserDefaults standardUserDefaults] stringForKey:@"button_left"] forState:UIControlStateNormal];
    [_rightButtonIAT05 setTitle:[[NSUserDefaults standardUserDefaults] stringForKey:@"button_right"] forState:UIControlStateNormal];
    
    stimuliIAT05 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"stimuli5"];
    _stimuliLabelIAT05.text = stimuliIAT05[countIAT05];
    
    _iat05LabelLeft.text = [[NSUserDefaults standardUserDefaults] stringForKey:@"iat5_label_left"];
    _iat05LabelRight.text = [[NSUserDefaults standardUserDefaults] stringForKey:@"iat5_label_right"];
    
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
