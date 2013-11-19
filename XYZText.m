//
//  XYZText.m
//  iat
//
//  Created by simo on 19/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZText.h"

@implementation XYZText

- (id)init {
    self = [super init];
    
    if (self) {
        // initialize instance variables here
        NSString *preferredLanguage = [[NSLocale preferredLanguages] objectAtIndex:0];
        _langOnTheDevice = preferredLanguage;
        
//        _LangObject = [[NSMutableDictionary alloc] init];
        
        // Retrieve JSON file
        NSString *filePath = [[NSBundle mainBundle] pathForResource:@"lang" ofType:@"json"];
        // Load the file into an NSData object called JSONData
        NSError *error = nil;
        NSData *JSONData = [NSData dataWithContentsOfFile:filePath options:NSDataReadingMappedIfSafe error:&error];
        // Create an Objective-C object from JSON Data
      

        _LangObject = (NSMutableDictionary *)[NSJSONSerialization
                       JSONObjectWithData:JSONData
//                         options:NSJSONReadingAllowFragments
                       // with this options the obejct it will be mutable
                       options:NSJSONReadingMutableContainers
                       error:&error];
        
        
        if (([_langOnTheDevice isEqualToString:@"it"])) {
            _LangObject = _LangObject[@"ITA"][@"IAT_gender_career"];
        }
        else {
            _LangObject = _LangObject[@"ENG"][@"IAT_gender_career"];
        }
        
//        NSLog(@"lang: %@", _LangObject[@"enter_the_name"]);
        
    }
    
    return self;
}



-(void)speak
{
    NSLog(@"my class");
}

@end
