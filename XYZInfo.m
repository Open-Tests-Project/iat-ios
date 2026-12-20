//
//  XYZInfo.m
//  iat
//
//  Created by simo on 30/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import "XYZInfo.h"
#import "XYZWebView.h"

@interface XYZInfo ()

// @property(nonatomic, readwrite, weak) IBOutlet UIButton *infoButton;

-(IBAction) showEula:(id)sender;

@property(nonatomic, readwrite, weak) IBOutlet XYZWebView *webView;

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

-(IBAction) showEula:(id)sender {
    // allocate the memory
    
    NSString *eula = @"THE SOFTWARE IS PROVIDED \"AS IS\", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.";
    
    UIAlertController *message = [UIAlertController alertControllerWithTitle:@"EULA"
                                                                     message:eula
                                                              preferredStyle:UIAlertControllerStyleAlert];
    [message addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:message animated:YES completion:nil];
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
    if ([preferredLanguage hasPrefix:@"it"]) {
        htmlFile = [[NSBundle mainBundle] pathForResource:@"info_it" ofType:@"html"];
    }
    else {
        htmlFile = [[NSBundle mainBundle] pathForResource:@"info_en" ofType:@"html"];
    }

    NSString *htmlString = [NSString stringWithContentsOfFile:htmlFile encoding:NSUTF8StringEncoding error:nil];
//    NSLog(@"%@", htmlString);
    [_webView loadHTMLString:htmlString baseURL:nil];
    

}

- (void)didReceiveMemoryWarning
{
    [super didReceiveMemoryWarning];
    // Dispose of any resources that can be recreated.
}


@end
