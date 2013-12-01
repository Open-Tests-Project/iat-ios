//
//  XYZInfo.m
//  iat
//
//  Created by simo on 30/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZInfo.h"

@interface XYZInfo ()

// @property(nonatomic, readwrite, weak) IBOutlet UIButton *infoButton;

@property(nonatomic, readwrite, weak) IBOutlet UIWebView *webView;

@end

@implementation XYZInfo

- (id)initWithNibName:(NSString *)nibNameOrNil bundle:(NSBundle *)nibBundleOrNil
{
    self = [super initWithNibName:nibNameOrNil bundle:nibBundleOrNil];
    if (self) {
        // Custom initialization
    }
    return self;
}

- (void)viewDidLoad
{
    [super viewDidLoad];
	// Do any additional setup after loading the view.
    
//    self.title = @"ididsfm";
    
//    self.navigationItem.leftBarButtonItem = [UIBarButtonItem buttonWithType:UIButtonTypeDetailDisclosure];

    
//    self.topItem.prompt = [[NSUserDefaults standardUserDefaults] objectForKey:@"iatType"];
    
//     _infoButton = [UIButton buttonWithType:UIButtonTypeDetailDisclosure];
    
//    self.navigationController.navigationBar
    
    
//    UIBarButtonItem *myBackButton = [[UIBarButtonItem alloc] init];
//    self.navigationItem.backBarButtonItem = myBackButton;
    
    
//    NSString *htmlString = [NSString stringWithContentsOfFile:htmlFile encoding:NSUTF8StringEncoding error:nil];
    
//    NSString *filePath = [[NSBundle mainBundle] pathForResource:@"iat_info__en" ofType:@"html"];
    // Load the file into an NSData object called JSONData
//    NSData *htmlString = [NSData dataWithContentsOfFile:filePath options:NSDataReadingMappedIfSafe error:&error];
    
    
    NSString *preferredLanguage = [[NSLocale preferredLanguages] objectAtIndex:0];
//    NSLog(@"%@", preferredLanguage);
    NSString *htmlFile;
    if ([preferredLanguage  isEqual: @"it"]) {
        htmlFile = [[NSBundle mainBundle] pathForResource:@"info_it" ofType:@"html"];
    }
    else {
        htmlFile = [[NSBundle mainBundle] pathForResource:@"info_en" ofType:@"html"];
    }

    NSString *htmlString = [NSString stringWithContentsOfFile:htmlFile encoding:NSUTF8StringEncoding error:nil];
//    NSLog(@"%@", htmlString);
    [_webView loadHTMLString:htmlString baseURL:nil];
    
//    NSString *httpSource = @"http://www.google.com/";
//    NSURL *fullUrl = [NSURL URLWithString:httpSource];
//    NSURLRequest *httpRequest = [NSURLRequest requestWithURL:fullUrl];
//    [_webView loadRequest:httpRequest];

}

- (void)didReceiveMemoryWarning
{
    [super didReceiveMemoryWarning];
    // Dispose of any resources that can be recreated.
}


@end
