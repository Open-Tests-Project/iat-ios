//
//  iatTests.m
//  iatTests
//
//  Unit tests for the IAT scoring (D-score) used on the results screen.
//  Expected values were computed independently (Python statistics module,
//  population standard deviation), following Greenwald, Nosek & Banaji (2003).
//

#import <XCTest/XCTest.h>
#import "../XYZExplanationWebView.h"

// Private scoring methods of XYZExplanationWebView, exposed for testing.
@interface XYZExplanationWebView (Testing)
- (NSArray *)computeDScore;
- (NSNumber *)mediaComputation:(NSArray *)array;
- (NSNumber *)standardDeviationComputation:(NSArray *)array;
- (NSArray *)deleteTrialsGreaterThan10000Msec:(NSArray *)timesArray;
@end

@interface iatTests : XCTestCase
@property (nonatomic, strong) XYZExplanationWebView *scorer;
@property (nonatomic, strong) NSDictionary *savedDefaults;
@end

static NSArray<NSString *> *TimeKeys(void)
{
    return @[@"timesArrayIAT03", @"timesArrayIAT04", @"timesArrayIAT06", @"timesArrayIAT07"];
}

static NSArray *Repeat(NSArray *values, NSUInteger times)
{
    NSMutableArray *out = [NSMutableArray array];
    for (NSUInteger i = 0; i < times; i++) {
        [out addObjectsFromArray:values];
    }
    return out;
}

@implementation iatTests

- (void)setUp
{
    [super setUp];
    self.scorer = [[XYZExplanationWebView alloc] init];

    // Keep whatever the host app stored so the tests don't leave traces.
    NSMutableDictionary *saved = [NSMutableDictionary dictionary];
    for (NSString *key in TimeKeys()) {
        id value = [[NSUserDefaults standardUserDefaults] objectForKey:key];
        if (value) saved[key] = value;
    }
    self.savedDefaults = saved;
}

- (void)tearDown
{
    for (NSString *key in TimeKeys()) {
        [[NSUserDefaults standardUserDefaults] setObject:self.savedDefaults[key] forKey:key];
    }
    [super tearDown];
}

- (void)storeBlock3:(NSArray *)b3 block4:(NSArray *)b4 block6:(NSArray *)b6 block7:(NSArray *)b7
{
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setObject:b3 forKey:@"timesArrayIAT03"];
    [defaults setObject:b4 forKey:@"timesArrayIAT04"];
    [defaults setObject:b6 forKey:@"timesArrayIAT06"];
    [defaults setObject:b7 forKey:@"timesArrayIAT07"];
}

- (void)testMeanAndPopulationStandardDeviation
{
    NSArray *values = @[@621.4289665222168, @1276.100993156433, @1420.581996440887, @1617.736995220184];
    XCTAssertEqualWithAccuracy([[self.scorer mediaComputation:values] doubleValue], 1233.9622378349302, 1e-9);
    XCTAssertEqualWithAccuracy([[self.scorer standardDeviationComputation:values] doubleValue], 373.8591585989822, 1e-9);
}

- (void)testDScoreForSlowerIncompatibleBlocks
{
    [self storeBlock3:Repeat(@[@600, @650, @700, @750, @800], 4)
               block4:Repeat(@[@620, @680, @720, @760, @820], 4)
               block6:Repeat(@[@800, @850, @900, @1000, @1100], 4)
               block7:Repeat(@[@780, @880, @940, @990, @1150], 4)];

    NSArray *result = [self.scorer computeDScore];

    XCTAssertEqualObjects(result[1], @YES, @"test should be valid");
    // The app computes the final steps in float precision.
    XCTAssertEqualWithAccuracy([result[0] doubleValue], 1.5377639463069668, 1e-5);
}

- (void)testIdenticalBlocksGiveZero
{
    NSArray *block = Repeat(@[@600, @700, @800, @900], 5);
    [self storeBlock3:block block4:block block6:block block7:block];

    NSArray *result = [self.scorer computeDScore];

    XCTAssertEqualObjects(result[1], @YES);
    XCTAssertEqualWithAccuracy([result[0] doubleValue], 0.0, 1e-9);
}

- (void)testTooManyFastResponsesMakeTheTestInvalid
{
    // 2 of 20 trials per block under 300 ms = 10%: still valid; one more makes it invalid.
    NSArray *valid = [Repeat(@[@700], 18) arrayByAddingObjectsFromArray:@[@200, @250]];
    [self storeBlock3:valid block4:valid block6:valid block7:valid];
    XCTAssertEqualObjects([self.scorer computeDScore][1], @YES);

    NSArray *invalid = [Repeat(@[@700], 17) arrayByAddingObjectsFromArray:@[@200, @250, @280]];
    [self storeBlock3:invalid block4:invalid block6:invalid block7:invalid];
    NSArray *result = [self.scorer computeDScore];
    XCTAssertEqualObjects(result[1], @NO);
}

- (void)testTrialsOver10SecondsAreDropped
{
    NSArray *kept = [self.scorer deleteTrialsGreaterThan10000Msec:@[@500, @10000, @10001, @25000]];
    XCTAssertEqualObjects(kept, (@[@500, @10000]));
}

@end
