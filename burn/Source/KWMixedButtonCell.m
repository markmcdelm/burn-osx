//
//  KWMixedButtonCell.m
//  Burn
//
//  Created by Maarten Foukhar on 06/05/2022.
//

#import "KWMixedButtonCell.h"

@implementation KWMixedButtonCell

- (NSInteger)nextState
{
    return [self state] == NSOnState ? NSOffState : NSOnState;
}

@end
