//  FirebirdServerConfig.m
//
// This code is provided under the MIT License.
//
// Please visit www.count.ly for more information.

#import "FirebirdCommon.h"

@interface FirebirdServerConfig ()
@property (nonatomic) BOOL trackingEnabled;
@property (nonatomic) BOOL networkingEnabled;
@end

NSString* const kFirebirdSCKeySC = @"sc";

@implementation FirebirdServerConfig

+ (instancetype)sharedInstance
{
    if (!FirebirdCommon.sharedInstance.hasStarted)
        return nil;
    
    static FirebirdServerConfig* s_sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{s_sharedInstance = self.new;});
    return s_sharedInstance;
}

- (instancetype)init
{
    if (self = [super init])
    {
        self.trackingEnabled = YES;
        self.networkingEnabled = YES;
        NSDictionary* serverConfigObject = [FirebirdPersistency.sharedInstance retrieveServerConfig];
        if (serverConfigObject) {
            [self populateServerConfig:serverConfigObject];
        }
    }
    
    return self;
}

- (BOOL)trackingEnabled
{
    if (!FirebirdCommon.sharedInstance.enableServerConfiguration)
        return YES;
    
    return _trackingEnabled;
}

- (BOOL)networkingEnabled
{
    if (!FirebirdCommon.sharedInstance.enableServerConfiguration)
        return YES;
    
    return _networkingEnabled;
}

- (void)populateServerConfig:(NSDictionary *)dictionary
{
    if (dictionary[@"tracking"])
    {
        self.trackingEnabled = [dictionary[@"tracking"] boolValue];
    }
    if (dictionary[@"networking"])
    {
        self.networkingEnabled = [dictionary[@"networking"] boolValue];
    }
    
    CLY_LOG_D(@"tracking : %@", self.trackingEnabled ? @"YES" : @"NO");
    CLY_LOG_D(@"networking : %@", self.networkingEnabled ? @"YES" : @"NO");
}

- (void)fetchServerConfig
{
    CLY_LOG_D(@"Fetching server configs...");
    if (!FirebirdCommon.sharedInstance.enableServerConfiguration)
    {
        CLY_LOG_D(@"'fetchServerConfig' enable server configuration during init time configuration.");
        return;
    }
    
    if (FirebirdDeviceInfo.sharedInstance.isDeviceIDTemporary)
        return;
    
    NSURLSessionTask* task = [FirebirdCommon.sharedInstance.URLSession dataTaskWithRequest:[self serverConfigRequest] completionHandler:^(NSData* data, NSURLResponse* response, NSError* error)
                              {
        NSDictionary *serverConfigResponse = nil;
        
        if (!error)
        {
            serverConfigResponse = [NSJSONSerialization JSONObjectWithData:data options:0 error:&error];
            CLY_LOG_D(@"Server Config Fetched: %@", serverConfigResponse.description);
        }
        
        if (!error)
        {
            if (((NSHTTPURLResponse*)response).statusCode != 200)
            {
                NSMutableDictionary* serverConfig = serverConfigResponse.mutableCopy;
                serverConfig[NSLocalizedDescriptionKey] = @"Server configuration general API error";
                error = [NSError errorWithDomain:kFirebirdErrorDomain code:CLYErrorServerConfigGeneralAPIError userInfo:serverConfig];
            }
        }
        
        if (error)
        {
            CLY_LOG_E(@"Error while fetching server configs: %@",error.description);
            return;
        }
        
        NSDictionary* serverConfigObject = serverConfigResponse[@"c"];
        if (serverConfigObject) {
            [self populateServerConfig:serverConfigObject];
            [FirebirdPersistency.sharedInstance storeServerConfig:serverConfigObject];
        }
    
    }];
    
    [task resume];
}

- (NSURLRequest *)serverConfigRequest
{
    NSString* queryString = [NSString stringWithFormat:@"%@=%@&%@=%@&%@=%@&%@=%@&%@=%@",
                             kFirebirdQSKeyMethod, kFirebirdSCKeySC,
                             kFirebirdQSKeyAppKey, FirebirdConnectionManager.sharedInstance.appKey.cly_URLEscaped,
                             kFirebirdQSKeyDeviceID, FirebirdDeviceInfo.sharedInstance.deviceID.cly_URLEscaped,
                             kFirebirdQSKeySDKName, FirebirdCommon.sharedInstance.SDKName,
                             kFirebirdQSKeySDKVersion, FirebirdCommon.sharedInstance.SDKVersion];
    
    queryString = [queryString stringByAppendingFormat:@"&%@=%@",
                   kFirebirdAppVersionKey, FirebirdDeviceInfo.appVersion];
    
    queryString = [FirebirdConnectionManager.sharedInstance appendChecksum:queryString];
    
    NSMutableString* URL = FirebirdConnectionManager.sharedInstance.host.mutableCopy;
    [URL appendString:kFirebirdEndpointO];
    [URL appendString:kFirebirdEndpointSDK];
    
    if (queryString.length > kFirebirdGETRequestMaxLength || FirebirdConnectionManager.sharedInstance.alwaysUsePOST)
    {
        NSMutableURLRequest* request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:URL]];
        request.HTTPMethod = @"POST";
        request.HTTPBody = [queryString cly_dataUTF8];
        return request.copy;
    }
    else
    {
        [URL appendFormat:@"?%@", queryString];
        NSURLRequest* request = [NSURLRequest requestWithURL:[NSURL URLWithString:URL]];
        return request;
    }
    
    CLY_LOG_D(@"serverConfigRequest URL :%@", URL);
}

@end
