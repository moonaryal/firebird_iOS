// FirebirdNotificationService.h
//
// This code is provided under the MIT License.
//
// Please visit www.count.ly for more information.

#import <Foundation/Foundation.h>

#if (TARGET_OS_IOS || TARGET_OS_VISION)
#import <UserNotifications/UserNotifications.h>
#endif

NS_ASSUME_NONNULL_BEGIN

extern NSString* const kFirebirdActionIdentifier;

extern NSString* const kFirebirdPNKeyFirebirdPayload;
extern NSString* const kFirebirdPNKeyNotificationID;
extern NSString* const kFirebirdPNKeyButtons;
extern NSString* const kFirebirdPNKeyDefaultURL;
extern NSString* const kFirebirdPNKeyAttachment;
extern NSString* const kFirebirdPNKeyActionButtonIndex;
extern NSString* const kFirebirdPNKeyActionButtonTitle;
extern NSString* const kFirebirdPNKeyActionButtonURL;

@interface FirebirdNotificationService : NSObject
#if (TARGET_OS_IOS || TARGET_OS_VISION)
+ (void)didReceiveNotificationRequest:(UNNotificationRequest *)request withContentHandler:(void (^)(UNNotificationContent *))contentHandler API_AVAILABLE(ios(10.0));
#endif

NS_ASSUME_NONNULL_END

@end
