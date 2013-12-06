//
//  XYZiat03.m
//  iat
//
//  Created by simo on 25/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZiat03.h"
#import "XYZiat04Intro.h"
#import "XYZRunTheTask.h"

@interface XYZiat03 () {
    NSArray *stimuliIAT03;
    NSArray *correctAnswerIAT03;
    NSArray *colorStimuliLabelArrayIAT03;
}

@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat03LeftLabel_A;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat03LeftLabel_OR;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat03LeftLabel_B;

@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat03RightLabel_A;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat03RightLabel_OR;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat03RightLabel_B;

@property(nonatomic, readwrite, weak)IBOutlet UILabel *stimuliLabelIAT03;

@property(nonatomic, readwrite, weak)IBOutlet UIButton *leftButtonTaskIAT03;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *rightButtonTaskIAT03;

@property (weak, nonatomic) IBOutlet UIImageView *errorImageIAT03;

-(IBAction)buttonsClickedIAT03:(id)sender;

@end

@implementation XYZiat03

int countIAT03 = 0;
double delayInSecondsIAT03 = 0.25;
NSDate *startTimeIAT03;
XYZRunTheTask *runTheTaskIAT03;
//bool canTapButtonIAT3 = YES;
bool measuresTimesIAT03 = YES;
bool changeStimuliLabelIAT03 = YES;

-(IBAction)buttonsClickedIAT03:(id)sender
{
    
    UIButton *buttonsIAT03 = (UIButton *)sender;
    XYZiat04Intro *iat04Intro;
    NSDate *stopTimeIAT03 = [NSDate date];
    
    
    countIAT03 = [runTheTaskIAT03 run : [[NSUserDefaults standardUserDefaults] boolForKey:@"canTapButton"]
                                 size : 19 // default 19
                              buttons : buttonsIAT03
                              stimuli : stimuliIAT03
                       correctAnswers : correctAnswerIAT03
                                count : countIAT03
                           errorImage : _errorImageIAT03
                         stimuliLabel : _stimuliLabelIAT03
                             nextView : iat04Intro
                   nextViewIdentifier : @"iat04Intro"
                                delay : delayInSecondsIAT03
                        originContext : self
                        measuresTimes : measuresTimesIAT03
                      displayViewTime : (NSDate*)startTimeIAT03
                             stopTime : (NSDate*)stopTimeIAT03
                      timesArrayLabel : @"timesArrayIAT03"
                   changeColorStimuli : changeStimuliLabelIAT03
               colorStimuliLabelArray : colorStimuliLabelArrayIAT03];
    
    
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
    
    runTheTaskIAT03 = [[XYZRunTheTask alloc] init];
    
    NSArray *tempLeftLabel = [[[NSUserDefaults standardUserDefaults] objectForKey:@"iat3_and_4_label_left"]
                              componentsSeparatedByString:@" "];
    _iat03LeftLabel_A.text = tempLeftLabel[0];
    _iat03LeftLabel_OR.text = tempLeftLabel[1];
    _iat03LeftLabel_B.text = tempLeftLabel[2];
    
    NSArray *tempRightLabel = [[[NSUserDefaults standardUserDefaults] objectForKey:@"iat3_and_4_label_right"]
                               componentsSeparatedByString:@" "];
    _iat03RightLabel_A.text = tempRightLabel[0];
    _iat03RightLabel_OR.text = tempRightLabel[1];
    _iat03RightLabel_B.text = tempRightLabel[2];
    
//    NSLog(@"%@", tempLeftLabel);
//    NSLog(@"%@", tempRightLabel);

    correctAnswerIAT03 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"correctAnswerIat3"];
    colorStimuliLabelArrayIAT03 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"colorStimuliLabelIAT3"];
    
    stimuliIAT03 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"stimuli3"];
    // assign the color of the first stimulo 
    [XYZRunTheTask changeColorToStimuliLabel:colorStimuliLabelArrayIAT03 onLabel:_stimuliLabelIAT03 count:countIAT03];
    _stimuliLabelIAT03.text = stimuliIAT03[countIAT03];
    
    [_leftButtonTaskIAT03 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_left"] forState:UIControlStateNormal];
    [_rightButtonTaskIAT03 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_right"] forState:UIControlStateNormal];
    
    startTimeIAT03 = [NSDate date];
    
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
