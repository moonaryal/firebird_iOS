// FirebirdFeedbackWidget.m
//
// This code is provided under the MIT License.
//
// Please visit www.count.ly for more information.

#import "FirebirdCommon.h"
#if (TARGET_OS_IOS)
#import <WebKit/WebKit.h>
#endif

CLYFeedbackWidgetType const CLYFeedbackWidgetTypeSurvey = @"survey";
CLYFeedbackWidgetType const CLYFeedbackWidgetTypeNPS    = @"nps";
CLYFeedbackWidgetType const CLYFeedbackWidgetTypeRating = @"rating";

NSString* const kFirebirdReservedEventSurvey = @"[CLY]_survey";
NSString* const kFirebirdReservedEventNPS    = @"[CLY]_nps";
NSString* const kFirebirdReservedEventRating = @"[CLY]_star_rating";

NSString* const kFirebirdFBKeyClosed         = @"closed";
NSString* const kFirebirdFBKeyShown          = @"shown";

@interface FirebirdFeedbackWidget ()
@property (nonatomic) CLYFeedbackWidgetType type;
@property (nonatomic) NSString* ID;
@property (nonatomic) NSString* name;
@property (nonatomic) NSArray<NSString*>* tags;
@property (nonatomic) NSDictionary* data;
@end


@implementation FirebirdFeedbackWidget
#if (TARGET_OS_IOS)

+ (FirebirdFeedbackWidget *)createWithDictionary:(NSDictionary *)dictionary
{
    FirebirdFeedbackWidget *feedback = FirebirdFeedbackWidget.new;
    feedback.ID = dictionary[kFirebirdFBKeyID];
    feedback.type = dictionary[@"type"];
    feedback.name = dictionary[@"name"];
    feedback.tags = dictionary[@"tg"];
    return feedback;
}

- (void)present
{
    CLY_LOG_I(@"%s", __FUNCTION__);
    
    [self presentWithAppearBlock:nil andDismissBlock:nil];
}

- (void)presentWithAppearBlock:(void(^ __nullable)(void))appearBlock andDismissBlock:(void(^ __nullable)(void))dismissBlock
{
    CLY_LOG_I(@"%s %@ %@", __FUNCTION__, appearBlock, dismissBlock);
    [self presentWithCallback:^(WidgetState widgetState) {
        if(appearBlock && widgetState == WIDGET_APPEARED) {
            appearBlock();
        }
        
        if(dismissBlock && widgetState == WIDGET_CLOSED) {
            dismissBlock();
        }
    }];
}

- (void)presentWithCallback:(WidgetCallback) widgetCallback;
{
    CLY_LOG_I(@"%s %@", __FUNCTION__, widgetCallback);
    if (!FirebirdConsentManager.sharedInstance.consentForFeedback)
        return;
    __block CLYInternalViewController* webVC = CLYInternalViewController.new;
    webVC.view.backgroundColor = [UIColor.blackColor colorWithAlphaComponent:0.4];
    webVC.modalPresentationStyle = UIModalPresentationCustom;
    // Configure WKWebView with non-persistent data store
    WKWebViewConfiguration *configuration = [[WKWebViewConfiguration alloc] init];
    configuration.websiteDataStore = [WKWebsiteDataStore nonPersistentDataStore];
    WKWebView* webView = [[WKWebView alloc] initWithFrame:webVC.view.bounds configuration:configuration];
    webView.layer.shadowColor = UIColor.blackColor.CGColor;
    webView.layer.shadowOpacity = 0.5;
    webView.layer.shadowOffset = CGSizeMake(0.0f, 5.0f);
    webView.layer.masksToBounds = NO;
    webView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [webVC.view addSubview:webView];
    webVC.webView = webView;
    NSURLRequest* request = [self displayRequest];
    [webView loadRequest:request];
    CLYButton* dismissButton = [CLYButton dismissAlertButton];
    dismissButton.onClick = ^(id sender)
    {
        [webVC dismissViewControllerAnimated:YES completion:^
        {
            CLY_LOG_D(@"Feedback widget dismissed. Widget ID: %@, Name: %@", self.ID, self.name);
            if (widgetCallback)
                widgetCallback(WIDGET_CLOSED);
            webVC = nil;
        }];
        [self recordReservedEventForDismissing];
    };
    [webView addSubview:dismissButton];
    [dismissButton positionToTopRight];
    [FirebirdCommon.sharedInstance tryPresentingViewController:webVC withCompletion:^{
        CLY_LOG_D(@"Feedback widget presented. Widget ID: %@, Name: %@", self.ID, self.name);
        if(widgetCallback)
            widgetCallback(WIDGET_APPEARED);
    }];
}

- (void)getWidgetData:(void (^)(NSDictionary * __nullable widgetData, NSError * __nullable error))completionHandler
{
    CLY_LOG_I(@"%s %@", __FUNCTION__, completionHandler);
    
    if (!FirebirdServerConfig.sharedInstance.networkingEnabled)
    {
        CLY_LOG_D(@"'getWidgetData' is aborted: SDK Networking is disabled from server config!");
        return;
    }
    
    NSURLSessionTask* task = [FirebirdCommon.sharedInstance.URLSession dataTaskWithRequest:[self dataRequest] completionHandler:^(NSData* data, NSURLResponse* response, NSError* error)
    {
        NSDictionary *widgetData = nil;
        
        if (!error)
        {
            widgetData = [NSJSONSerialization JSONObjectWithData:data options:0 error:&error];
        }
        
        if (!error)
        {
            if (((NSHTTPURLResponse*)response).statusCode != 200)
            {
                NSMutableDictionary* userInfo = widgetData.mutableCopy;
                userInfo[NSLocalizedDescriptionKey] = @"Feedbacks general API error";
                error = [NSError errorWithDomain:kFirebirdErrorDomain code:CLYErrorFeedbacksGeneralAPIError userInfo:userInfo];
            }
        }
        
        self.data = widgetData;
        
        dispatch_async(dispatch_get_main_queue(), ^
        {
            if (completionHandler)
                completionHandler(widgetData, error);
        });
    }];
    
    [task resume];
}

- (void)recordResult:(NSDictionary * __nullable)result
{
    CLY_LOG_I(@"%s %@", __FUNCTION__, result);
    
    if (!result)
        [self recordReservedEventForDismissing];
    else
        [self recordReservedEventWithSegmentation:result];
}

- (NSURLRequest *)dataRequest
{
    NSString* queryString = [NSString stringWithFormat:@"%@=%@&%@=%@&%@=%@&%@=%@&%@=%@&%@=%@",
                             kFirebirdQSKeySDKName, FirebirdCommon.sharedInstance.SDKName,
                             kFirebirdQSKeySDKVersion, FirebirdCommon.sharedInstance.SDKVersion,
                             kFirebirdFBKeyAppVersion, FirebirdDeviceInfo.appVersion,
                             kFirebirdFBKeyPlatform, FirebirdDeviceInfo.osName,
                             kFirebirdFBKeyShown, @"1",
                             kFirebirdFBKeyWidgetID, self.ID];
    
    queryString = [queryString stringByAppendingFormat:@"&%@=%@",
                   kFirebirdAppVersionKey, FirebirdDeviceInfo.appVersion];
    
    queryString = [FirebirdConnectionManager.sharedInstance appendChecksum:queryString];
    
    NSMutableString* URL = FirebirdConnectionManager.sharedInstance.host.mutableCopy;
    [URL appendString:kFirebirdEndpointO];
    [URL appendString:kFirebirdEndpointSurveys];
    NSString* feedbackTypeEndpoint = [@"/" stringByAppendingString:self.type];
    [URL appendString:feedbackTypeEndpoint];
    [URL appendString:kFirebirdEndpointWidget];
    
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
}

- (NSURLRequest *)displayRequest {
    // Create the base URL with endpoint and feedback type
    NSMutableString *URL = [NSMutableString stringWithFormat:@"%@%@/%@",
                            FirebirdConnectionManager.sharedInstance.host,
                            kFirebirdEndpointFeedback,
                            self.type];
    
    // Create a dictionary for query parameters
    NSDictionary *queryParams = @{
        kFirebirdQSKeyAppKey: FirebirdConnectionManager.sharedInstance.appKey.cly_URLEscaped,
        kFirebirdQSKeyDeviceID: FirebirdDeviceInfo.sharedInstance.deviceID.cly_URLEscaped,
        kFirebirdQSKeySDKName: FirebirdCommon.sharedInstance.SDKName,
        kFirebirdQSKeySDKVersion: FirebirdCommon.sharedInstance.SDKVersion,
        kFirebirdFBKeyAppVersion: FirebirdDeviceInfo.appVersion,
        kFirebirdFBKeyPlatform: FirebirdDeviceInfo.osName,
        kFirebirdFBKeyWidgetID: self.ID,
        kFirebirdAppVersionKey: FirebirdDeviceInfo.appVersion,
    };
    
    // Create the query string
    NSMutableArray *queryItems = [NSMutableArray array];
    [queryParams enumerateKeysAndObjectsUsingBlock:^(id key, id obj, BOOL *stop) {
        [queryItems addObject:[NSString stringWithFormat:@"%@=%@", key, obj]];
    }];
    
    NSString *queryString = [queryItems componentsJoinedByString:@"&"];
    
    // Append checksum to the query string
    queryString = [FirebirdConnectionManager.sharedInstance appendChecksum:queryString];
    
    // Add the query string to the URL
    [URL appendFormat:@"?%@", queryString];
    
    // Create custom parameters
    NSDictionary *customParams = @{@"tc": @"1"};
    
    // Create JSON data from custom parameters
    NSError *error;
    NSData *jsonData = [NSJSONSerialization dataWithJSONObject:customParams options:0 error:&error];
    
    if (!jsonData) {
        NSLog(@"Failed to serialize JSON: %@", error);
    } else {
        NSString *customString = [[NSString alloc] initWithData:jsonData encoding:NSUTF8StringEncoding];
        // Append the custom parameter to the URL
        [URL appendFormat:@"&custom=%@", customString.cly_URLEscaped];
    }
    
    // Create and return the NSURLRequest
    return [NSURLRequest requestWithURL:[NSURL URLWithString:URL]];
}


- (void)recordReservedEventForDismissing
{
    [self recordReservedEventWithSegmentation:@{kFirebirdFBKeyClosed: @1}];
}

- (void)recordReservedEventWithSegmentation:(NSDictionary *)segm
{
    if (!FirebirdConsentManager.sharedInstance.consentForFeedback)
        return;
    
    NSString* eventName = nil;
    if ([self.type isEqualToString:CLYFeedbackWidgetTypeSurvey])
        eventName = kFirebirdReservedEventSurvey;
    else if ([self.type isEqualToString:CLYFeedbackWidgetTypeNPS])
        eventName = kFirebirdReservedEventNPS;
    else if ([self.type isEqualToString:CLYFeedbackWidgetTypeRating])
        eventName = kFirebirdReservedEventRating;
    
    if (!eventName)
    {
        CLY_LOG_W(@"Unsupported feedback widget type! Event will not be recorded!");
        return;
    }
    
    NSMutableDictionary* segmentation = segm.mutableCopy;
    segmentation[kFirebirdFBKeyPlatform] = FirebirdDeviceInfo.osName;
    segmentation[kFirebirdFBKeyAppVersion] = FirebirdDeviceInfo.appVersion;
    segmentation[kFirebirdFBKeyWidgetID] = self.ID;
    [Firebird.sharedInstance recordReservedEvent:eventName segmentation:segmentation];
    
    [FirebirdConnectionManager.sharedInstance sendEvents];
}

- (NSString *)description
{
    NSString *customDescription = [NSString stringWithFormat:@"\rID: %@, Type: %@ \rName: %@ \rTags: %@", self.ID, self.type, self.name, self.tags];
    return [[super description] stringByAppendingString:customDescription];
}

#endif
@end

