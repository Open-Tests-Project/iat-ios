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

-(IBAction)buttonsClickedIAT03:(id)sender
{
    
    UIButton *buttonsIAT03 = (UIButton *)sender;
    NSArray *correctAnswerIAT03 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"correctAnswerIat3"];
    
    XYZiat04Intro *iat04Intro;
    
    NSDate *stopTimeIAT03 = [NSDate date];
    
//    NSLog(@"%@", correctAnswerIAT03);
    
    bool canTapButtonIAT3 = YES;
    bool measuresTimesIAT03 = YES;
    
    countIAT03 = [runTheTaskIAT03 run : canTapButtonIAT3
                                 size : 1 // default 19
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
                      timesArrayLabel : @"timesArrayIAT03"];
    
    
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
    startTimeIAT03 = [NSDate date];
    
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

    
    stimuliIAT03 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"stimuli3"];
    _stimuliLabelIAT03.text = stimuliIAT03[countIAT03];
    
    [_leftButtonTaskIAT03 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_left"] forState:UIControlStateNormal];
    [_rightButtonTaskIAT03 setTitle:[[NSUserDefaults standardUserDefaults] objectForKey:@"button_right"] forState:UIControlStateNormal];
    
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
