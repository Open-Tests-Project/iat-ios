//
//  XYZText.h
//  iat
//
//  Created by simo on 19/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import <Foundation/Foundation.h>


@interface XYZText : NSObject

@property (readonly) NSString *langOnTheDevice;
@property (nonatomic, strong, readwrite) NSMutableDictionary *LangObject;


-(void)speak;
-(void)initTask;
-(void)debug;
-(NSMutableDictionary*)getLangObject;

@end
