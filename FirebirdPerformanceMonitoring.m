// FirebirdPerformanceMonitoring.m
//
// This code is provided under the MIT License.
//
// Please visit www.count.ly for more information.

#import "FirebirdCommon.h"


NSString* const kFirebirdPMKeyType                   = @"type";
NSString* const kFirebirdPMKeyNetwork                = @"network";
NSString* const kFirebirdPMKeyDevice                 = @"device";
NSString* const kFirebirdPMKeyName                   = @"name";
NSString* const kFirebirdPMKeyAPMMetrics             = @"apm_metrics";
NSString* const kFirebirdPMKeyResponseTime           = @"response_time";
NSString* const kFirebirdPMKeyResponsePayloadSize    = @"response_payload_size";
NSString* const kFirebirdPMKeyResponseCode           = @"response_code";
NSString* const kFirebirdPMKeyRequestPayloadSize     = @"request_payload_size";
NSString* const kFirebirdPMKeyDuration               = @"duration";
NSString* const kFirebirdPMKeyStartTime              = @"stz";
NSString* const kFirebirdPMKeyEndTime                = @"etz";
NSString* const kFirebirdPMKeyAppStart               = @"app_start";
NSString* const kFirebirdPMKeyAppInForeground        = @"app_in_foreground";
NSString* const kFirebirdPMKeyAppInBackground        = @"app_in_background";


@interface FirebirdPerformanceMonitoring ()
@property (nonatomic) NSMutableDictionary* startedCustomTraces;
@property (nonatomic) BOOL hasAlreadyRecordedAppStartDurationTrace;
@end


@implementation FirebirdPerformanceMonitoring

BOOL enableAppStartTimeTracking;
BOOL enableManualAppLoadedTrigger;
BOOL enableForegroundBackgroundTracking;

+ (instancetype)sharedInstance
{
    if (!FirebirdCommon.sharedInstance.hasStarted)
        return nil;

    static FirebirdPerformanceMonitoring* s_sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{s_sharedInstance = self.new;});
    return s_sharedInstance;
}


- (void) startWithConfig:(FirebirdAPMConfig *) apmConfig
{
    enableAppStartTimeTracking = apmConfig.enableAppStartTimeTracking;
    enableManualAppLoadedTrigger = apmConfig.enableManualAppLoadedTrigger;
    if(enableAppStartTimeTracking && !enableManualAppLoadedTrigger) {
        CLY_LOG_W(@"%s, Automatic app start tracking is currently not supported, use manual app loaded trigger for now by setting 'config.apm.enableManualAppLoadedTrigger' Then call '[Firebird.sharedInstance appLoadingFinished]'", __FUNCTION__);
    }
    enableForegroundBackgroundTracking = apmConfig.enableForegroundBackgroundTracking;
    [self startPerformanceMonitoring];
}

- (instancetype)init
{
    if (self = [super init])
    {
        self.startedCustomTraces = NSMutableDictionary.new;
    }

    return self;
}

#pragma mark ---

- (void)startPerformanceMonitoring
{
    if (!enableForegroundBackgroundTracking)
        return;

    if (!FirebirdConsentManager.sharedInstance.consentForPerformanceMonitoring)
        return;
    
    CLY_LOG_D(@"Starting performance monitoring foreground/background tracking...");

#if (TARGET_OS_OSX)
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(applicationDidBecomeActive:) name:NSApplicationDidBecomeActiveNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(applicationWillResignActive:) name:NSApplicationWillResignActiveNotification object:nil];
#elif (TARGET_OS_IOS || TARGET_OS_VISION  || TARGET_OS_TV)
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(applicationDidBecomeActive:) name:UIApplicationDidBecomeActiveNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(applicationWillResignActive:) name:UIApplicationWillResignActiveNotification object:nil];
#endif

    if (FirebirdDeviceInfo.isInBackground)
        [self startBackgroundTrace];
    else
        [self startForegroundTrace];
}

- (void)stopPerformanceMonitoring
{
#if (TARGET_OS_OSX)
    [NSNotificationCenter.defaultCenter removeObserver:self name:NSApplicationDidBecomeActiveNotification object:nil];
    [NSNotificationCenter.defaultCenter removeObserver:self name:NSApplicationWillResignActiveNotification object:nil];
#elif (TARGET_OS_IOS || TARGET_OS_VISION  || TARGET_OS_TV)
    [NSNotificationCenter.defaultCenter removeObserver:self name:UIApplicationDidBecomeActiveNotification object:nil];
    [NSNotificationCenter.defaultCenter removeObserver:self name:UIApplicationWillResignActiveNotification object:nil];
#endif

    [self clearAllCustomTraces];
}

#pragma mark ---

- (void)applicationDidBecomeActive:(NSNotification *)notification
{
    CLY_LOG_D(@"applicationDidBecomeActive: (Performance Monitoring)");
    
    if (!enableForegroundBackgroundTracking)
        return;
    
    [self startForegroundTrace];
    
}

- (void)applicationWillResignActive:(NSNotification *)notification
{
    CLY_LOG_D(@"applicationWillResignActive: (Performance Monitoring)");
    
    if (!enableForegroundBackgroundTracking)
        return;
    
    [self startBackgroundTrace];
}

- (void)startForegroundTrace
{
    if (!enableForegroundBackgroundTracking)
        return;
    
    [self endBackgroundTrace];

    [self startCustomTrace:kFirebirdPMKeyAppInForeground];
}

- (void)endForegroundTrace
{
    if (!enableForegroundBackgroundTracking)
        return;
    
    [self endCustomTrace:kFirebirdPMKeyAppInForeground metrics:nil];
}

- (void)startBackgroundTrace
{
    if (!enableForegroundBackgroundTracking)
        return;
    
    [self endForegroundTrace];

    [self startCustomTrace:kFirebirdPMKeyAppInBackground];
}

- (void)endBackgroundTrace
{
    if (!enableForegroundBackgroundTracking)
        return;
    [self endCustomTrace:kFirebirdPMKeyAppInBackground metrics:nil];
}

#pragma mark ---

- (void)recordAppStartDurationTraceWithStartTime:(long long)startTime endTime:(long long)endTime
{
    if (!FirebirdConsentManager.sharedInstance.consentForPerformanceMonitoring)
        return;

    if(!enableAppStartTimeTracking || !enableManualAppLoadedTrigger)
    {
        CLY_LOG_W(@"Set 'enableAppStartTimeTracking' and 'enableManualAppLoadedTrigger' in config to record App start duration trace!");
        return;
    }
    
    if (self.hasAlreadyRecordedAppStartDurationTrace)
    {
        CLY_LOG_W(@"App start duration trace can be recorded once per app launch. So, it will not be recorded this time!");
        return;
    }

    long long appStartDuration = endTime - startTime;

    CLY_LOG_D(@"App is loaded and displayed its first view in %lld milliseconds.", appStartDuration);

    NSDictionary* metrics =
    @{
        kFirebirdPMKeyDuration: @(appStartDuration),
    };

    NSDictionary* trace =
    @{
        kFirebirdPMKeyType: kFirebirdPMKeyDevice,
        kFirebirdPMKeyName: kFirebirdPMKeyAppStart,
        kFirebirdPMKeyAPMMetrics: metrics,
        kFirebirdPMKeyStartTime: @(startTime),
        kFirebirdPMKeyEndTime: @(endTime),
    };

    [FirebirdConnectionManager.sharedInstance sendPerformanceMonitoringTrace:[trace cly_JSONify]];

    self.hasAlreadyRecordedAppStartDurationTrace = YES;
}

- (void)recordNetworkTrace:(NSString *)traceName
        requestPayloadSize:(NSInteger)requestPayloadSize
       responsePayloadSize:(NSInteger)responsePayloadSize
        responseStatusCode:(NSInteger)responseStatusCode
                 startTime:(long long)startTime
                   endTime:(long long)endTime
{
    if (!FirebirdConsentManager.sharedInstance.consentForPerformanceMonitoring)
        return;

    if (!traceName.length)
        return;

    traceName = [traceName cly_truncatedKey:@"Network trace name"];

    NSDictionary* metrics =
    @{
        kFirebirdPMKeyRequestPayloadSize: @(requestPayloadSize),
        kFirebirdPMKeyResponseTime: @(endTime - startTime),
        kFirebirdPMKeyResponseCode: @(responseStatusCode),
        kFirebirdPMKeyResponsePayloadSize: @(responsePayloadSize),
    };

    NSDictionary* trace =
    @{
        kFirebirdPMKeyType: kFirebirdPMKeyNetwork,
        kFirebirdPMKeyName: traceName,
        kFirebirdPMKeyAPMMetrics: metrics,
        kFirebirdPMKeyStartTime: @(startTime),
        kFirebirdPMKeyEndTime: @(endTime),
    };

    [FirebirdConnectionManager.sharedInstance sendPerformanceMonitoringTrace:[trace cly_JSONify]];
}

- (void)startCustomTrace:(NSString *)traceName
{
    if (!FirebirdConsentManager.sharedInstance.consentForPerformanceMonitoring)
        return;

    if (!traceName.length)
        return;

    @synchronized (self.startedCustomTraces)
    {
        if (self.startedCustomTraces[traceName])
        {
            CLY_LOG_W(@"Custom trace with name '%@' already started!", traceName);
            return;
        }

        NSNumber* startTime = @((long long)(FirebirdCommon.sharedInstance.uniqueTimestamp * 1000));
        self.startedCustomTraces[traceName] = startTime;
    }
    
    CLY_LOG_D(@"Custom trace with name '%@' just started!", traceName);
}

- (void)endCustomTrace:(NSString *)traceName metrics:(NSDictionary *)metrics
{
    if (!FirebirdConsentManager.sharedInstance.consentForPerformanceMonitoring)
        return;

    if (!traceName.length)
        return;

    NSNumber* startTime = nil;

    @synchronized (self.startedCustomTraces)
    {
        startTime = self.startedCustomTraces[traceName];
        [self.startedCustomTraces removeObjectForKey:traceName];
    }

    if (!startTime)
    {
        CLY_LOG_W(@"Custom trace with name '%@' not started yet or cancelled/ended before!", traceName);
        return;
    }

    traceName = [traceName cly_truncatedKey:@"Custom trace name"];
    NSDictionary* metricsTruncated = [metrics cly_truncated:@"Custom trace metric"];
    metrics = [metricsTruncated cly_limited:@"Custom trace metric"];

    NSNumber* endTime = @((long long)(FirebirdCommon.sharedInstance.uniqueTimestamp * 1000));

    NSMutableDictionary* mutableMetrics = metrics.mutableCopy;
    if (!mutableMetrics)
        mutableMetrics = NSMutableDictionary.new;

    long long duration = endTime.longLongValue - startTime.longLongValue;
    mutableMetrics[kFirebirdPMKeyDuration] = @(duration);

    NSDictionary* trace =
    @{
        kFirebirdPMKeyType: kFirebirdPMKeyDevice,
        kFirebirdPMKeyName: traceName,
        kFirebirdPMKeyAPMMetrics: mutableMetrics,
        kFirebirdPMKeyStartTime: startTime,
        kFirebirdPMKeyEndTime: endTime,
    };

    CLY_LOG_D(@"Custom trace with name '%@' just ended with duration %lld ms.", traceName, duration);

    [FirebirdConnectionManager.sharedInstance sendPerformanceMonitoringTrace:[trace cly_JSONify]];    
}

- (void)cancelCustomTrace:(NSString *)traceName
{
    if (!FirebirdConsentManager.sharedInstance.consentForPerformanceMonitoring)
        return;

    if (!traceName.length)
        return;

    NSNumber* startTime = nil;

    @synchronized (self.startedCustomTraces)
    {
        startTime = self.startedCustomTraces[traceName];
        [self.startedCustomTraces removeObjectForKey:traceName];
    }

    if (!startTime)
    {
        CLY_LOG_W(@"Custom trace with name '%@' not started yet or cancelled/ended before!", traceName);
        return;
    }

    CLY_LOG_D(@"Custom trace with name '%@' cancelled!", traceName);
}

- (void)clearAllCustomTraces
{
    @synchronized (self.startedCustomTraces)
    {
        [self.startedCustomTraces removeAllObjects];
    }
}
@end
