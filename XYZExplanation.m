//
//  XYZExplanation.m
//  iat
//
//  Created by simo on 25/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZExplanation.h"
#import "XYZWebView.h"

@interface XYZExplanation ()

-(NSArray*)deleteTrialsGreaterThan10000Msec:(NSArray*)timesArray;
-(NSArray*)putAllTrialsTogether:(NSArray*)array01 secondArray:(NSArray*)array02 thirdArray:(NSArray*)array03 fourthArray:(NSArray*)array04;

-(bool)isTheTaskValid:(NSArray*)allTheLatenciesArray;
-(NSArray *)computeDScore;
-(void)test;
-(NSString *)buildFinalExplanation:(NSNumber*)dScore;

// @property(nonatomic, readwrite, weak) IBOutlet UINavigationBar *navigationBarExplanationView;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *partecipantNameLabel;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *nameOfThisPartecipant;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *youDScoreIs;
@property(nonatomic, readwrite, weak)IBOutlet UILabel *dSCoreLabel;

@property(nonatomic, readwrite, weak)IBOutlet UILabel *explanation;

@property(nonatomic, readwrite, weak)IBOutlet XYZWebView *linkTextWebView;
@property (weak, nonatomic) IBOutlet UIScrollView *scrollView;
@property (strong, nonatomic) IBOutlet UIView *contentView;

// helper functions
- (NSNumber *)mediaComputation:(NSArray *)array;
- (NSNumber *)standardDeviationComputation:(NSArray *)array;



@end

@implementation XYZExplanation


- (id)initWithNibName:(NSString *)nibNameOrNil bundle:(NSBundle *)nibBundleOrNil
{
    self = [super initWithNibName:nibNameOrNil bundle:nibBundleOrNil];
    if (self) {
        // Custom initialization

    }
    return self;
}

- (void)viewDidLayoutSubviews
{
    [super viewDidLayoutSubviews];
    [self.scrollView layoutIfNeeded];
    
//    [self.scrollView setShowsVerticalScrollIndicator:YES];
//    self.scrollView.showsVerticalScrollIndicator=YES;

    self.scrollView.contentSize = self.contentView.bounds.size;
    
}

- (void)viewDidLoad
{
    [super viewDidLoad];
    
    self.navigationController.navigationBar.hidden = NO;
    //self.navigationController.navigationBar.topItem.prompt = [[NSUserDefaults standardUserDefaults] objectForKey:@"iatType"];
    
    self.navigationItem.prompt = [[NSUserDefaults standardUserDefaults] objectForKey:@"iatType"];
    self.navigationItem.hidesBackButton = YES;

    
    // _navigationBarExplanationView.topItem.prompt = [[NSUserDefaults standardUserDefaults] objectForKey:@"iatType"];
    
    
    _partecipantNameLabel.text = [[NSUserDefaults standardUserDefaults] objectForKey:@"partecipantNameTitle"];
    
    
    NSString *partecipantName = [[NSUserDefaults standardUserDefaults] objectForKey:@"partecipantName"];
    
    if ([partecipantName  isEqual: @""]) {
        partecipantName = [[NSUserDefaults standardUserDefaults] objectForKey:@"unknown"];
    }
    _nameOfThisPartecipant.text = partecipantName;
    
    
    _youDScoreIs.text = [[NSUserDefaults standardUserDefaults] objectForKey:@"youDScoreIs"];
    
    
//    _youDScoreIs.editable = NO;
//    _youDScoreIs.dataDetectorTypes = UIDataDetectorTypeAll;
    
    NSArray *result = [self computeDScore];
    
    // check is the test i valid
    if ([result[1]  isEqual: @YES]) {
        
        NSNumber *dScore = result[0];
        NSLog(@"d-score: %@", dScore);
//        NSNumberFormatter *formatter = [[NSNumberFormatter alloc] init];
//        [formatter setMaximumFractionDigits:3];
//        _dSCoreLabel.text = [NSString stringWithFormat:@"%@", [formatter stringFromNumber:dScore]];
        _dSCoreLabel.text = [NSString stringWithFormat:@"%.3f", [dScore floatValue]];
        
        
        _explanation.text = [self buildFinalExplanation:dScore];
        
        [_linkTextWebView loadHTMLString:[[NSUserDefaults standardUserDefaults] objectForKey:@"finalLinkText"] baseURL:nil];
        
        
        
        
    }
    // the test is not valid
    else {
        
        [_dSCoreLabel setHidden:YES];
        [_youDScoreIs setHidden:YES];
        _explanation.text = [[NSUserDefaults standardUserDefaults] objectForKey:@"testNotValid"];
        [_linkTextWebView loadHTMLString:[[NSUserDefaults standardUserDefaults] objectForKey:@"finalLinkText"] baseURL:nil];
        
    }
    
    
    [self test];
    
    
    
}

- (void)didReceiveMemoryWarning
{
    [super didReceiveMemoryWarning];
    // Dispose of any resources that can be recreated.
}

-(NSArray*)deleteTrialsGreaterThan10000Msec:(NSArray*)timesArray
{
    NSMutableArray *newArrayWithTrialLowerThan10000 = [[NSMutableArray alloc] init];
    for (NSNumber *time in timesArray) {
        if ([time intValue] <= 10000) {
            [newArrayWithTrialLowerThan10000 addObject:time];
        }
        
    }
    return (NSArray*)newArrayWithTrialLowerThan10000;
}

-(NSArray*)putAllTrialsTogether:(NSArray*)array01 secondArray:(NSArray*)array02 thirdArray:(NSArray*)array03 fourthArray:(NSArray*)array04
{
    NSMutableArray *newArrayWithAllTheTrials = [[NSMutableArray alloc] init];
    [newArrayWithAllTheTrials addObjectsFromArray:array01];
    [newArrayWithAllTheTrials addObjectsFromArray:array02];
    [newArrayWithAllTheTrials addObjectsFromArray:array03];
    [newArrayWithAllTheTrials addObjectsFromArray:array04];

    return (NSArray*)newArrayWithAllTheTrials;
}

// 2 delete task in witch subject have more than 10% trials with latency less than 300 msec
// delete fast subjects..
-(bool)isTheTaskValid:(NSArray*)allTheLatenciesArray
{
    int tenPercent = (int)[allTheLatenciesArray count] / (int)10;
    int lessThan300MsecCounter = 0;
    for (NSNumber *latency in allTheLatenciesArray) {
        if ([latency intValue] < 300) {
            lessThan300MsecCounter += 1;
        }
    }
    NSLog(@"lessThan300MsecCounter %d", lessThan300MsecCounter);
    NSLog(@"tenPercent %d", tenPercent);
    if (lessThan300MsecCounter > tenPercent) {
        // the test is not valid
        return NO;
    }
    else {
        // the test is valid
        return YES;
    }
}

-(NSArray *)computeDScore
{
    
    // retrieve the 4 arrays with the latencies
    NSArray *timesArrayIAT03 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"timesArrayIAT03"];
    NSArray *timesArrayIAT04 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"timesArrayIAT04"];
    NSArray *timesArrayIAT06 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"timesArrayIAT06"];
    NSArray *timesArrayIAT07 = [[NSUserDefaults standardUserDefaults] arrayForKey:@"timesArrayIAT07"];
    
    // 1. delete trials greater than 10000 msec
    timesArrayIAT03 = [self deleteTrialsGreaterThan10000Msec:timesArrayIAT03];
    timesArrayIAT04 = [self deleteTrialsGreaterThan10000Msec:timesArrayIAT04];
    timesArrayIAT06 = [self deleteTrialsGreaterThan10000Msec:timesArrayIAT06];
    timesArrayIAT07 = [self deleteTrialsGreaterThan10000Msec:timesArrayIAT07];
    
    // 1.5 put togheter all the latencies to calculate the average and validate the task
    NSArray *allTheLatenciesArray = [self putAllTrialsTogether:timesArrayIAT03 secondArray:timesArrayIAT04 thirdArray:timesArrayIAT06 fourthArray:timesArrayIAT07];
    
    // 2. delete subjects for whom more than 10% of trials have latency less than 300 msec
    // and validate the test
    if ([self isTheTaskValid:allTheLatenciesArray]) {
        // 3. compute the inclusive standard deviation for all trials in stages 3 and 6
        //    and likewise for all trials in stages 4 and 7
        NSArray *timesArrayIAT3AndIAT6 = [timesArrayIAT03 arrayByAddingObjectsFromArray:timesArrayIAT06];
        NSArray *timesArrayIAT4AndIAT7 = [timesArrayIAT04 arrayByAddingObjectsFromArray:timesArrayIAT07];
        NSNumber *standardDeviationIAT3AndIAT6 = [self standardDeviationComputation:timesArrayIAT3AndIAT6];
        NSNumber *standardDeviationIAT4AndIAT7 = [self standardDeviationComputation:timesArrayIAT4AndIAT7];
        
        NSLog(@"%@", standardDeviationIAT3AndIAT6);
        
        // 4. compute the mean latency for responsed for each stages 3, 4, 6 and 7
        NSNumber *mediaTimesIAT3 = [self mediaComputation:timesArrayIAT03];
        NSNumber *mediaTimesIAT4 = [self mediaComputation:timesArrayIAT04];
        NSNumber *mediaTimesIAT6 = [self mediaComputation:timesArrayIAT06];
        NSNumber *mediaTimesIAT7 = [self mediaComputation:timesArrayIAT07];
        
        // 5. compute the 2 mean differences (MeanStage6 - MeanStage3) and (MeanStage7 - MeanStage4)
        NSNumber *differenceMediaTimesIAT6MinusMediaTimesIAT3 = [NSNumber numberWithFloat:([mediaTimesIAT6 floatValue] - [mediaTimesIAT3 floatValue])];
        NSNumber *differenceMediaTimesIAT7MinusMediaTimesIAT4 = [NSNumber numberWithFloat:([mediaTimesIAT7 floatValue] - [mediaTimesIAT4 floatValue])];
        
        // 6. divide each difference score by its associated inclusive standard deviation
        NSNumber *differenceMediaTimesDividedByStandardDeviationIAT3AndIAT6 = [NSNumber numberWithFloat:([differenceMediaTimesIAT6MinusMediaTimesIAT3 floatValue] / [standardDeviationIAT3AndIAT6 floatValue])];
        NSNumber *differenceMediaTimesDividedByStandardDeviationIAT4AndIAT7 = [NSNumber numberWithFloat:([differenceMediaTimesIAT7MinusMediaTimesIAT4 floatValue] / [standardDeviationIAT4AndIAT7 floatValue])];
        
        // 7. D-score = the equal-weight average of the two resulting ratio
        NSNumber *tempSum = [NSNumber numberWithFloat:([differenceMediaTimesDividedByStandardDeviationIAT3AndIAT6 floatValue] + [differenceMediaTimesDividedByStandardDeviationIAT4AndIAT7 floatValue])];
        NSNumber *dScore = [NSNumber numberWithFloat:([tempSum floatValue] / 2)];
//        NSLog(@"d-score: %@", dScore);
        NSArray *dScoreResult = @[dScore, @YES];
        
        return dScoreResult;
        
    }
    else {
        NSArray *dScoreResult = @[@0, @NO];
        return dScoreResult;
    }
    
}

// helper functions
- (NSNumber *)mediaComputation:(NSArray *)array
{
    double total = 0.0;
    
    for(NSNumber *number in array)
    {
        total += [number doubleValue];
    }
    
    return [NSNumber numberWithDouble:(total / [array count])];
}

- (NSNumber *)standardDeviationComputation:(NSArray *)array
{
//    if(![array count]) return nil;
    
    double mean = [[self mediaComputation:array] doubleValue];
    double sumOfSquaredDifferences = 0.0;
    
    for(NSNumber *number in array)
    {
        double valueOfNumber = [number doubleValue];
        double difference = valueOfNumber - mean;
        sumOfSquaredDifferences += difference * difference;
    }
    
    return [NSNumber numberWithDouble:sqrt(sumOfSquaredDifferences / [array count])];
}

-(void)test
{
    NSArray *input1 = @[@621.4289665222168, @1276.100993156433, @1420.581996440887, @1617.736995220184];
    NSNumber *mediaExptected1 = @1233.9622378349;
    NSNumber *standardDeviationExptected1 = @373.85915859898;
    NSLog(@"expected: %@", mediaExptected1);
    NSLog(@"result:   %@", [self mediaComputation:input1]);
    NSLog(@"expected: %@", standardDeviationExptected1);
    NSLog(@"result:   %@", [self standardDeviationComputation:input1]);
    
    NSNumber *testDScore = @-0.45;
    NSLog(@"%@", [self buildFinalExplanation:testDScore]);
}

-(NSString *)buildFinalExplanation:(NSNumber*)dScore
{
    NSString *finalExplanation;
    if ([dScore doubleValue] >= [@0.65 doubleValue]) {
        finalExplanation = [[NSUserDefaults standardUserDefaults] objectForKey:@"finalText01"];
    }
    else if ([dScore doubleValue] < [@0.65 doubleValue] && [dScore doubleValue] >= [@0.35 doubleValue]) {
        finalExplanation = [[NSUserDefaults standardUserDefaults] objectForKey:@"finalText02"];
    }
    else if ([dScore doubleValue] < [@0.35 doubleValue] && [dScore doubleValue] >= [@0.15 doubleValue]) {
        finalExplanation = [[NSUserDefaults standardUserDefaults] objectForKey:@"finalText03"];
    }
    else if ([dScore doubleValue] < [@0.15 doubleValue] && [dScore doubleValue] >= [@-0.15 doubleValue]) {
        finalExplanation = [[NSUserDefaults standardUserDefaults] objectForKey:@"finalText04"];
    }
    else if ([dScore doubleValue] < [@-0.15 doubleValue] && [dScore doubleValue] >= [@-0.35 doubleValue]) {
        finalExplanation = [[NSUserDefaults standardUserDefaults] objectForKey:@"finalText05"];
    }
    else if ([dScore doubleValue] < [@-0.35 doubleValue] && [dScore doubleValue] >= [@-0.65 doubleValue]) {
        finalExplanation = [[NSUserDefaults standardUserDefaults] objectForKey:@"finalText06"];
        NSLog(@"d-score < -0.35 and d-score >= 0.65");
    }
    else if ([dScore doubleValue] < [@-0.65 doubleValue]) {
        finalExplanation = [[NSUserDefaults standardUserDefaults] objectForKey:@"finalText07"];
    }
    NSLog(@"%@", [[NSUserDefaults standardUserDefaults] objectForKey:@"whichSuggests"]);
    
    return [[[NSUserDefaults standardUserDefaults] objectForKey:@"whichSuggests"] stringByAppendingString:finalExplanation];
}


@end













