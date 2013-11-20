//
//  XYZViewController.m
//  iat
//
//  Created by simo on 06/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZViewController.h"
// +++ questo forse serve
#import "XYZiat01_introViewController.h"
//#import "XYZiat01.h"
#import "XYZText.h"


@interface XYZViewController() {
    XYZText *Text;
}
//@property (nonatomic, readwrite, weak) IBOutlet UILabel *startButton;

@property(strong, nonatomic) NSString *iat1_intro_left_label_text;
@property(strong, nonatomic) NSString *iat1_intro_right_label_text;
@property(strong, nonatomic) NSString *intro1Text;
@property(strong, nonatomic) NSString *leftButtonText;
@property(strong, nonatomic) NSString *rightButtonText;

@property(strong, nonatomic)NSArray *passingStimuli1;

//@property (nonatomic, readwrite, weak) IBOutlet UILabel *iat1_intro_left_label;

@property(nonatomic, readwrite, weak)IBOutlet UIButton *startButton;
//@property(nonatomic, readwrite, weak)IBOutlet UIBarButtonItem *startButton;
//@property (nonatomic) JSValue* multiply;

@end



@implementation XYZViewController

//@synthesize iat1_intro_left_label;
//@synthesize iat1_intro_left_label_text;

- (void)prepareForSegue:(UIStoryboardSegue *)segue sender:(id)sender
{
//    XYZText *Text = [[XYZText alloc] init];
//    [Text initTask];
//    [Text debug];
    
    if ([segue.identifier isEqualToString:@"start_iat1_intro_segue"])
    {
        //NSIndexPath *indexPath = [self.tableView indexPathForSelectedRow];
        XYZiat01_introViewController *destViewController = segue.destinationViewController;
        
        destViewController.iat1_intro_left_label_text = Text.LangObject[@"iat1_label_left"];
        destViewController.iat1_intro_right_label_text = Text.LangObject[@"iat1_label_right"];
        destViewController.intro1Text = Text.LangObject[@"intro1"];
        destViewController.leftButtonText = Text.LangObject[@"left"];
        destViewController.rightButtonText = Text.LangObject[@"right"];
        
    }
    
//    if ([segue.identifier isEqualToString:@"iat1_intro_iat1_task_segue"])
//    {
//        NSLog(@"ok");
//    }
    
}

- (void)viewDidLoad
{
    [super viewDidLoad];
	// Do any additional setup after loading the view, typically from a nib
    
    // metodo piu veloce per inizializzare una classe
    // XYZText *Text = [XYZText new];
    // metodo classico per inizializzare una classe
    Text = [[XYZText alloc] init];
    
    
    // questo funziona
    // Text.LangObject[@"start_button"]=@"sss";
    // anche questo funziona
    // [Text.LangObject setValue:@"simone" forKey:@"start_button"];
    
    [_startButton setTitle:Text.LangObject[@"start_button"] forState:UIControlStateNormal];
    
    
    //+++
    [Text initTask];
    
//    [Text debug];
    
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
