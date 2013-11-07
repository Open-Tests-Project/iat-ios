//
//  XYZViewController.m
//  iat
//
//  Created by simo on 06/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZViewController.h"
#import "XYZiat01_introViewController.h"

// load a javascript VM
#import "JavaScriptCore/JSContext.h"
// #import "JavaScriptCore/JSExport.h"

// going from javascript to objective-c!
#import "JavaScriptCore/JSValue.h"

@interface XYZViewController ()


@property (nonatomic) JSValue* multiply;
@end



@implementation XYZViewController

//@synthesize iat1_intro_left_label;
@synthesize iat1_intro_left_label_text;

- (void)prepareForSegue:(UIStoryboardSegue *)segue sender:(id)sender {
    if ([segue.identifier isEqualToString:@"start_iat1_intro_segue"]) {
        //NSIndexPath *indexPath = [self.tableView indexPathForSelectedRow];
        XYZViewController *destViewController = segue.destinationViewController;
        destViewController.iat1_intro_left_label_text = @"custom!";
    }
}

- (void)viewDidLoad
{
    [super viewDidLoad];
	// Do any additional setup after loading the view, typically from a nib.
    
//    javascript bridge experiment
//    NSString* originalFile = @"/Users/simonesacchi/apps/iat/script.js";
//    JSContext* context = [[JSContext alloc] init];
//    [context evaluateScript:@"console.log(\"Hello JavaScript\")"];
}

- (void)didReceiveMemoryWarning
{
    [super didReceiveMemoryWarning];
    // Dispose of any resources that can be recreated.
}

//- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)interfaceOrientation {
    // Return YES for supported orientations.
  //  return (UIInterfaceOrientationIsLandscape(interfaceOrientation));
    //return NO;
//}

//-(NSUInteger)supportedInterfaceOrientations { return UIInterfaceOrientationMaskLandscape; }

//-(BOOL)shouldAutorotate { return YES; }

@end
