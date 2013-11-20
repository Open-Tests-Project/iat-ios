//
//  XYZText.m
//  iat
//
//  Created by simo on 19/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZText.h"
#import "NSArray+Shuffle.h"

@interface XYZText ()

-(NSArray*)buildStimuliForTask1_2_5:(NSArray*)input1 secondInput:(NSArray*)input2;
-(NSArray*)buildStimuliForTask3_6:(NSArray*)input1 secondInput:(NSArray*)input2 thirdInput:(NSArray*)input3 fourthInput:(NSArray*)input4;
-(NSArray*)buildStimuliForTask4_7:(NSArray*)input1 secondInput:(NSArray*)input2 thirdInput:(NSArray*)input3 fourthInput:(NSArray*)input4;



@end


@implementation XYZText

-(NSMutableDictionary*)getLangObject
{
    return _LangObject;
}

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

-(void)initTask
{
    // ramdomize Male-Female
    NSArray *labelsTypeA = _LangObject[@"labels_type_A"];
    labelsTypeA = [labelsTypeA shuffledArray];
    // randomize Family-Career
    NSArray *labelsTypeB = _LangObject[@"labels_type_B"];
    labelsTypeB = [labelsTypeB shuffledArray];
    
    // build the label for the 7 sub-task:
    _LangObject[@"iat1_label_left"] = labelsTypeA[0];
    _LangObject[@"iat1_label_right"] = labelsTypeA[1];
    _LangObject[@"iat2_label_left"] = labelsTypeB[0];
    _LangObject[@"iat2_label_right"] = labelsTypeB[1];
    
    _LangObject[@"iat3_and_4_label_left"] = [NSString stringWithFormat:@"%@ %@ %@", _LangObject[@"iat1_label_left"], _LangObject[@"or"], _LangObject[@"iat2_label_left"]];
    _LangObject[@"iat3_and_4_label_right"] = [NSString stringWithFormat:@"%@ %@ %@", _LangObject[@"iat1_label_right"], _LangObject[@"or"], _LangObject[@"iat2_label_right"]];
    
    _LangObject[@"iat5_label_left"] = _LangObject[@"iat1_label_right"];
    _LangObject[@"iat5_label_right"] = _LangObject[@"iat1_label_left"];
    
    _LangObject[@"iat6_and_7_label_left"] = [NSString stringWithFormat:@"%@ %@ %@", _LangObject[@"iat1_label_right"], _LangObject[@"or"], _LangObject[@"iat2_label_left"]];
    _LangObject[@"iat6_and_7_label_right"] = [NSString stringWithFormat:@"%@ %@ %@", _LangObject[@"iat1_label_left"], _LangObject[@"or"], _LangObject[@"iat2_label_right"]];
    
    // build the set of stimuli for the 1 and 2 sub-task
    _LangObject[@"stimuli1"] = [self buildStimuliForTask1_2_5:_LangObject[@"male_category"] secondInput:_LangObject[@"female_category"]];
    // store stimuli1 array
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"stimuli1"] forKey:@"stimuli1"];
    
    _LangObject[@"stimuli2"] = [self buildStimuliForTask1_2_5:_LangObject[@"career_category"] secondInput:_LangObject[@"family_category"]];
    // build the set of stimuli for the 3 sub-task
    _LangObject[@"stimuli3"] = [self buildStimuliForTask3_6:_LangObject[@"male_category"] secondInput:_LangObject[@"female_category"] thirdInput:_LangObject[@"career_category"]  fourthInput:_LangObject[@"family_category"]];
    // build the set of stimuli for the 4 sub-task
    _LangObject[@"stimuli4"] = [self buildStimuliForTask4_7:_LangObject[@"male_category"] secondInput:_LangObject[@"female_category"] thirdInput:_LangObject[@"career_category"]  fourthInput:_LangObject[@"family_category"]];
    // build the set of stimuli for the 5 sub-task
    _LangObject[@"stimuli5"] = [self buildStimuliForTask1_2_5:_LangObject[@"male_category"] secondInput:_LangObject[@"female_category"]];
    // build the set of stimuli for the 6 sub-task
    _LangObject[@"stimuli6"] = [self buildStimuliForTask3_6:_LangObject[@"male_category"] secondInput:_LangObject[@"female_category"] thirdInput:_LangObject[@"career_category"]  fourthInput:_LangObject[@"family_category"]];
    // build the set of stimuli for the 7 sub-task
    _LangObject[@"stimuli7"] = [self buildStimuliForTask4_7:_LangObject[@"male_category"] secondInput:_LangObject[@"female_category"] thirdInput:_LangObject[@"career_category"]  fourthInput:_LangObject[@"family_category"]];
    
}

-(NSArray*)buildStimuliForTask1_2_5:(NSArray*)input1 secondInput:(NSArray*)input2
{
    NSArray *temp1 = [input1 shuffledArray];
    NSArray *temp2 = [input2 shuffledArray];
    
    NSString *stringTemp1_1 = temp1[0];
    NSString *stringTemp1_2 = temp1[1];
    NSString *stringTemp2_1 = temp2[0];
    NSString *stringTemp2_2 = temp2[1];
    
    NSArray *out = @[stringTemp1_1, stringTemp1_2, stringTemp2_1, stringTemp2_2];
    out = [out arrayByAddingObjectsFromArray:temp1];
    out = [out arrayByAddingObjectsFromArray:temp2];
    
    return [out shuffledArray];
}

-(NSArray*)buildStimuliForTask3_6:(NSArray*)input1 secondInput:(NSArray*)input2 thirdInput:(NSArray*)input3 fourthInput:(NSArray*)input4
{
    NSArray *temp1 = [[input1 shuffledArray] subarrayWithRange:NSMakeRange(0, 5)];
    NSArray *temp2 = [[input2 shuffledArray] subarrayWithRange:NSMakeRange(0, 5)];
    NSArray *temp3 = [[input3 shuffledArray] subarrayWithRange:NSMakeRange(0, 5)];
    NSArray *temp4 = [[input4 shuffledArray] subarrayWithRange:NSMakeRange(0, 5)];
    
    NSArray *tempOut1 = [temp1 arrayByAddingObjectsFromArray:temp2];
    NSArray *tempOut2 = [temp3 arrayByAddingObjectsFromArray:temp4];
    
    NSArray *out = [[tempOut1 arrayByAddingObjectsFromArray:tempOut2] shuffledArray];
    
    return [out shuffledArray];
}

-(NSArray*)buildStimuliForTask4_7:(NSArray*)input1 secondInput:(NSArray*)input2 thirdInput:(NSArray*)input3 fourthInput:(NSArray*)input4
{
    NSArray *temp1 = [[self buildStimuliForTask1_2_5:input1 secondInput:input2] shuffledArray];
    NSArray *temp2 = [[self buildStimuliForTask1_2_5:input3 secondInput:input4] shuffledArray];
    
    NSArray *out = [temp1 arrayByAddingObjectsFromArray:temp2];
    
    return [out shuffledArray];
}

-(void)debug
{
    NSLog(@"%@", _LangObject[@"iat1_label_left"]);
    NSLog(@"%@", _LangObject[@"iat1_label_right"]);
    NSLog(@"%@", _LangObject[@"iat2_label_left"]);
    NSLog(@"%@", _LangObject[@"iat2_label_right"]);
    NSLog(@"%@", _LangObject[@"iat3_and_4_label_left"]);
    NSLog(@"%@", _LangObject[@"iat3_and_4_label_right"]);
    NSLog(@"%@", _LangObject[@"iat5_label_left"]);
    NSLog(@"%@", _LangObject[@"iat5_label_right"]);
    NSLog(@"%@", _LangObject[@"iat6_and_7_label_left"]);
    NSLog(@"%@", _LangObject[@"iat6_and_7_label_right"]);
    
    NSLog(@"%@", _LangObject[@"stimuli1"]);
    NSLog(@"count: %lu", (unsigned long)[_LangObject[@"stimuli1"] count]);
    NSLog(@"%@", _LangObject[@"stimuli2"]);
    NSLog(@"count: %lu", (unsigned long)[_LangObject[@"stimuli2"] count]);
    NSLog(@"%@", _LangObject[@"stimuli3"]);
    NSLog(@"count: %lu", (unsigned long)[_LangObject[@"stimuli3"] count]);
    NSLog(@"%@", _LangObject[@"stimuli4"]);
    NSLog(@"count: %lu", (unsigned long)[_LangObject[@"stimuli4"] count]);
    NSLog(@"%@", _LangObject[@"stimuli5"]);
    NSLog(@"count: %lu", (unsigned long)[_LangObject[@"stimuli5"] count]);
    NSLog(@"%@", _LangObject[@"stimuli6"]);
    NSLog(@"count: %lu", (unsigned long)[_LangObject[@"stimuli6"] count]);
    NSLog(@"%@", _LangObject[@"stimuli7"]);
    NSLog(@"count: %lu", (unsigned long)[_LangObject[@"stimuli7"] count]);

}


-(void)speak
{
    NSLog(@"my class");
}

@end
