//
//  XYZiat01.m
//  iat
//
//  Created by simo on 06/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZiat01.h"
#import "XYZiat02_intro.h"
#import "XYZRunTheTask.h"
//#import "XYZViewController.h"
//#import "XYZiat01_introViewController.h"
//#import "XYZText.h"

@interface XYZiat01 () {
    NSArray *stimuli1;
    NSArray *correctAnswerIAt1;
//    XYZRunTheTask *runObj;
}

@property(nonatomic, readwrite, weak)IBOutlet UIButton *leftButton;
@property(nonatomic, readwrite, weak)IBOutlet UIButton *rightButton;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *stimuliLabel;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat1LabelLeft;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *iat1LabelRight;

@property (weak, nonatomic) IBOutlet UIImageView *errorImage;

-(IBAction)buttonsClicked:(id)sender;

@end


@implementation XYZiat01

//NSDate *startTime;

int count = 0;
double delayInSeconds = 0.25;
NSDate *startTimeIAT01;
XYZRunTheTask *runTheTask;
bool canTapButton = YES;
bool measuresTimesIAT01 = NO;
bool changeStimuliLabelIAT01 = NO;


// :(NSInteger)buttonIndex

-(IBAction)buttonsClicked:(id)sender {
    
    
    // 2 ways to retrieve the label of the button
    // sender è un puntatore all'oggetto
    // che ha fatto la chiamata
    // il bottone premuto   
    UIButton *buttonIAT01 = (UIButton *)sender;
    
    // NSString *buttonTitle = button.currentTitle;
    // NSLog(@"Button title: %@", buttonTitleShort);
    
    // NSString *buttonTitleShort = [[sender titleLabel] text];
    // NSLog(@"Button title: %@", buttonTitle);
    
    // NSLog(@"Button tag: %ld", (long)button.tag);
    
    
    
//    NSArray *correctAnswerIAt1 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"correctAnswerIat1"];
    
    
//    if (count >= 19) {
//        XYZiat02_intro *iat2Intro = [self.storyboard instantiateViewControllerWithIdentifier:@"iat2Intro"];
//        [self.navigationController pushViewController:iat2Intro animated:YES];
//        return;
//    }
    
    XYZiat02_intro *iat2Intro;
    
    NSDate *stopTimeIAT01 = [NSDate date];
    
//    NSLog(canTapButton ? @"Yes" : @"No");
//    NSLog(measuresTimesIAT01 ? @"Yes" : @"No");
    
    count = [runTheTask    run : canTapButton
                          size : 1 // default 19
                       buttons : buttonIAT01
                       stimuli : stimuli1
                correctAnswers : correctAnswerIAt1
                         count : count
                    errorImage : _errorImage
                  stimuliLabel : _stimuliLabel
                      nextView : iat2Intro
            nextViewIdentifier : @"iat2Intro"
                         delay : delayInSeconds
                 originContext : self
                 measuresTimes : measuresTimesIAT01
               displayViewTime : (NSDate*)startTimeIAT01
                      stopTime : (NSDate*)stopTimeIAT01
               timesArrayLabel : @""
            changeColorStimuli : changeStimuliLabelIAT01
        colorStimuliLabelArray : nil];
    
    
    
//    if (canTapButton) {
//    
//    switch (button.tag) {
//        // left button
//        case 1:
//            if([correctAnswerIAt1[count] isEqualToString:@"left"]) {
//                
//                canTapButton = NO;
//                [_errorImage setHidden:YES];
//                [_stimuliLabel setHidden:YES];
//                
//                // go to the next view if the task is finish
//                // +++ poi metti >= 19
//                if (count >= size)
//                {
//                    XYZiat02_intro *iat2Intro = [self.storyboard instantiateViewControllerWithIdentifier:@"iat2Intro"];
//                    [self.navigationController pushViewController:iat2Intro animated:YES];
//                    return;
//                }
//                
//                count += 1;
//                
//                dispatch_time_t popTime = dispatch_time(DISPATCH_TIME_NOW, delayInSeconds * NSEC_PER_SEC);
//                dispatch_after(popTime, dispatch_get_main_queue(), ^(void){
//                    
//                    [_stimuliLabel setHidden:NO];
//                    _stimuliLabel.text = stimuli1[count];
//                    NSLog(@"%d", count);
//                    
//                    canTapButton = YES;
//                    
//                });
//                
//            }
//            
//            else {
//                
////                NSLog(@"error");
//                [_errorImage setHidden:NO];
//
//            }
//            
//            break;
//        // right button
//        case 2:
//            if([correctAnswerIAt1[count] isEqualToString:@"right"]) {
//                
//                canTapButton = NO;
//                [_errorImage setHidden:YES];
//                [_stimuliLabel setHidden:YES];
//                
//                // go to the next view if the task is finish
//                if (count >= size)
//                {
//                    XYZiat02_intro *iat2Intro = [self.storyboard instantiateViewControllerWithIdentifier:@"iat2Intro"];
//                    [self.navigationController pushViewController:iat2Intro animated:YES];
//                    return;
//                }
//                
//                count += 1;
//                
//                dispatch_time_t popTime = dispatch_time(DISPATCH_TIME_NOW, delayInSeconds * NSEC_PER_SEC);
//                dispatch_after(popTime, dispatch_get_main_queue(), ^(void) {
//                    
//                    [_stimuliLabel setHidden:NO];
//                    _stimuliLabel.text = stimuli1[count];
//                    NSLog(@"%d", count);
//                    
//                    canTapButton = YES;
//                    
//                });
//
//            }
//            else {
//                
////                NSLog(@"error");
//                [_errorImage setHidden:NO];
//
//            }
//            break;
//        default:
//            break;
//    }
//        
//    } // end if (canTapButton)
    
}

//-(void)changeView
//{
//    if (count >= 1)
//    {
//        XYZiat02_intro *iat2Intro = [self.storyboard instantiateViewControllerWithIdentifier:@"iat2Intro"];
//        [self.navigationController pushViewController:iat2Intro animated:YES];
//        return;
//    }
//}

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
    
//    NSLog(@"now");
    
//    rounded buttons
//    _leftButton.layer.borderWidth=1.0f;
//    // #34AADC
//    _leftButton.layer.borderColor = [UIColor blueColor].CGColor;
//    // button_left.layer.borderWidth = 1.0;
//    _leftButton.layer.cornerRadius = 10;
    
//    runObj = [[XYZRunTheTask alloc] init];
    
    runTheTask = [[XYZRunTheTask alloc] init];
    
    correctAnswerIAt1 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"correctAnswerIat1"];

    
    [_leftButton setTitle:[[NSUserDefaults standardUserDefaults] stringForKey:@"button_left"] forState:UIControlStateNormal];
    [_rightButton setTitle:[[NSUserDefaults standardUserDefaults] stringForKey:@"button_right"] forState:UIControlStateNormal];
    _iat1LabelLeft.text = [[NSUserDefaults standardUserDefaults] stringForKey:@"iat1_label_left"];
    _iat1LabelRight.text = [[NSUserDefaults standardUserDefaults] stringForKey:@"iat1_label_right"];
    
    stimuli1 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"stimuli1"];
    _stimuliLabel.text = stimuli1[count];
    
//    NSArray *prova = @[[UIColor greenColor]];
//    _stimuliLabel.textColor = prova[0];
    
//    NSLog(@"%@", stimuli1);
    
    

    startTimeIAT01 = [NSDate date];

    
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
