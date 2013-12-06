//
//  XYZiat07.m
//  iat
//
//  Created by simo on 25/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZiat07.h"
#import "XYZExplanation.h"
#import "XYZRunTheTask.h"

@interface XYZiat07 () {
    NSArray *stimuliIAT07;
    NSArray *correctAnswerIAT07;
    NSArray *colorStimuliLabelArrayIAT07;
}


@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat07LeftLabel_A;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat07LeftLabel_OR;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat07LeftLabel_B;

@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat07RightLabel_A;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat07RightLabel_OR;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat07RightLabel_B;

@property(nonatomic, readwrite, weak)IBOutlet UILabel *stimuliLabelIAT07;

@property(nonatomic, readwrite, weak)IBOutlet UIButton *leftButtonTaskIAT07;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *rightButtonTaskIAT07;

@property (weak, nonatomic) IBOutlet UIImageView *errorImageIAT07;

-(IBAction)buttonsClickedIAT07:(id)sender;


@end

@implementation XYZiat07

int countIAT07 = 0;
double delayInSecondsIAT07 = 0.25;
NSDate *startTimeIAT07;
XYZRunTheTask *runTheTaskIAT07;
//bool canTapButtonIAT7 = YES;
bool measuresTimesIAT07 = YES;
bool changeStimuliLabelIAT07 = YES;

-(IBAction)buttonsClickedIAT07:(id)sender
{
    
    UIButton *buttonsIAT07 = (UIButton *)sender;
    
    // next intro
    XYZExplanation *explanationView;
    
    NSDate *stopTimeIAT07 = [NSDate date];
    
    countIAT07 = [runTheTaskIAT07 run : [[NSUserDefaults standardUserDefaults] boolForKey:@"canTapButton"]
                                 size : 39 // default 39
                              buttons : buttonsIAT07
                              stimuli : stimuliIAT07
                       correctAnswers : correctAnswerIAT07
                                count : countIAT07
                           errorImage : _errorImageIAT07
                         stimuliLabel : _stimuliLabelIAT07
                             nextView : explanationView
                   nextViewIdentifier : @"explanation"
                                delay : delayInSecondsIAT07
                        originContext : self
                        measuresTimes : measuresTimesIAT07
                      displayViewTime : (NSDate*)startTimeIAT07
                             stopTime : (NSDate*)stopTimeIAT07
                      timesArrayLabel : @"timesArrayIAT07"
                   changeColorStimuli : changeStimuliLabelIAT07
               colorStimuliLabelArray : colorStimuliLabelArrayIAT07];
    
    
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
    
    runTheTaskIAT07 = [[XYZRunTheTask alloc] init];
    
    NSArray *tempLeftLabel = [[[NSUserDefaults standardUserDefaults] objectForKey:@"iat6_and_7_label_left"]
                              componentsSeparatedByString:@" "];
    _iat07LeftLabel_A.text = tempLeftLabel[0];
    _iat07LeftLabel_OR.text = tempLeftLabel[1];
    _iat07LeftLabel_B.text = tempLeftLabel[2];
    
    NSArray *tempRightLabel = [[[NSUserDefaults standardUserDefaults] objectForKey:@"iat6_and_7_label_right"                ] componentsSeparatedByString:@" "];
    _iat07RightLabel_A.text = tempRightLabel[0];
    _iat07RightLabel_OR.text = tempRightLabel[1];
    _iat07RightLabel_B.text = tempRightLabel[2];
    
    correctAnswerIAT07 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"correctAnswerIat7"];
    colorStimuliLabelArrayIAT07 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"colorStimuliLabelIAT7"];
    
    stimuliIAT07 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"stimuli7"];
    _stimuliLabelIAT07.text = stimuliIAT07[countIAT07];
    
    [_leftButtonTaskIAT07 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_left"] forState:UIControlStateNormal];
    [_rightButtonTaskIAT07 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_right"] forState:UIControlStateNormal];
    
    startTimeIAT07 = [NSDate date];
    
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
