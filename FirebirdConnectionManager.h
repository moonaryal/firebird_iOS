// FirebirdConnectionManager.h
//
// This code is provided under the MIT License.
//
// Please visit www.count.ly for more information.

#import <Foundation/Foundation.h>
#import "Resettable.h"

extern NSString* const kFirebirdQSKeyAppKey;
extern NSString* const kFirebirdQSKeyDeviceID;
extern NSString* const kFirebirdQSKeyDeviceIDType;
extern NSString* const kFirebirdQSKeySDKVersion;
extern NSString* const kFirebirdQSKeySDKName;
extern NSString* const kFirebirdQSKeyMethod;
extern NSString* const kFirebirdQSKeyMetrics;

extern NSString* const kFirebirdEndpointI;
extern NSString* const kFirebirdEndpointO;
extern NSString* const kFirebirdEndpointSDK;
extern NSString* const kFirebirdEndpointFeedback;
extern NSString* const kFirebirdEndpointWidget;
extern NSString* const kFirebirdEndpointSurveys;
extern NSString* const kFirebirdRCKeyKeys;
extern NSString* const kFirebirdQSKeyTimestamp;

extern const NSInteger kFirebirdGETRequestMaxLength;

@interface FirebirdConnectionManager : NSObject <NSURLSessionDelegate, Resettable>

@property (nonatomic) NSString* appKey;
@property (nonatomic) NSString* host;
@property (nonatomic) NSURLSessionTask* connection;
@property (nonatomic) NSArray* pinnedCertificates;
@property (nonatomic) NSString* secretSalt;
@property (nonatomic) BOOL alwaysUsePOST;
@property (nonatomic) NSURLSessionConfiguration* URLSessionConfiguration;

@property (nonatomic) BOOL isTerminating;

+ (instancetype)sharedInstance;

- (void)beginSession;
- (void)updateSession;
- (void)endSession;

- (void)sendEventsWithSaveIfNeeded;
- (void)sendEvents;
- (void)attemptToSendStoredRequests;
- (void)sendPushToken:(NSString *)token;
- (void)sendLocationInfo;
- (void)sendUserDetails:(NSString *)userDetails;
- (void)sendCrashReport:(NSString *)report immediately:(BOOL)immediately;
- (void)sendOldDeviceID:(NSString *)oldDeviceID;
- (void)sendAttribution;
- (void)sendDirectAttributionWithCampaignID:(NSString *)campaignID andCampaignUserID:(NSString *)campaignUserID;
- (void)sendAttributionData:(NSString *)attributionData;
- (void)sendIndirectAttribution:(NSDictionary *)attribution;
- (void)sendConsents:(NSString *)consents;
- (void)sendPerformanceMonitoringTrace:(NSString *)trace;

- (void)sendEnrollABRequestForKeys:(NSArray*)keys;
- (void)sendExitABRequestForKeys:(NSArray*)keys;

- (void)addDirectRequest:(NSDictionary<NSString *, NSString *> *)requestParameters;

- (void)proceedOnQueue;

- (NSString *)queryEssentials;
- (NSString *)appendChecksum:(NSString *)queryString;

- (BOOL)isSessionStarted;

@end
