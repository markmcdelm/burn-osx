/* KWAudioInspector */

#import <Cocoa/Cocoa.h>

@interface KWAudioInspector : NSObject
{
    //Interface outlets
    IBOutlet NSTextField *invalidLabel;
    IBOutlet NSView *myView;
    IBOutlet NSImageView *iconView;
    IBOutlet NSTextField *nameField;
    IBOutlet NSTextField *timeField;
    IBOutlet NSTextField *isrcField;
    IBOutlet NSButton *mcnButton;
    
    //Variables
    NSTableView *currentTableView;
    NSArray *tagMappings;
}

- (void)updateView:(id)object;
- (id)getObjectForKey:(NSString *)key inObject:(id)object atIndexes:(NSArray *)indexes multipleValues:(BOOL *)multipleValues;
- (IBAction)optionsChanged:(id)sender;
- (IBAction)ISRCChanged:(id)sender;
- (IBAction)toggleMCN:(id)sender;
- (BOOL)isValidISRC:(NSString*)isrc;
- (NSString *)ISRCStringFromString:(NSString *)string;
- (id)myView;

@end
