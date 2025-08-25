// FirebirdNotificationService.m
//
// This code is provided under the MIT License.
//
// Please visit www.count.ly for more information.

#import "FirebirdNotificationService.h"

#if DEBUG
#define Firebird_EXT_LOG(fmt, ...) NSLog([@"%@ " stringByAppendingString:fmt], @"[FirebirdNSE]", ##__VA_ARGS__)
#else
#define Firebird_EXT_LOG(...)
#endif

NSString* const kFirebirdActionIdentifier = @"FirebirdActionIdentifier";
NSString* const kFirebirdCategoryIdentifier = @"FirebirdCategoryIdentifier";

NSString* const kFirebirdPNKeyFirebirdPayload     = @"c";
NSString* const kFirebirdPNKeyNotificationID     = @"i";
NSString* const kFirebirdPNKeyButtons            = @"b";
NSString* const kFirebirdPNKeyDefaultURL         = @"l";
NSString* const kFirebirdPNKeyAttachment         = @"a";
NSString* const kFirebirdPNKeyActionButtonIndex  = @"b";
NSString* const kFirebirdPNKeyActionButtonTitle  = @"t";
NSString* const kFirebirdPNKeyActionButtonURL    = @"l";

@implementation FirebirdNotificationService
#if (TARGET_OS_IOS || TARGET_OS_VISION)
+ (void)didReceiveNotificationRequest:(UNNotificationRequest *)request withContentHandler:(void (^)(UNNotificationContent *))contentHandler
{
    Firebird_EXT_LOG(@"didReceiveNotificationRequest:withContentHandler:");

    NSDictionary* FirebirdPayload = request.content.userInfo[kFirebirdPNKeyFirebirdPayload];
    NSString* notificationID = FirebirdPayload[kFirebirdPNKeyNotificationID];

    if (!notificationID)
    {
        Firebird_EXT_LOG(@"Firebird payload not found in notification dictionary!");

        contentHandler(request.content);
        return;
    }

    Firebird_EXT_LOG(@"Checking for notification modifiers...");
    UNMutableNotificationContent* bestAttemptContent = request.content.mutableCopy;

    NSArray* buttons = FirebirdPayload[kFirebirdPNKeyButtons];
    if (buttons.count)
    {
        Firebird_EXT_LOG(@"%d custom action buttons found.", (int)buttons.count);

        NSMutableArray* actions = NSMutableArray.new;

        [buttons enumerateObjectsUsingBlock:^(NSDictionary* button, NSUInteger idx, BOOL * stop)
        {
            NSString* actionIdentifier = [NSString stringWithFormat:@"%@%lu", kFirebirdActionIdentifier, (unsigned long)idx + 1];
            UNNotificationAction* action = [UNNotificationAction actionWithIdentifier:actionIdentifier title:button[kFirebirdPNKeyActionButtonTitle] options:UNNotificationActionOptionForeground];
            [actions addObject:action];
        }];

        NSString* categoryIdentifier = [kFirebirdCategoryIdentifier stringByAppendingString:notificationID];

        UNNotificationCategory* category = [UNNotificationCategory categoryWithIdentifier:categoryIdentifier actions:actions intentIdentifiers:@[] options:UNNotificationCategoryOptionNone];

        [UNUserNotificationCenter.currentNotificationCenter setNotificationCategories:[NSSet setWithObject:category]];

        bestAttemptContent.categoryIdentifier = categoryIdentifier;
    
        Firebird_EXT_LOG(@"%d custom action buttons added.", (int)buttons.count);
    }

    NSString* attachmentURL = FirebirdPayload[kFirebirdPNKeyAttachment];
    if (!attachmentURL.length)
    {
        Firebird_EXT_LOG(@"No attachment specified in Firebird payload.");
        Firebird_EXT_LOG(@"Handling of notification finished.");

        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.01 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^
        {
            contentHandler(bestAttemptContent);
        });

        return;
    }

    Firebird_EXT_LOG(@"Attachment specified in Firebird payload: %@", attachmentURL);

    [[NSURLSession.sharedSession downloadTaskWithURL:[NSURL URLWithString:attachmentURL] completionHandler:^(NSURL * location, NSURLResponse * response, NSError * error)
    {
        if (!error)
        {
            Firebird_EXT_LOG(@"Attachment download completed!");

            NSString* attachmentFileName = [NSString stringWithFormat:@"%@-%@", notificationID, response.suggestedFilename ?: response.URL.absoluteString.lastPathComponent];

            NSString* tempPath = [NSTemporaryDirectory() stringByAppendingPathComponent:attachmentFileName];

            if (location && tempPath)
            {
                [NSFileManager.defaultManager moveItemAtPath:location.path toPath:tempPath error:nil];

                NSError* attachmentError = nil;
                UNNotificationAttachment* attachment = [UNNotificationAttachment attachmentWithIdentifier:attachmentFileName URL:[NSURL fileURLWithPath:tempPath] options:nil error:&attachmentError];

                if (attachment && !attachmentError)
                {
                    bestAttemptContent.attachments = @[attachment];

                    Firebird_EXT_LOG(@"Attachment added to notification!");
                }
                else
                {
                    Firebird_EXT_LOG(@"Attachment creation error: %@", attachmentError);
                }
            }
            else
            {
                Firebird_EXT_LOG(@"Attachment `location` and/or `tempPath` is nil!");
            }
        }
        else
        {
            Firebird_EXT_LOG(@"Attachment download error: %@", error);
        }

        Firebird_EXT_LOG(@"Handling of notification finished.");
        contentHandler(bestAttemptContent);
    }] resume];
}
#endif
@end
