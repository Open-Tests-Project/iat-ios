//
//  XYZiat04.m
//  iat
//
//  Created by simo on 25/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZiat04.h"
#import "XYZiat05Intro.h"
#import "XYZRunTheTask.h"

@interface XYZiat04 (){
    NSArray *stimuliIAT04;
    NSArray *correctAnswerIAT04;
    NSArray *colorStimuliLabelArrayIAT04;
}

@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat04LeftLabel_A;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat04LeftLabel_OR;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat04LeftLabel_B;

@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat04RightLabel_A;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat04RightLabel_OR;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat04RightLabel_B;

@property(nonatomic, readwrite, weak)IBOutlet UILabel *stimuliLabelIAT04;

@property(nonatomic, readwrite, weak)IBOutlet UIButton *leftButtonTaskIAT04;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *rightButtonTaskIAT04;

@property (weak, nonatomic) IBOutlet UIImageView *errorImageIAT04;

-(IBAction)buttonsClickedIAT04:(id)sender;

@end

@implementation XYZiat04

int countIAT04 = 0;
double delayInSecondsIAT04 = 0.25;
NSDate *startTimeIAT04;
XYZRunTheTask *runTheTaskIAT04;
//bool canTapButtonIAT4 = YES;
bool measuresTimesIAT04 = YES;
bool changeStimuliLabelIAT04 = YES;

-(IBAction)buttonsClickedIAT04:(id)sender
{
    
    UIButton *buttonsIAT04 = (UIButton *)sender;
    // next intro
    XYZiat05Intro *iat05Intro;
    NSDate *stopTimeIAT04 = [NSDate date];
    
    countIAT04 = [runTheTaskIAT04 run : [[NSUserDefaults standardUserDefaults] boolForKey:@"canTapButton"]
                                 size : 39 // default 39
                              buttons : buttonsIAT04
                              stimuli : stimuliIAT04
                       correctAnswers : correctAnswerIAT04
                                count : countIAT04
                           errorImage : _errorImageIAT04
                         stimuliLabel : _stimuliLabelIAT04
                             nextView : iat05Intro
                   nextViewIdentifier : @"iat05Intro"
                                delay : delayInSecondsIAT04
                        originContext : self
                        measuresTimes : measuresTimesIAT04
                      displayViewTime : (NSDate*)startTimeIAT04
                             stopTime : (NSDate*)stopTimeIAT04
                      timesArrayLabel : @"timesArrayIAT04"
                   changeColorStimuli : changeStimuliLabelIAT04
               colorStimuliLabelArray : colorStimuliLabelArrayIAT04];
    
    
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
    
    runTheTaskIAT04 = [[XYZRunTheTask alloc] init];
    
    NSArray *tempLeftLabel = [[[NSUserDefaults standardUserDefaults] objectForKey:@"iat3_and_4_label_left"]
                              componentsSeparatedByString:@" "];
    _iat04LeftLabel_A.text = tempLeftLabel[0];
    _iat04LeftLabel_OR.text = tempLeftLabel[1];
    _iat04LeftLabel_B.text = tempLeftLabel[2];
    
    NSArray *tempRightLabel = [[[NSUserDefaults standardUserDefaults] objectForKey:@"iat3_and_4_label_right"                ] componentsSeparatedByString:@" "];
    _iat04RightLabel_A.text = tempRightLabel[0];
    _iat04RightLabel_OR.text = tempRightLabel[1];
    _iat04RightLabel_B.text = tempRightLabel[2];
    
    correctAnswerIAT04 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"correctAnswerIat4"];
    colorStimuliLabelArrayIAT04 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"colorStimuliLabelIAT4"];
    
    stimuliIAT04 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"stimuli4"];
    // assign the color of the first stimulo
    [XYZRunTheTask changeColorToStimuliLabel:colorStimuliLabelArrayIAT04 onLabel:_stimuliLabelIAT04 count:countIAT04];
    _stimuliLabelIAT04.text = stimuliIAT04[countIAT04];
    
    [_leftButtonTaskIAT04 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_left"] forState:UIControlStateNormal];
    [_rightButtonTaskIAT04 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_right"] forState:UIControlStateNormal];
    
    startTimeIAT04 = [NSDate date];
    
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
