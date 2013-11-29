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

@property (nonatomic, readwrite, weak) IBOutlet UILabel *enterTheName;
@property(nonatomic, readwrite, weak) IBOutlet UIButton *startButton;
@property(nonatomic, readwrite, weak) IBOutlet UITextField *partecipantName;
@property(nonatomic, readwrite, weak) IBOutlet UINavigationBar *navigationBar;
//@property(nonatomic, readwrite, weak)IBOutlet UIBarButtonItem *startButton;
//@property (nonatomic) JSValue* multiply;

-(IBAction)dismissKeyboard:(id)sender;

@end



@implementation XYZViewController

//@synthesize iat1_intro_left_label;
//@synthesize iat1_intro_left_label_text;

-(IBAction)dismissKeyboard:(id)sender
{
    [self.view endEditing:YES];
}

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
    
    [[NSUserDefaults standardUserDefaults] setObject:_partecipantName.text forKey:@"partecipantName"];
    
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
    
//    [[UINavigationBar appearance] setBarTintColor:[UIColor yellowColor]];
    

    
    _enterTheName.text = Text.LangObject[@"enter_the_name"];
    [_startButton setTitle:Text.LangObject[@"start_button"] forState:UIControlStateNormal];
//    self.title = @"set programmatically the title";
    _navigationBar.topItem.prompt = @"eerrh";
//    [[UIApplication sharedApplication] setStatusBarStyle:UIStatusBarStyleLightContent];
    
    //+++
    [Text initTask];
    
//    [Text debug];

    _navigationBar.topItem.prompt = [[NSUserDefaults standardUserDefaults] objectForKey:@"iatType"];
}

- (void)didReceiveMemoryWarning
{
    [super didReceiveMemoryWarning];
    // Dispose of any resources that can be recreated.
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
