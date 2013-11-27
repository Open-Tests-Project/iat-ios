//
//  XYZRunTheTask.h
//  iat
//
//  Created by simo on 23/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import <Foundation/Foundation.h>

@interface XYZRunTheTask : NSObject

@property (nonatomic, strong, readwrite) NSMutableArray *times;

-(void) invertBool:(bool)input;

//-(void) delayedAction:(bool*)canTapButton
//           usingCount:(int)count
//                label:(UILabel*)stimuliLabel
//              stimuli:(NSArray*)stimuli;

+(void) changeColorToStimuliLabel:(NSArray*)colorStimuliLabelArray onLabel:(UILabel*)stimuliLabel count:(int)count;



-(int)             run : (bool)canTapButton
                  size : (int)size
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
colorStimuliLabelArray : (NSArray*)colorStimuliLabelArray;

//-(NSMutableArray*)getTimesArray:(NSString *)input;

@end
