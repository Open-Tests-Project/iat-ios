//
//  XYZWebView.h
//  iat
//
//  WKWebView replacement for the deprecated UIWebView. Pages are loaded
//  in-place; links the user taps (http/https/mailto) open in the system
//  browser or mail app instead of navigating inside the app.
//

#import <UIKit/UIKit.h>
#import <WebKit/WebKit.h>

@interface XYZWebView : WKWebView <WKNavigationDelegate>
@end
