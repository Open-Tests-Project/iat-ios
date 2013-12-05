//
//  XYZRunTheTask.m
//  iat
//
//  Created by simo on 23/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZRunTheTask.h"

@interface XYZRunTheTask () {
//    NSMutableArray *times;
}


@end



@implementation XYZRunTheTask

//void ^delayedAction(bool, int, UILabel*, NSArray*) = ^(bool canTapButton, int count, UILabel *stimuliLabel, NSArray *stimuli)
//{
//    [stimuliLabel setHidden:NO];
//    stimuliLabel.text = stimuli[count];
//    NSLog(@"%d", count);
//    
//    canTapButton = YES;
//}

//-(void) ^delayedAction:(bool *)canTapButton
//            usingCount:(int)count
//                label:(UILabel*)stimuliLabel
//              stimuli:(NSArray*)stimuli
////int, UILabel*, NSArray*) = ^(bool canTapButton, int count, UILabel *stimuliLabel, NSArray *stimuli)
//{
//    [stimuliLabel setHidden:NO];
//    stimuliLabel.text = stimuli[count];
//    NSLog(@"%d", count);
//    
//    canTapButton = YES;
//}

NSDate *tempStartTime;
//NSMutableArray *times;


- (id)init {
    self = [super init];
    
    if (self) {
        // initialize instance variables here
        
        _times = [[NSMutableArray alloc] init];
//        [_times addObject:@"ok"];
        
    }
    
    return self;
}

//-(NSMutableArray*)getTimesArray:(NSString *)input
//{
//    return _times;
//}

-(void) invertBool:(bool)input
{
    if (input) {
        input = NO;
    }
    else {
        input = YES;
    }
}

+(void) changeColorToStimuliLabel:(NSArray*)colorStimuliLabelArray onLabel:(UILabel*)stimuliLabel count:(int)count
{
    if ([colorStimuliLabelArray[count] isEqual: @"blackColor"]) {
        stimuliLabel.textColor = [UIColor blackColor];
    }
    else {
        stimuliLabel.textColor = [UIColor greenColor];
    }
    
//    NSLog(@"%@",colorStimuliLabelArray[count]);
    
}



-(int)             run : (bool)canTapButton
                 size  : (int)size
               buttons : (UIButton*)button
               stimuli : (NSArray*)stimuli
        correctAnswers : (NSArray*)correctAnswers
                 count : (int)count
            errorImage : (UIImageView*)errorImage
          stimuliLabel : (UILabel*)stimuliLabel
              nextView : (UIViewController*)nextView
    nextViewIdentifier : (NSString*)nextViewIdentifier
                 delay : (double)delay
         originContext : (UIViewController*)originContext
         measuresTimes : (bool)measuresTimes
       displayViewTime : (NSDate*)displayViewTime
              stopTime : (NSDate*)stopTime
       timesArrayLabel : (NSString*)timesArrayLabel
    changeColorStimuli : (bool)changeColorStimuliLabel
colorStimuliLabelArray : (NSArray*)colorStimuliLabelArray

{
    
//    NSDate *endTime;// = [NSDate date];
//    NSLog(@"%f", [endTime timeIntervalSinceDate:startTime]);
    
    // the first measurement of time is taken from when the view is displayed
    if (count == 0) {
        tempStartTime = displayViewTime;
    }
    
//    _times = [self getTimesArray:@"ok"];
//    measuresTimes = NO;
//    if(measuresTimes) {
//        NSLog(measuresTimes ? @"Yes" : @"No");
//    }
    
//    NSLog(measuresTimes ? @"Yes" : @"No");


    NSLog(@"**************** TAP %d", canTapButton);
    
    if (canTapButton) {
        
        switch (button.tag) {
                // left button
            case 1:
                if([correctAnswers[count] isEqualToString:@"left"]) {
                    
                    // for millisecond:
                    // [stopTime timeIntervalSinceDate:startTime] * 1000
                    [_times addObject:[NSNumber numberWithDouble:[stopTime timeIntervalSinceDate:tempStartTime]*1000]];
                    NSLog(@"time: %f", [stopTime timeIntervalSinceDate:tempStartTime]*1000);
//                    [self->times addObject:@"left"];
                    
                    canTapButton = NO;
                    
                    [errorImage setHidden:YES];
                    [stimuliLabel setHidden:YES];
                    
                    // go to the next view if the task is finish
                    if (count >= size)
                    {
                        
                        if (measuresTimes) {
//                            NSLog(@"ok");
                            [[NSUserDefaults standardUserDefaults] setObject:_times forKey:timesArrayLabel];
                        }
                        
                        // set YES per far iniziare il prossimo task
                        [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"canTapButton"];
                        nextView = [originContext.storyboard instantiateViewControllerWithIdentifier:nextViewIdentifier];
                        [originContext.navigationController pushViewController:nextView animated:YES];
                        return count;
                    }
                    
                    count += 1;
                    
                    dispatch_time_t popTime = dispatch_time(DISPATCH_TIME_NOW, delay * NSEC_PER_SEC);
                    dispatch_after(popTime, dispatch_get_main_queue(), ^(void){
                        
                        // assign the color of the label
                        if(changeColorStimuliLabel) {
                            
                            [XYZRunTheTask changeColorToStimuliLabel:colorStimuliLabelArray onLabel:stimuliLabel count:count];
        
                        }
                        
                        [stimuliLabel setHidden:NO];
                        stimuliLabel.text = stimuli[count];
                        
                        tempStartTime = [NSDate date];
                        
                        NSLog(@"### count: %d", count);
                        
//                        if (canTapButton == NO) {
//                            [self invertBool:canTapButton];
//                        }
                        [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"canTapButton"];
                        
                    });
                    
                }
                
                else {
                    
                    //                NSLog(@"error");
                    [errorImage setHidden:NO];
                    
                }
                
                break;
                
                // right button
            case 2:
                if([correctAnswers[count] isEqualToString:@"right"]) {
                    
                    // for millisecond:
                    // [stopTime timeIntervalSinceDate:startTime] * 1000
                    [_times addObject:[NSNumber numberWithDouble:[stopTime timeIntervalSinceDate:tempStartTime]*1000]];
                    NSLog(@"time: %f", [stopTime timeIntervalSinceDate:tempStartTime]*1000);
                    
                    canTapButton = NO;
                    [errorImage setHidden:YES];
                    [stimuliLabel setHidden:YES];
                    
                    // go to the next view if the task is finish
                    if (count >= size)
                    {
                        
                        if (measuresTimes) {
                            [[NSUserDefaults standardUserDefaults] setObject:_times forKey:timesArrayLabel];
                        }
                        
                        // set YES per far iniziare il prossimo task
                        [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"canTapButton"];
                        nextView = [originContext.storyboard instantiateViewControllerWithIdentifier:nextViewIdentifier];
                        [originContext.navigationController pushViewController:nextView animated:YES];
                        return count;
                    }
                    
                    count += 1;
                    
                    dispatch_time_t popTime = dispatch_time(DISPATCH_TIME_NOW, delay * NSEC_PER_SEC);
                    dispatch_after(popTime, dispatch_get_main_queue(), ^(void) {
                        
                        // assign the color at the stimuli label
                        if(changeColorStimuliLabel) {
                    
                            [XYZRunTheTask changeColorToStimuliLabel:colorStimuliLabelArray onLabel:stimuliLabel count:count];
                            
                        }
                        
                        [stimuliLabel setHidden:NO];
                        stimuliLabel.text = stimuli[count];
                        
                        tempStartTime = [NSDate date];
                        
                        NSLog(@"### count : %d", count);
                        
//                        if (canTapButton == NO) {
//                            [self invertBool:canTapButton];
//                        }
                        [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"canTapButton"];
                        
                        
                    });
                    
                }
                else {
                    
                    //                NSLog(@"error");
                    [errorImage setHidden:NO];
                    
                }
                break;
            default:
                break;
        }
        
        
    } // end if (canTapButton)
    
    NSLog(@"times array len: %lu", (unsigned long)[_times count]);
//    NSLog(@"%@", _times);
    
    [[NSUserDefaults standardUserDefaults] setBool:canTapButton forKey:@"canTapButton"];
    
    return count;
    
}




@end
