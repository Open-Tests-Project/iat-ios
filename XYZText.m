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
-(NSArray*)buildStimuliForTask3_6:(NSArray*)input1 secondInput:(NSArray*)input2 thirdInput:(NSArray*)input3 fourthInput:(NSArray*)input4 labelForColorStimuliLabelArray:(NSString*)labelForColorStimuliLabelArray;
-(NSArray*)buildStimuliForTask4_7:(NSArray*)input1 secondInput:(NSArray*)input2 thirdInput:(NSArray*)input3 fourthInput:(NSArray*)input4 labelForColorStimuliLabelArray:(NSString*)labelForColorStimuliLabelArray;



@end


NSString * const XYZDScoreOrientationKey = @"dScoreOrientation";

@implementation XYZText

+(double)dScoreOrientationForShuffledA:(NSArray *)shuffledA
                             originalA:(NSArray *)originalA
                             shuffledB:(NSArray *)shuffledB
                             originalB:(NSArray *)originalB
{
    BOOL referenceTargetOnLeft = [shuffledA[0] isEqual:originalA[0]];
    BOOL referenceAttributeOnLeft = [shuffledB[0] isEqual:originalB[0]];
    return (referenceTargetOnLeft == referenceAttributeOnLeft) ? 1.0 : -1.0;
}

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
        
        
        if (([_langOnTheDevice hasPrefix:@"it"])) {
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
    
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"title"]forKey:@"iatType"];
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"partecipant_name_title"]forKey:@"partecipantNameTitle"];
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"your_d_score_is"]forKey:@"youDScoreIs"];
    
    // store the final explanations
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"which_suggests"]forKey:@"whichSuggests"];
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"final_text_01"]forKey:@"finalText01"];
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"final_text_02"]forKey:@"finalText02"];
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"final_text_03"]forKey:@"finalText03"];
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"final_text_04"]forKey:@"finalText04"];
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"final_text_05"]forKey:@"finalText05"];
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"final_text_06"]forKey:@"finalText06"];
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"final_text_07"]forKey:@"finalText07"];
    
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"link_text"]forKey:@"finalLinkText"];
    
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"test_not_valid"]forKey:@"testNotValid"];
    
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"unknown"]forKey:@"unknown"];
    
    // set YES per far iniziare il prossimo task
    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"canTapButton"];
    
    // ramdomize Male-Female
    NSArray *labelsTypeA = _LangObject[@"labels_type_A"];
    labelsTypeA = [labelsTypeA shuffledArray];
    // randomize Family-Career
    NSArray *labelsTypeB = _LangObject[@"labels_type_B"];
    labelsTypeB = [labelsTypeB shuffledArray];

    // remember which pairing blocks 3 and 4 use, so the result can be read
    // in the direction the result texts describe (Male with Career)
    double orientation = [XYZText dScoreOrientationForShuffledA:labelsTypeA
                                                      originalA:_LangObject[@"labels_type_A"]
                                                      shuffledB:labelsTypeB
                                                      originalB:_LangObject[@"labels_type_B"]];
    [[NSUserDefaults standardUserDefaults] setDouble:orientation forKey:XYZDScoreOrientationKey];
    
    // store the 2 labels for the 2 buttons (left/right)
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"left"]forKey:@"button_left"];
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"right"]forKey:@"button_right"];
    // store the label for the Continue button
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"continue_button"]forKey:@"continue_button"];
    
// +++ INTRO TEXT +++
// save the intro texts for the last 6 task
// (the first intro text is passing via segue)
    // IAT-2 intro
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"intro1"]forKey:@"intro1"];
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"intro2"]forKey:@"intro2"];
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"intro3"]forKey:@"intro3"];
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"intro4"]forKey:@"intro4"];
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"intro5"]forKey:@"intro5"];
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"intro6"]forKey:@"intro6"];
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"intro7"]forKey:@"intro7"];
//    NSLog(@"%@",_LangObject[@"intro2"]);

// +++ LABELS +++
// ### build the labels for iat1
    _LangObject[@"iat1_label_left"] = labelsTypeA[0];
    _LangObject[@"iat1_label_right"] = labelsTypeA[1];
    // store the 2 labels for iat1
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"iat1_label_left"]forKey:@"iat1_label_left"];
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"iat1_label_right"]forKey:@"iat1_label_right"];

// ### build the labels for iat2
    _LangObject[@"iat2_label_left"] = labelsTypeB[0];
    _LangObject[@"iat2_label_right"] = labelsTypeB[1];
    // store the 2 labels for iat2
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"iat2_label_left"]forKey:@"iat2_label_left"];
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"iat2_label_right"]forKey:@"iat2_label_right"];

// ### build the labels for iat3 and iat4
    _LangObject[@"iat3_and_4_label_left"] = [NSString stringWithFormat:@"%@ %@ %@", _LangObject[@"iat1_label_left"], _LangObject[@"or"], _LangObject[@"iat2_label_left"]];
    
    _LangObject[@"iat3_and_4_label_right"] = [NSString stringWithFormat:@"%@ %@ %@", _LangObject[@"iat1_label_right"], _LangObject[@"or"], _LangObject[@"iat2_label_right"]];
    // store the 2 labels for iat3 and iat4
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"iat3_and_4_label_left"]forKey:@"iat3_and_4_label_left"];
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"iat3_and_4_label_right"]forKey:@"iat3_and_4_label_right"];
 
// ### build the labels for iat5
    _LangObject[@"iat5_label_left"] = _LangObject[@"iat1_label_right"];
    _LangObject[@"iat5_label_right"] = _LangObject[@"iat1_label_left"];
    // store the 2 labels for iat5
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"iat5_label_left"]forKey:@"iat5_label_left"];
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"iat5_label_right"]forKey:@"iat5_label_right"];

// ### build the 2 labels for iat6 and iat7
    _LangObject[@"iat6_and_7_label_left"] = [NSString stringWithFormat:@"%@ %@ %@", _LangObject[@"iat1_label_right"], _LangObject[@"or"], _LangObject[@"iat2_label_left"]];
    _LangObject[@"iat6_and_7_label_right"] = [NSString stringWithFormat:@"%@ %@ %@", _LangObject[@"iat1_label_left"], _LangObject[@"or"], _LangObject[@"iat2_label_right"]];
    // store the 2 labels for iat6 and iat7
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"iat6_and_7_label_left"]forKey:@"iat6_and_7_label_left"];
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"iat6_and_7_label_right"]forKey:@"iat6_and_7_label_right"];
   
 
// +++ STIMULI +++
// ### build the set of stimuli for the 1 sub-task
    _LangObject[@"stimuli1"] = [self buildStimuliForTask1_2_5:_LangObject[@"male_category"] secondInput:_LangObject[@"female_category"]];
    // store stimuli1 array
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"stimuli1"] forKey:@"stimuli1"];
    
    // IAT-1 create the array that store the correct answer (left or right)
    NSArray *correctAnswerIat1 = [self buildCorrectAnswerArray:_LangObject[@"stimuli1"] firstStimuliOnTheLeft:_LangObject[[self buildCategoryKeyName:_LangObject[@"iat1_label_left"]]]secondStimuliOnTheLeft:nil];
    // store correctAnswerIat1 array
    [[NSUserDefaults standardUserDefaults] setObject:correctAnswerIat1 forKey:@"correctAnswerIat1"];
    

// ### build the set of stimuli for the 2 sub-task
    _LangObject[@"stimuli2"] = [self buildStimuliForTask1_2_5:_LangObject[@"career_category"] secondInput:_LangObject[@"family_category"]];
    // store stimuli2 array
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"stimuli2"] forKey:@"stimuli2"];
    
    // IAT-2 create the array that store the correct answer (left or right)
    NSArray *correctAnswerIat2 = [self buildCorrectAnswerArray:_LangObject[@"stimuli2"] firstStimuliOnTheLeft:_LangObject[[self buildCategoryKeyName:_LangObject[@"iat2_label_left"]]]secondStimuliOnTheLeft:nil];
    // store correctAnswerIat2 array
    [[NSUserDefaults standardUserDefaults] setObject:correctAnswerIat2 forKey:@"correctAnswerIat2"];
    
    
// ### build the set of stimuli for the 3 sub-task
    _LangObject[@"stimuli3"] = [self buildStimuliForTask3_6:_LangObject[@"male_category"] secondInput:_LangObject[@"female_category"] thirdInput:_LangObject[@"career_category"]  fourthInput:_LangObject[@"family_category"] labelForColorStimuliLabelArray:@"colorStimuliLabelIAT3"];
    // store stimuli3 array
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"stimuli3"] forKey:@"stimuli3"];
    
    // IAT-3 create the array that store the correct answer (left or right)
    NSArray *labelsArray = [self buildCategoryKeyNames:_LangObject[@"iat3_and_4_label_left"]];
//    NSLog(@"%@", labelsArray);
    NSArray *correctAnswerIat3 = [self buildCorrectAnswerArray:_LangObject[@"stimuli3"] firstStimuliOnTheLeft:_LangObject[labelsArray[0]] secondStimuliOnTheLeft:_LangObject[labelsArray[1]]];
    // store correctAnswerIat3 array
    [[NSUserDefaults standardUserDefaults] setObject:correctAnswerIat3 forKey:@"correctAnswerIat3"];
    
    
// ### build the set of stimuli for the 4 sub-task
    _LangObject[@"stimuli4"] = [self buildStimuliForTask4_7:_LangObject[@"male_category"] secondInput:_LangObject[@"female_category"] thirdInput:_LangObject[@"career_category"]  fourthInput:_LangObject[@"family_category"] labelForColorStimuliLabelArray:@"colorStimuliLabelIAT4"];
    // store stimuli4 array
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"stimuli4"] forKey:@"stimuli4"];
    
    // IAT-4 create the array that store the correct answer (left or right)
    // labelsArray are the same for iat 3 and 4
    // labelsArray = [self buildCategoryKeyNames:_LangObject[@"iat3_and_4_label_left"]];
    NSArray *correctAnswerIat4 = [self buildCorrectAnswerArray:_LangObject[@"stimuli4"]firstStimuliOnTheLeft:_LangObject[labelsArray[0]]secondStimuliOnTheLeft:_LangObject[labelsArray[1]]];
    // store correctAnswerIat4 array
    [[NSUserDefaults standardUserDefaults] setObject:correctAnswerIat4 forKey:@"correctAnswerIat4"];
//    NSLog(@"%@", correctAnswerIat4);
    
    
// ### build the set of stimuli for the 5 sub-task
    _LangObject[@"stimuli5"] = [self buildStimuliForTask1_2_5:_LangObject[@"male_category"] secondInput:_LangObject[@"female_category"]];
    // store stimuli5 array
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"stimuli5"] forKey:@"stimuli5"];
    
    // IAT-5 create the array that store the correct answer (left or right)
    NSArray *correctAnswerIat5 = [self buildCorrectAnswerArray:_LangObject[@"stimuli5"] firstStimuliOnTheLeft:_LangObject[[self buildCategoryKeyName:_LangObject[@"iat5_label_left"]]]secondStimuliOnTheLeft:nil];
    // store correctAnswerIat5 array
    [[NSUserDefaults standardUserDefaults] setObject:correctAnswerIat5 forKey:@"correctAnswerIat5"];
    
    
// ### build the set of stimuli for the 6 sub-task
    _LangObject[@"stimuli6"] = [self buildStimuliForTask3_6:_LangObject[@"male_category"] secondInput:_LangObject[@"female_category"] thirdInput:_LangObject[@"career_category"]  fourthInput:_LangObject[@"family_category"] labelForColorStimuliLabelArray:@"colorStimuliLabelIAT6"];
    // store stimuli6 array
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"stimuli6"] forKey:@"stimuli6"];
    
    // IAT-6 create the array that store the correct answer (left or right)
    labelsArray = [self buildCategoryKeyNames:_LangObject[@"iat6_and_7_label_left"]];
    NSArray *correctAnswerIat6 = [self buildCorrectAnswerArray:_LangObject[@"stimuli6"]firstStimuliOnTheLeft:_LangObject[labelsArray[0]]secondStimuliOnTheLeft:_LangObject[labelsArray[1]]];
    // store correctAnswerIat6 array
    [[NSUserDefaults standardUserDefaults] setObject:correctAnswerIat6 forKey:@"correctAnswerIat6"];
    

// ### build the set of stimuli for the 7 sub-task
    _LangObject[@"stimuli7"] = [self buildStimuliForTask4_7:_LangObject[@"male_category"] secondInput:_LangObject[@"female_category"] thirdInput:_LangObject[@"career_category"]  fourthInput:_LangObject[@"family_category"] labelForColorStimuliLabelArray:@"colorStimuliLabelIAT7"];
    // store stimuli7 array
    [[NSUserDefaults standardUserDefaults] setObject:_LangObject[@"stimuli7"] forKey:@"stimuli7"];

    // IAT-7 create the array that store the correct answer (left or right)
//    labelsArray = [self buildCategoryKeyNames:_LangObject[@"iat6_and_7_label_left"]];
    NSArray *correctAnswerIat7 = [self buildCorrectAnswerArray:_LangObject[@"stimuli7"]firstStimuliOnTheLeft:_LangObject[labelsArray[0]]secondStimuliOnTheLeft:_LangObject[labelsArray[1]]];
    // store correctAnswerIat7 array
    [[NSUserDefaults standardUserDefaults] setObject:correctAnswerIat7 forKey:@"correctAnswerIat7"];
    
}


-(NSArray*)buildCategoryKeyNames:(NSString*)labelNames
{
//    labelsName: the compound label: Male or Family
//    return an array of 2 strings: ["male", "family"]
//    used to retrieve the catagory of stimuli:
//    "family_category" : [
//                         "Home",
//                         "Parents",
//                         "Children",
//                         "Family",
//                         "Cousin",
//                         "Marriage",
//                         "Wedding",
//                         "Relatives"
//                         ]
//    return [[labelNames lowercaseString] stringByAppendingString:@"_category"];
//    NSLog(@"%@",labelNames);
    NSArray *temp = [[labelNames lowercaseString] componentsSeparatedByString:[NSString stringWithFormat:@"%@%@%@", @" ", _LangObject[@"or"], @" "]];
    
    NSArray *out = [NSArray arrayWithObjects:[self buildCategoryKeyName:temp[0]], [self buildCategoryKeyName:temp[1]], nil];
    
    return out;
}

-(NSString*)translateLabel:(NSString*)labelName
{
    if ([_langOnTheDevice hasPrefix:@"it"]) {
        if ([labelName  isEqual: @"maschi"]) {
            return @"male";
        }
        else if ([labelName  isEqual: @"femmine"]) {
            return @"female";
        }
        else if ([labelName  isEqual: @"lavoro"]) {
            return @"career";
        }
        else {
            return @"family";
        }
    }
    else {
        return labelName;
    }

}

-(NSString*)buildCategoryKeyName:(NSString*)labelName
{
//    labelName = [self translateLabel:labelName];
//    NSLog(labelName);
    return [[self translateLabel:[labelName lowercaseString]] stringByAppendingString:@"_category"];
}

-(NSArray*)buildCorrectAnswerArray:(NSArray*)stimuliArray firstStimuliOnTheLeft:(NSArray*)firstStimuliOnTheLeft secondStimuliOnTheLeft:(NSArray*)secondStimuliOnTheLeft
{
    NSArray *stimuliOnTheLeft = [firstStimuliOnTheLeft arrayByAddingObjectsFromArray:secondStimuliOnTheLeft];
    NSMutableArray *correctAnswers = [[NSMutableArray alloc] init];
    
//    NSLog(@"%@", stimuliOnTheLeft);

    for (NSString *stimulo in stimuliArray) {
//        NSLog(@"%@", stimulo);
//        NSLog(@"%d", [stimuliOnTheLeft containsObject:stimulo]);
//        NSLog(@"*****");
        if ([stimuliOnTheLeft containsObject:stimulo]) {
            [correctAnswers addObject:@"left"];
        }
        else {
            [correctAnswers addObject:@"right"];
        }
        
        //        NSLog(@"stimulo: %@", stimulo);
    }
    return (NSArray*)correctAnswers;
}

-(NSArray*)buildStimuliForTask1_2_5:(NSArray*)input1 secondInput:(NSArray*)input2
{
    NSArray *temp1 = [input1 shuffledArray];
    NSArray *temp2 = [input2 shuffledArray];
    
    // the first 4 stimuli
    NSString *stringTemp1_1 = temp1[0];
    NSString *stringTemp1_2 = temp1[1];
    NSString *stringTemp2_1 = temp2[0];
    NSString *stringTemp2_2 = temp2[1];
    
//    NSArray *arrayTemp1_1 = @[temp1[0]];
//    NSArray *arrayTemp1_2 = @[temp1[1]];
//    NSArray *arrayTemp2_1 = @[temp2[0]];
//    NSArray *arrayTemp2_2 = @[temp2[1]];
    
    // put the first 4 stimuli in the array
    NSArray *out = @[stringTemp1_1, stringTemp1_2, stringTemp2_1, stringTemp2_2];
    
    // put the other 16 stimuli in the array
    out = [out arrayByAddingObjectsFromArray:temp1];
    out = [out arrayByAddingObjectsFromArray:temp2];
    
    return [out shuffledArray];
}


-(NSArray*)buildStimuliForTask3_6:(NSArray*)input1 secondInput:(NSArray*)input2 thirdInput:(NSArray*)input3 fourthInput:(NSArray*)input4 labelForColorStimuliLabelArray:(NSString*)labelForColorStimuliLabelArray
{
    NSArray *temp1 = [[input1 shuffledArray] subarrayWithRange:NSMakeRange(0, 5)];
    NSArray *temp2 = [[input2 shuffledArray] subarrayWithRange:NSMakeRange(0, 5)];
    NSArray *temp3 = [[input3 shuffledArray] subarrayWithRange:NSMakeRange(0, 5)];
    NSArray *temp4 = [[input4 shuffledArray] subarrayWithRange:NSMakeRange(0, 5)];
    
    NSArray *tempOut1 = [temp1 arrayByAddingObjectsFromArray:temp2];
    NSArray *tempOut2 = [temp3 arrayByAddingObjectsFromArray:temp4];
    
    NSArray *out = [[tempOut1 arrayByAddingObjectsFromArray:tempOut2] shuffledArray];
    
    out = [out shuffledArray];
    
    // store array of color of the stimulus lable
    NSMutableArray *colorStimuliLabelIAT = [[NSMutableArray alloc] init];
    for (NSString *stimulo in out) {
        if ([input1 containsObject:stimulo] || [input2 containsObject:stimulo]) {
            [colorStimuliLabelIAT addObject:@"blackColor"];
        }
        else {
            [colorStimuliLabelIAT addObject:@"greenColor"];
        }
    }
    [[NSUserDefaults standardUserDefaults] setObject:colorStimuliLabelIAT forKey:labelForColorStimuliLabelArray];
    
    return out;
}

-(NSArray*)buildStimuliForTask4_7:(NSArray*)input1 secondInput:(NSArray*)input2 thirdInput:(NSArray*)input3 fourthInput:(NSArray*)input4 labelForColorStimuliLabelArray:(NSString*)labelForColorStimuliLabelArray
{
    NSArray *temp1 = [[self buildStimuliForTask1_2_5:input1 secondInput:input2] shuffledArray];
    NSArray *temp2 = [[self buildStimuliForTask1_2_5:input3 secondInput:input4] shuffledArray];
    
    NSArray *out = [temp1 arrayByAddingObjectsFromArray:temp2];
    
    out = [out shuffledArray];
    
    // store array of color of the stimulus lable
    NSMutableArray *colorStimuliLabelIAT = [[NSMutableArray alloc] init];
    for (NSString *stimulo in out) {
        if ([input1 containsObject:stimulo] || [input2 containsObject:stimulo]) {
            [colorStimuliLabelIAT addObject:@"blackColor"];
        }
        else {
            [colorStimuliLabelIAT addObject:@"greenColor"];
        }
    }
    [[NSUserDefaults standardUserDefaults] setObject:colorStimuliLabelIAT forKey:labelForColorStimuliLabelArray];
    
    return out;
}

-(void)debug
{
//    NSLog(@"%@", _LangObject[@"iat1_label_left"]);
//    NSLog(@"%@", _LangObject[@"iat1_label_right"]);
//    NSLog(@"%@", _LangObject[@"iat2_label_left"]);
//    NSLog(@"%@", _LangObject[@"iat2_label_right"]);
//    NSLog(@"%@", _LangObject[@"iat3_and_4_label_left"]);
//    NSLog(@"%@", _LangObject[@"iat3_and_4_label_right"]);
//    NSLog(@"%@", _LangObject[@"iat5_label_left"]);
//    NSLog(@"%@", _LangObject[@"iat5_label_right"]);
//    NSLog(@"%@", _LangObject[@"iat6_and_7_label_left"]);
//    NSLog(@"%@", _LangObject[@"iat6_and_7_label_right"]);
    
    NSLog(@"%@", _LangObject[@"stimuli1"]);
    NSLog(@"count: %lu", (unsigned long)[_LangObject[@"stimuli1"] count]);
//    NSLog(@"%@", _LangObject[@"stimuli2"]);
//    NSLog(@"count: %lu", (unsigned long)[_LangObject[@"stimuli2"] count]);
//    NSLog(@"%@", _LangObject[@"stimuli3"]);
//    NSLog(@"count: %lu", (unsigned long)[_LangObject[@"stimuli3"] count]);
//    NSLog(@"%@", _LangObject[@"stimuli4"]);
//    NSLog(@"count: %lu", (unsigned long)[_LangObject[@"stimuli4"] count]);
//    NSLog(@"%@", _LangObject[@"stimuli5"]);
//    NSLog(@"count: %lu", (unsigned long)[_LangObject[@"stimuli5"] count]);
//    NSLog(@"%@", _LangObject[@"stimuli6"]);
//    NSLog(@"count: %lu", (unsigned long)[_LangObject[@"stimuli6"] count]);
//    NSLog(@"%@", _LangObject[@"stimuli7"]);
//    NSLog(@"count: %lu", (unsigned long)[_LangObject[@"stimuli7"] count]);

}


-(void)speak
{
    NSLog(@"my class");
}

@end
