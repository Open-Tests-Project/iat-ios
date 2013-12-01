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
#import "XYZInfo.h"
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

@property (nonatomic, readwrite, weak) IBOutlet UILabel *enterTheName;
@property(nonatomic, readwrite, weak) IBOutlet UIButton *startButton;
@property(nonatomic, readwrite, weak) IBOutlet UITextField *partecipantName;
//@property(nonatomic, readwrite, weak) IBOutlet UINavigationBar *navigationBar;
//@property(nonatomic, readwrite, weak) IBOutlet UIBarButtonItem *infoButton;
//@property(nonatomic, readwrite, weak)IBOutlet UIBarButtonItem *startButton;
//@property (nonatomic) JSValue* multiply;

-(IBAction)startButtonClicked:(id)sender;
-(IBAction)dismissKeyboard:(id)sender;

@end



@implementation XYZViewController

//@synthesize iat1_intro_left_label;
//@synthesize iat1_intro_left_label_text;

-(IBAction)startButtonClicked:(id)sender
{
    XYZiat01_introViewController *iat01Intro = [self.storyboard instantiateViewControllerWithIdentifier:@"iat01Intro"];
    [self.navigationController pushViewController:iat01Intro animated:YES];
    [[NSUserDefaults standardUserDefaults] setObject:_partecipantName.text forKey:@"partecipantName"];
    
//    NSLog(@"OK");
}

-(IBAction)dismissKeyboard:(id)sender
{
    [self.view endEditing:YES];
}

//- (void)prepareForSegue:(UIStoryboardSegue *)segue sender:(id)sender
//{
////    XYZText *Text = [[XYZText alloc] init];
////    [Text initTask];
////    [Text debug];
//    
//    if ([segue.identifier isEqualToString:@"start_iat1_intro_segue"])
//    {
//        //NSIndexPath *indexPath = [self.tableView indexPathForSelectedRow];
//        XYZiat01_introViewController *destViewController = segue.destinationViewController;
//        
//        destViewController.iat1_intro_left_label_text = Text.LangObject[@"iat1_label_left"];
//        destViewController.iat1_intro_right_label_text = Text.LangObject[@"iat1_label_right"];
//        destViewController.intro1Text = Text.LangObject[@"intro1"];
//        destViewController.leftButtonText = Text.LangObject[@"left"];
//        destViewController.rightButtonText = Text.LangObject[@"right"];
//        
//    }
//    
//    [[NSUserDefaults standardUserDefaults] setObject:_partecipantName.text forKey:@"partecipantName"];
//    
////    if ([segue.identifier isEqualToString:@"iat1_intro_iat1_task_segue"])
////    {
////        NSLog(@"ok");
////    }
//    
//}

- (void)viewDidLoad
{
    [super viewDidLoad];
	// Do any additional setup after loading the view, typically from a nib
    
//    _infoButton = [UIButton buttonWithType:UIButtonTypeDetailDisclosure];
    
    
    // metodo piu veloce per inizializzare una classe
    // XYZText *Text = [XYZText new];
    // metodo classico per inizializzare una classe
    Text = [[XYZText alloc] init];
    
    
    // questo funziona
    // Text.LangObject[@"start_button"]=@"sss";
    // anche questo funziona
    // [Text.LangObject setValue:@"simone" forKey:@"start_button"];
    
//    UIColor *myColor = [UIColor colorWithRed:((float)((rgbValue & 0xFF0000) >> 16))/255.0 green:((float)((rgbValue & 0xFF00) >> 8))/255.0 blue:((float)(rgbValue & 0xFF))/255.0 alpha:1.0];

    
    
    
    
//    UIColor * iatColor = [UIColor colorWithRed:62.0f/255.0f green:87.0f/255.0f blue:92.0f/255.0f alpha:1.0f];
//    [self.navigationController.navigationBar setBarTintColor: iatColor];

    
    
    
//    self.navigationController.navigationItem.


    

    
    _enterTheName.text = Text.LangObject[@"enter_the_name"];
    [_startButton setTitle:Text.LangObject[@"start_button"] forState:UIControlStateNormal];
    
//    self.title = @"set programmatically the title";
//    [[UIApplication sharedApplication] setStatusBarStyle:UIStatusBarStyleLightContent];
    
    //+++
    [Text initTask];
    
//    [Text debug];

    self.navigationController.navigationBar.topItem.prompt = [[NSUserDefaults standardUserDefaults] objectForKey:@"iatType"];
    
    
//    _navigationBar.backItem.prompt = @"ddwwf";
}

- (void)didReceiveMemoryWarning
{
    [super didReceiveMemoryWarning];
    // Dispose of any resources that can be recreated.
}

-(UIStatusBarStyle)preferredStatusBarStyle{
    return UIStatusBarStyleLightContent;
}

//-(UIStatusBarStyle)preferredStatusBarStyle
//{
//    return UIStatusBarStyleDefault;
//}

//- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)interfaceOrientation {
    // Return YES for supported orientations.
  //  return (UIInterfaceOrientationIsLandscape(interfaceOrientation));
    //return NO;
//}

//-(NSUInteger)supportedInterfaceOrientations { return UIInterfaceOrientationMaskLandscape; }

//-(BOOL)shouldAutorotate { return YES; }

@end
