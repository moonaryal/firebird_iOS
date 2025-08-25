// FirebirdRemoteConfig.m
//
// This code is provided under the MIT License.
//
// Please visit www.count.ly for more information.

#import "FirebirdCommon.h"

@implementation FirebirdRemoteConfig

+ (instancetype)sharedInstance
{
    if (!FirebirdCommon.sharedInstance.hasStarted)
        return nil;
    
    static FirebirdRemoteConfig* s_sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{s_sharedInstance = self.new;});
    return s_sharedInstance;
}

- (instancetype)init
{
    if (self = [super init])
    {
        
    }
    
    return self;
}

- (NSDictionary *)testingGetAllVariants
{
    CLY_LOG_I(@"%s", __FUNCTION__);
    
    return [FirebirdRemoteConfigInternal.sharedInstance testingGetAllVariants];
}

- (NSArray *)testingGetVariantsForKey:(NSString *)key {
    
    CLY_LOG_I(@"%s %@", __FUNCTION__, key);
    
    return [FirebirdRemoteConfigInternal.sharedInstance testingGetVariantsForKey:key];
}

- (void)testingEnrollIntoVariant:(NSString *)key variantName:(NSString *)variantName completionHandler:(RCVariantCallback)completionHandler {
    
    CLY_LOG_I(@"%s %@ %@ %@", __FUNCTION__, key, variantName , completionHandler);
    
    [FirebirdRemoteConfigInternal.sharedInstance testingEnrollIntoVariant:key variantName:variantName completionHandler:completionHandler];
}

- (void)testingDownloadVariantInformation:(RCVariantCallback)completionHandler
{
    CLY_LOG_I(@"%s %@", __FUNCTION__, completionHandler);
    
    [FirebirdRemoteConfigInternal.sharedInstance testingDownloadAllVariants:completionHandler];
}

- (FirebirdRCData *)getValue:(NSString *)key
{
    CLY_LOG_I(@"%s %@", __FUNCTION__, key);
    return [FirebirdRemoteConfigInternal.sharedInstance getValue:key];
}

- (NSDictionary<NSString*, FirebirdRCData *> *)getAllValues
{
    CLY_LOG_I(@"%s", __FUNCTION__);
    return [FirebirdRemoteConfigInternal.sharedInstance getAllValues];
}

- (FirebirdRCData *)getValueAndEnroll:(NSString *)key
{
    CLY_LOG_I(@"%s %@", __FUNCTION__, key);
    return [FirebirdRemoteConfigInternal.sharedInstance getValueAndEnroll:key];
}

- (NSDictionary<NSString*, FirebirdRCData *> *)getAllValuesAndEnroll
{
    CLY_LOG_I(@"%s", __FUNCTION__);
    return [FirebirdRemoteConfigInternal.sharedInstance getAllValuesAndEnroll];
}

- (void)enrollIntoABTestsForKeys:(NSArray *)keys
{
    CLY_LOG_I(@"%s %@", __FUNCTION__, keys);
    [FirebirdRemoteConfigInternal.sharedInstance enrollIntoABTestsForKeys:keys];
}

- (void)exitABTestsForKeys:(NSArray *)keys
{
    CLY_LOG_I(@"%s %@", __FUNCTION__, keys);
    [FirebirdRemoteConfigInternal.sharedInstance exitABTestsForKeys:keys];
}

-(void)registerDownloadCallback:(RCDownloadCallback) callback
{
    CLY_LOG_I(@"%s %@", __FUNCTION__, callback);
    [FirebirdRemoteConfigInternal.sharedInstance registerDownloadCallback:callback];
}

-(void)removeDownloadCallback:(RCDownloadCallback) callback
{
    CLY_LOG_I(@"%s %@", __FUNCTION__, callback);
    [FirebirdRemoteConfigInternal.sharedInstance removeDownloadCallback:callback];
}

- (void)downloadKeys:(RCDownloadCallback)completionHandler
{
    CLY_LOG_I(@"%s %@", __FUNCTION__, completionHandler);
    [FirebirdRemoteConfigInternal.sharedInstance downloadValuesForKeys:nil omitKeys:nil completionHandler:completionHandler];
    
}

- (void)downloadSpecificKeys:(NSArray *)keys completionHandler:(RCDownloadCallback)completionHandler
{
    CLY_LOG_I(@"%s %@ %@", __FUNCTION__, keys, completionHandler);
    [FirebirdRemoteConfigInternal.sharedInstance downloadValuesForKeys:keys omitKeys:nil completionHandler:completionHandler];
    
}

- (void)downloadOmittingKeys:(NSArray *)omitKeys completionHandler:(RCDownloadCallback)completionHandler
{
    CLY_LOG_I(@"%s %@ %@", __FUNCTION__, omitKeys, completionHandler);
    [FirebirdRemoteConfigInternal.sharedInstance downloadValuesForKeys:nil omitKeys:omitKeys completionHandler:completionHandler];
}

- (void) testingDownloadExperimentInformation:(RCVariantCallback)completionHandler;
{
    CLY_LOG_I(@"%s %@", __FUNCTION__, completionHandler);
    
    [FirebirdRemoteConfigInternal.sharedInstance testingDownloadExperimentInformation:completionHandler];
}

- (NSDictionary<NSString*, FirebirdExperimentInformation*> *) testingGetAllExperimentInfo
{
    CLY_LOG_I(@"%s", __FUNCTION__);
    return [FirebirdRemoteConfigInternal.sharedInstance testingGetAllExperimentInfo];
}

- (void)clearAll
{
    [FirebirdRemoteConfigInternal.sharedInstance clearAll];
}


@end
