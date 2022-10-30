#import "KWAudioInspector.h"
#import "KWCommonMethods.h"
#import "KWAudioController.h"

@implementation KWAudioInspector

#if MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_4
- (instancetype)init
{
    if (self = [super init])
    {
	    tagMappings = [[NSArray alloc] initWithObjects:    //CD-Text
	    	    	    	    	    	    	    DRCDTextTitleKey,    	    //1
	    	    	    	    	    	    	    DRCDTextPerformerKey,	    //2
	    	    	    	    	    	    	    DRCDTextComposerKey,	    //3
	    	    	    	    	    	    	    DRCDTextSongwriterKey,	    //4
	    	    	    	    	    	    	    DRCDTextArrangerKey,	    //5
	    	    	    	    	    	    	    DRCDTextSpecialMessageKey,  //6
	    	    	    	    	    	    	    DRCDTextClosedKey,    	    //7
	    	    	    	    	    	    	    //DRTrack
	    	    	    	    	    	    	    DRPreGapLengthKey,    	    //8
	    	    	    	    	    	    	    DRAudioPreEmphasisKey,	    //9
	    	    	    	    	    	    	    DRTrackISRCKey,	    	    //10
                                                        nil];
                                                        // TODO: only supported by certain burners and players and the implementation was incomplete, figure out what to do :)
//	    	    	    	    	    	    	    DRIndexPointsKey
    }

    return self;
}

#endif

- (void)updateView:(id)object
{
    #if MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_4
    currentTableView = object;
    KWAudioController *controller = (KWAudioController *)[currentTableView delegate];
    NSArray *tableData = [controller myDataSource];
    NSArray *currentObjects = [KWCommonMethods allSelectedItemsInTableView:currentTableView fromArray:tableData];

    if ([currentObjects count] == 1)
    {
	    NSDictionary *currentObject = [currentObjects objectAtIndex:0];
    
	    [iconView setImage:[currentObject objectForKey:@"Icon"]];
	    [nameField setStringValue:[currentObject objectForKey:@"Name"]];
	    [timeField setStringValue:[currentObject objectForKey:@"Size"]];
    }
    else
    {
	    [iconView setImage:[NSImage imageNamed:@"Multiple"]];
	    [nameField setStringValue:@"Multiple Selection"];
	    [timeField setStringValue:[NSString stringWithFormat:NSLocalizedString(@"%ld files", nil),[currentObjects count]]];
    }
    
    NSEnumerator *iter = [[myView subviews] objectEnumerator];
    NSArray *selectedRows = [KWCommonMethods selectedRowsAtRowIndexes:[currentTableView selectedRowIndexes]];
    DRCDTextBlock *currentCDTextBlock = [controller myTextBlock];
    NSMutableArray *currentTracks = [controller myTracks];
    id control;
    
    while ((control = [iter nextObject]) != NULL)
    {
	    NSInteger index = [control tag] - 1;
	    id property;
        BOOL multipleValues;
	    
	    if (index > -1 && index < 12)
	    {    
    	    id currentKey = [tagMappings objectAtIndex:index];
    	    
	    	    if (index < 7)
	    	    {
    	    	    property = [self getObjectForKey:currentKey inObject:currentCDTextBlock atIndexes:selectedRows multipleValues:&multipleValues];

    	    	    if ([currentKey isEqualTo:DRCDTextMCNISRCKey])
	    	    	    property = [NSNumber numberWithBool:(property != nil)];
	    	    }
	    	    else
	    	    {
    	    	    property = [self getObjectForKey:currentKey inObject:currentTracks atIndexes:selectedRows multipleValues:&multipleValues];
	    	    
    	    	    if ([currentKey isEqualTo:DRPreGapLengthKey])
                    {
	    	    	    property = [NSString stringWithFormat:@"%ld",(long)[property floatValue] / 75];
                    }
                    else if ([currentKey isEqualTo:DRIndexPointsKey])
                    {
                        property = [NSNumber numberWithBool:(property != nil)];
                    }
	    	    }
	    	    
    	    if (property)
    	    {
                if ([[control formatter] isKindOfClass:[NSNumberFormatter class]])
                {
                    [control setDoubleValue:[property doubleValue]];
                }
                else
                {
                    [control setObjectValue:property];
                }
    	    }
    	    else if ([control isKindOfClass:[NSTextField class]])
            {
                [control setPlaceholderString:multipleValues ? @"-" : @""];
                [control setObjectValue:@""];
            }
            else if ([control isKindOfClass:[NSButton class]])
            {
                if (multipleValues)
                {
                    [control setState:NSMixedState];
                }
                else
                {
                    [control setObjectValue:nil];
                }
            }
	    	    
	    	    
    	    property = nil;
	    }
    }
    [self updateMCNAndISRC];
    #endif
}

- (void)updateMCNAndISRC
{
    KWAudioController *controller = (KWAudioController *)[currentTableView delegate];
    NSMutableArray *currentTracks = [controller myTracks];
    __block NSInteger mcnState = -2;
    __block BOOL canToggleMCN = YES;
    [[currentTableView selectedRowIndexes] enumerateIndexesUsingBlock:^(NSUInteger index, BOOL * _Nonnull stop) {
        DRTrack *track = currentTracks[index];
        NSString *mcnString = [track properties][DRCDTextMCNISRCKey];
        if (mcnState != NSMixedState)
        {
            if (mcnString == nil)
            {
                mcnState = mcnState == NSOnState ? NSMixedState : NSOffState;
            }
            else if (mcnString != nil)
            {
                mcnState = mcnState == NSOffState ? NSMixedState : NSOnState;
            }
        }
        
        NSString *isrcString = [track properties][DRTrackISRCKey];
        if (isrcString == nil)
        {
            canToggleMCN = NO;
        }
    }];
    [mcnButton setState:mcnState];
    
    NSString *isrc = [isrcField stringValue];
    [mcnButton setEnabled:canToggleMCN];
    [invalidLabel setHidden:isrc == nil || [isrc isEqualToString:@""] || [self isValidISRC:[isrcField stringValue]]];
}

- (id)getObjectForKey:(NSString *)key inObject:(id)object atIndexes:(NSArray *)indexes multipleValues:(BOOL *)multipleValues
{
    #if MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_4
    id baseValue;
    BOOL cdText = [object isKindOfClass:[DRCDTextBlock class]];

    if (cdText)
    {
	    baseValue = [(DRCDTextBlock *)object objectForKey:key ofTrack:[[indexes objectAtIndex:0] intValue] + 1];
    }
    else
    {
	    DRTrack *firstSelectedTrack = [object objectAtIndex:[[indexes firstObject] intValue]];
	    NSDictionary *trackProperties = [firstSelectedTrack properties];
	    baseValue = [trackProperties objectForKey:key];
    }


    if ([indexes count] == 1)
    {
        *multipleValues = NO;
	    return baseValue;
    }
    else
    {
	    for (NSInteger i = 0; i < [indexes count]; i ++)
	    {
            NSInteger index = [[indexes objectAtIndex:i] integerValue];
    	    id currentValue;
	    	    
    	    if (cdText)
    	    {
	    	    currentValue = [object objectForKey:key ofTrack:index + 1];
    	    }
    	    else
    	    {
	    	    DRTrack *selectedTrack = [object objectAtIndex:index];
	    	    NSDictionary *trackProperties = [selectedTrack properties];
	    	    currentValue = [trackProperties objectForKey:key];
    	    }

	    
    	    if (!(baseValue == currentValue || [baseValue isEqualTo:currentValue]))
    	    {
                *multipleValues = YES;
	    	    return nil;
    	    }
	    }
    }

    *multipleValues = NO;
    return baseValue;
    #else
    *multipleValues = NO;
    return nil;
    #endif
}

- (IBAction)optionsChanged:(id)sender
{
    #if MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_4
    NSInteger index = [sender tag] - 1;
    NSString *currentKey = [tagMappings objectAtIndex:index];
    KWAudioController *controller = (KWAudioController *)[currentTableView delegate];
    NSArray *selectedRows = [KWCommonMethods selectedRowsAtRowIndexes:[currentTableView selectedRowIndexes]];
    
    if (index < 7)
    {
	    DRCDTextBlock *currentCDTextBlock = [controller myTextBlock];
	    NSMutableArray *currentTracks = [controller myTracks];
	    
	    for (NSInteger i = 0; i < [selectedRows count]; i ++)
	    {
            NSInteger index = [[selectedRows objectAtIndex:i] integerValue];
    	    id value;
    	    
	    	    if ([currentKey isEqualTo:DRCDTextMCNISRCKey])
	    	    {
    	    	    DRTrack *currentTrack = [currentTracks objectAtIndex:index];
    	    	    NSDictionary *trackProperties = [currentTrack properties];
    	    	    value = [trackProperties objectForKey:DRTrackISRCKey];
	    	    }
	    	    else 
	    	    {
    	    	    value = [sender objectValue];
	    	    }

	    	    if (value)
    	    	    [currentCDTextBlock setObject:value forKey:currentKey ofTrack:index + 1];
	    }
    }
    else
    {
	    NSMutableArray *currentTracks = [controller myTracks];
	    
	    for (NSInteger i = 0; i < [selectedRows count]; i ++)
	    {
            NSInteger index = [[selectedRows objectAtIndex:i] integerValue];
    	    id value;
    	    
    	    if ([currentKey isEqualTo:DRPreGapLengthKey])
    	    {
	    	    unsigned preGapLengthInFrames = (unsigned)([[sender objectValue] floatValue] * 75.0);
	    	    value = [NSNumber numberWithUnsignedInt:preGapLengthInFrames];
    	    }
    	    else if ([currentKey isEqualTo:DRIndexPointsKey])
    	    {
	    	    value = [NSMutableArray arrayWithCapacity:98];
    	    }
    	    else
    	    {
	    	    value = [sender objectValue];
    	    }
	    
    	    if (value)
    	    {
	    	    DRTrack *currentTrack = [currentTracks objectAtIndex:index];
	    	    NSMutableDictionary *trackProperties = [NSMutableDictionary dictionaryWithDictionary:[currentTrack properties]];
	    	    [trackProperties setObject:value forKey:currentKey];
                
                if ([currentKey isEqualTo:@"DRTrackISRCKey"] && [mcnButton state] == NSOnState)
                {
                    [trackProperties setObject:value forKey:DRCDTextMCNISRCKey];
                }
          
	    	    [currentTrack setProperties:trackProperties];
    	    }
	    }
    }
    #endif
}

- (IBAction)ISRCChanged:(id)sender
{
    #if MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_4
    NSString *improvedString = [[[sender objectValue] uppercaseString] stringByReplacingOccurrencesOfString:@"-" withString:@""];
    BOOL isValidValue = [self isValidISRC:improvedString];

    if (isValidValue)
    {
	    NSString *newFormatedISRC = [self ISRCStringFromString:improvedString];
	    [sender setObjectValue:newFormatedISRC];
	    
	    [self optionsChanged:sender];
    }

    [self updateMCNAndISRC];
    #endif
}

- (IBAction)toggleMCN:(id)sender
{
    [self ISRCChanged:isrcField];
}

- (BOOL)isValidISRC:(NSString *)isrc
{
    // Get the string as ASCII, and make sure it's 12 bytes long.
    NSData *data = [isrc dataUsingEncoding:NSASCIIStringEncoding];
    if (data == nil)
	    return NO;
    
    // Check the length.
    NSInteger length = [data length];
    if (length > 12)
	    return NO;
    if (length != 12)
	    return NO;
    
    // Make sure the characters are within the right ranges.
    const char *byte = (char*)[data bytes];
    unsigned i;
    for (i=0; i<length; ++i)
    {
	    char    c = byte[i];
	    BOOL    alpha = (c >= 'A' && c <= 'Z');
	    BOOL    num = (c >= '0' && c <= '9');
	    if (i<2) {    	    // first two chars are A-Z
    	    if (!alpha) return NO;
	    } else if (i<5) {    // next three chars are 0-9 A-Z
    	    if (!alpha && !num) return NO;
	    } else    {    	    // remaining chars are 0-9
    	    if (!num) return NO;
	    }
    }
    
    // Looks valid.
    return YES;
}

- (NSString *)ISRCStringFromString:(NSString *)string
{
    // Convert the ISRC into the appropriate format:
    //    an NSData containing 12 bytes.
    NSData *data = [string dataUsingEncoding:NSASCIIStringEncoding];
	    
    if ([data length] == 12)
	    return string;

    char cstr[16];
    char *ip = (char*)[data bytes];
    snprintf(cstr,sizeof(cstr),"%.2s-%.3s-%.2s-%.5s",&ip[0],&ip[2],&ip[5],&ip[7]);
    cstr[15] = 0;
	    	    
    return [NSString stringWithUTF8String:cstr];
}

- (id)myView
{
    return myView;
}

@end
