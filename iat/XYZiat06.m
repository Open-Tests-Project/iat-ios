//
//  XYZiat06.m
//  iat
//
//  Created by simo on 25/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZiat06.h"
#import "XYZiat07Intro.h"
#import "XYZRunTheTask.h"


@interface XYZiat06 () {
    NSArray *stimuliIAT06;
    NSArray *correctAnswerIAT06;
    NSArray *colorStimuliLabelArrayIAT06;
}

@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat06LeftLabel_A;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat06LeftLabel_OR;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat06LeftLabel_B;

@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat06RightLabel_A;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat06RightLabel_OR;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat06RightLabel_B;

@property(nonatomic, readwrite, weak)IBOutlet UILabel *stimuliLabelIAT06;

@property(nonatomic, readwrite, weak)IBOutlet UIButton *leftButtonTaskIAT06;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *rightButtonTaskIAT06;

@property (weak, nonatomic) IBOutlet UIImageView *errorImageIAT06;

-(IBAction)buttonsClickedIAT06:(id)sender;

@end

@implementation XYZiat06

int countIAT06 = 0;
double delayInSecondsIAT06 = 0.25;
NSDate *startTimeIAT06;
XYZRunTheTask *runTheTaskIAT06;
//bool canTapButtonIAT6 = YES;
bool measuresTimesIAT06 = YES;
bool changeStimuliLabelIAT06 = YES;


-(IBAction)buttonsClickedIAT06:(id)sender
{
    
    UIButton *buttonsIAT06 = (UIButton *)sender;
    
    // next intro
    XYZiat07Intro *iat07Intro;
    
    NSDate *stopTimeIAT06 = [NSDate date];
    

    countIAT06 = [runTheTaskIAT06 run : [[NSUserDefaults standardUserDefaults] boolForKey:@"canTapButton"]
                                 size : 19 // default 19
                              buttons : buttonsIAT06
                              stimuli : stimuliIAT06
                       correctAnswers : correctAnswerIAT06
                                count : countIAT06
                           errorImage : _errorImageIAT06
                         stimuliLabel : _stimuliLabelIAT06
                             nextView : iat07Intro
                   nextViewIdentifier : @"iat07Intro"
                                delay : delayInSecondsIAT06
                        originContext : self
                        measuresTimes : measuresTimesIAT06
                      displayViewTime : (NSDate*)startTimeIAT06
                             stopTime : (NSDate*)stopTimeIAT06
                      timesArrayLabel : @"timesArrayIAT06"
                   changeColorStimuli : changeStimuliLabelIAT06
               colorStimuliLabelArray : colorStimuliLabelArrayIAT06];
    
    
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
    
    runTheTaskIAT06 = [[XYZRunTheTask alloc] init];
    
    NSArray *tempLeftLabel = [[[NSUserDefaults standardUserDefaults] objectForKey:@"iat6_and_7_label_left"]
                              componentsSeparatedByString:@" "];
    _iat06LeftLabel_A.text = tempLeftLabel[0];
    _iat06LeftLabel_OR.text = tempLeftLabel[1];
    _iat06LeftLabel_B.text = tempLeftLabel[2];
    
    NSArray *tempRightLabel = [[[NSUserDefaults standardUserDefaults] objectForKey:@"iat6_and_7_label_right"                ] componentsSeparatedByString:@" "];
    _iat06RightLabel_A.text = tempRightLabel[0];
    _iat06RightLabel_OR.text = tempRightLabel[1];
    _iat06RightLabel_B.text = tempRightLabel[2];
    
    correctAnswerIAT06 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"correctAnswerIat6"];
    colorStimuliLabelArrayIAT06 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"colorStimuliLabelIAT6"];
    
    stimuliIAT06 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"stimuli6"];
    _stimuliLabelIAT06.text = stimuliIAT06[countIAT06];
    
    [_leftButtonTaskIAT06 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_left"] forState:UIControlStateNormal];
    [_rightButtonTaskIAT06 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_right"] forState:UIControlStateNormal];
    
    startTimeIAT06 = [NSDate date];
    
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
