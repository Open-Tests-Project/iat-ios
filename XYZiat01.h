//
//  XYZiat01.h
//  iat
//
//  Created by simo on 06/11/13.
//  Copyright (c) 2013 Simone Sacchi. All rights reserved.
//

#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

@interface XYZiat01 : UIViewController

    @property (weak, nonatomic) IBOutlet UIButton *button_left;
    @property (weak, nonatomic) IBOutlet UIButton *button_right;
    @property(nonatomic,retain)IBOutlet UILabel *stimulus_label;

    -(IBAction)buttonsClicked:(id)sender;

@end
