//
//  XYZRunTheTask.m
//  iat
//
//  Created by simo on 23/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZRunTheTask.h"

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

+(void) invertBool:(bool)input
{
    if (input) {
        input = NO;
    }
    else {
        input = YES;
    }
}

+(int)         run : (bool*)canTapButton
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


{
    
    if (canTapButton) {
        
        switch (button.tag) {
                // left button
            case 1:
                if([correctAnswers[count] isEqualToString:@"left"]) {
                    
                    canTapButton = NO;
                    [errorImage setHidden:YES];
                    [stimuliLabel setHidden:YES];
                    
                    // go to the next view if the task is finish
                    if (count >= size)
                    {
                        nextView = [originContext.storyboard instantiateViewControllerWithIdentifier:nextViewIdentifier];
                        [originContext.navigationController pushViewController:nextView animated:YES];
                        return count;
                    }
                    
                    count += 1;
                    
                    dispatch_time_t popTime = dispatch_time(DISPATCH_TIME_NOW, delay * NSEC_PER_SEC);
                    dispatch_after(popTime, dispatch_get_main_queue(), ^(void){
                        
                        
                        [stimuliLabel setHidden:NO];
                        stimuliLabel.text = stimuli[count];
                        NSLog(@"%d", count);
                        
                        //                        __block Person *aPerson = nil;
                        //                        canTapButton = YES;
                        if (!canTapButton) {
                            [self invertBool:canTapButton];
                        }
                        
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
                    
                    canTapButton = NO;
                    [errorImage setHidden:YES];
                    [stimuliLabel setHidden:YES];
                    
                    // go to the next view if the task is finish
                    if (count >= 19)
                    {
                        nextView = [originContext.storyboard instantiateViewControllerWithIdentifier:nextViewIdentifier];
                        [originContext.navigationController pushViewController:nextView animated:YES];
                        return count;
                    }
                    
                    count += 1;
                    
                    dispatch_time_t popTime = dispatch_time(DISPATCH_TIME_NOW, delay * NSEC_PER_SEC);
                    dispatch_after(popTime, dispatch_get_main_queue(), ^(void) {
                        
//                        (bool *) =^(bool *canTapButton)
                        
                        [stimuliLabel setHidden:NO];
                        stimuliLabel.text = stimuli[count];
                        NSLog(@"%d", count);
                        
//                        __block Person *aPerson = nil;
//                        canTapButton = YES;
                        if (!canTapButton) {
                            [self invertBool:canTapButton];
                        }
                        
                        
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
    
    return count;
    
}




@end
