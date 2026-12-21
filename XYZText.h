//
//  XYZText.h
//  iat
//
//  Created by simo on 19/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import <Foundation/Foundation.h>

// NSUserDefaults key written by -initTask: +1 or -1, see +dScoreOrientationForShuffledA:...
extern NSString * const XYZDScoreOrientationKey;


@interface XYZText : NSObject

@property (readonly) NSString *langOnTheDevice;
@property (nonatomic, strong, readwrite) NSMutableDictionary *LangObject;


-(void)speak;
-(void)initTask;
-(void)debug;
-(NSMutableDictionary*)getLangObject;

// The sides of Male/Female and Career/Family are shuffled for every session,
// so blocks 3 and 4 pair either Male with Career (and Female with Family) or
// Male with Family (and Female with Career). The raw D-score is positive when
// the block 3/4 pairing was easier. Multiplying it by this orientation makes a
// positive D always mean "Male with Career" (the first label of each original
// list), which is what the result texts describe.
// shuffledA/B are the label lists after shuffling (index 0 is on the left in
// block 3); originalA/B are the lists as written in lang.json.
+(double)dScoreOrientationForShuffledA:(NSArray *)shuffledA
                             originalA:(NSArray *)originalA
                             shuffledB:(NSArray *)shuffledB
                             originalB:(NSArray *)originalB;

@end
