// FirebirdFeedbacks.m
//
// This code is provided under the MIT License.
//
// Please visit www.count.ly for more information.

#import "FirebirdCommon.h"
#if (TARGET_OS_IOS)
#import <WebKit/WebKit.h>
#endif

@interface FirebirdFeedbackWidget ()
+ (FirebirdFeedbackWidget *)createWithDictionary:(NSDictionary *)dictionary;
@end



@interface FirebirdFeedbacksInternal ()
#if (TARGET_OS_IOS)
@property (nonatomic) UIAlertController* alertController;
@property (nonatomic, copy) void (^ratingCompletion)(NSInteger);
#endif
@end

NSString* const kFirebirdReservedEventStarRating = @"[CLY]_star_rating";
NSString* const kFirebirdStarRatingStatusSessionCountKey = @"kFirebirdStarRatingStatusSessionCountKey";
NSString* const kFirebirdStarRatingStatusHasEverAskedAutomatically = @"kFirebirdStarRatingStatusHasEverAskedAutomatically";

NSString* const kFirebirdFBKeyPlatform       = @"platform";
NSString* const kFirebirdFBKeyAppVersion     = @"app_version";
NSString* const kFirebirdFBKeyRating         = @"rating";
NSString* const kFirebirdFBKeyWidgetID       = @"widget_id";
NSString* const kFirebirdFBKeyID             = @"_id";
NSString* const kFirebirdFBKeyTargetDevices  = @"target_devices";
NSString* const kFirebirdFBKeyPhone          = @"phone";
NSString* const kFirebirdFBKeyTablet         = @"tablet";
NSString* const kFirebirdFBKeyFeedback       = @"feedback";
NSString* const kFirebirdFBKeyEmail          = @"email";
NSString* const kFirebirdFBKeyComment        = @"comment";
NSString* const kFirebirdFBKeyContactMe      = @"contactMe";

const CGFloat kFirebirdStarRatingButtonSize = 40.0;

@implementation FirebirdFeedbacksInternal
#if (TARGET_OS_IOS)
{
    UIButton* btn_star[5];
}

+ (instancetype)sharedInstance
{
    if (!FirebirdCommon.sharedInstance.hasStarted)
        return nil;

    static FirebirdFeedbacksInternal* s_sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{s_sharedInstance = self.new;});
    return s_sharedInstance;
}

- (instancetype)init
{
    if (self = [super init])
    {
        NSString* langDesignator = [NSLocale.preferredLanguages.firstObject substringToIndex:2];

        NSDictionary* dictMessage =
        @{
            @"en": @"How would you rate the app?",
            @"tr": @"Uygulamayı nasıl değerlendirirsiniz?",
            @"ja": @"あなたの評価を教えてください。",
            @"zh": @"请告诉我你的评价。",
            @"ru": @"Как бы вы оценили приложение?",
            @"cz": @"Jak hodnotíte aplikaci?",
            @"lv": @"Kā Jūs novērtētu šo lietotni?",
            @"bn": @"আপনি কিভাবে এই এপ্লিক্যাশনটি মূল্যায়ন করবেন?",
            @"hi": @"आप एप्लीकेशन का मूल्यांकन कैसे करेंगे?",
        };

        self.message = dictMessage[langDesignator];
        if (!self.message)
            self.message = dictMessage[@"en"];
    }

    return self;
}

#pragma mark - Star Rating

- (void)showDialog:(void(^)(NSInteger rating))completion
{
    if (!FirebirdConsentManager.sharedInstance.consentForFeedback)
        return;

    self.ratingCompletion = completion;

    self.alertController = [UIAlertController alertControllerWithTitle:@" " message:self.message preferredStyle:UIAlertControllerStyleAlert];

    CLYButton* dismissButton = [CLYButton dismissAlertButton];
    dismissButton.onClick = ^(id sender)
    {
        [self.alertController dismissViewControllerAnimated:YES completion:^
        {
            [self finishWithRating:0];
        }];
    };
    [self.alertController.view addSubview:dismissButton];
    [dismissButton positionToTopRight];

    CLYInternalViewController* cvc = CLYInternalViewController.new;
    [cvc setPreferredContentSize:(CGSize){kFirebirdStarRatingButtonSize * 5, kFirebirdStarRatingButtonSize * 1.5}];
    [cvc.view addSubview:[self starView]];

    @try
    {
        [self.alertController setValue:cvc forKey:@"contentViewController"];
    }
    @catch (NSException* exception)
    {
        CLY_LOG_W(@"%s, UIAlertController's contentViewController can not be set, got exception %@", __FUNCTION__, exception);
    }

    [FirebirdCommon.sharedInstance tryPresentingViewController:self.alertController];
}

- (void)checkForStarRatingAutoAsk
{
    if (!self.sessionCount)
        return;

    if (!FirebirdConsentManager.sharedInstance.consentForFeedback)
        return;

    NSMutableDictionary* status = [FirebirdPersistency.sharedInstance retrieveStarRatingStatus].mutableCopy;

    if (self.disableAskingForEachAppVersion && status[kFirebirdStarRatingStatusHasEverAskedAutomatically])
        return;

    NSString* keyForAppVersion = [kFirebirdStarRatingStatusSessionCountKey stringByAppendingString:FirebirdDeviceInfo.appVersion];
    NSInteger sessionCountSoFar = [status[keyForAppVersion] integerValue];
    sessionCountSoFar++;

    if (self.sessionCount == sessionCountSoFar)
    {
        CLY_LOG_D(@"Asking for star-rating as session count reached specified limit %d ...", (int)self.sessionCount);

        [self showDialog:self.ratingCompletionForAutoAsk];

        status[kFirebirdStarRatingStatusHasEverAskedAutomatically] = @YES;
    }

    status[keyForAppVersion] = @(sessionCountSoFar);

    [FirebirdPersistency.sharedInstance storeStarRatingStatus:status];
}

- (UIView *)starView
{
    UIView* vw_star = [UIView.alloc initWithFrame:(CGRect){0, 0, kFirebirdStarRatingButtonSize * 5, kFirebirdStarRatingButtonSize}];
    vw_star.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin | UIViewAutoresizingFlexibleBottomMargin;

    for (int i = 0; i < 5; i++)
    {
        btn_star[i] = [UIButton.alloc initWithFrame:(CGRect){i * kFirebirdStarRatingButtonSize, 0, kFirebirdStarRatingButtonSize, kFirebirdStarRatingButtonSize}];
        btn_star[i].titleLabel.font = [UIFont fontWithName:@"Helvetica" size:28];
        [btn_star[i] setTitle:@"★" forState:UIControlStateNormal];
        [btn_star[i] setTitleColor:[self passiveStarColor] forState:UIControlStateNormal];
        [btn_star[i] addTarget:self action:@selector(onClick_star:) forControlEvents:UIControlEventTouchUpInside];

        [vw_star addSubview:btn_star[i]];
    }

    return vw_star;
}

- (void)setMessage:(NSString *)message
{
    if (!message)
        return;

    _message = message;
}

- (void)onClick_star:(id)sender
{
    UIColor* color = [self activeStarColor];
    NSInteger rating = 0;

    for (int i = 0; i < 5; i++)
    {
        [btn_star[i] setTitleColor:color forState:UIControlStateNormal];

        if (btn_star[i] == sender)
        {
            color = [self passiveStarColor];
            rating = i + 1;
        }
    }

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^
    {
        [self.alertController dismissViewControllerAnimated:YES completion:^{ [self finishWithRating:rating]; }];
    });
}

- (void)finishWithRating:(NSInteger)rating
{
    if (self.ratingCompletion)
        self.ratingCompletion(rating);

    if (rating != 0)
    {
        NSMutableDictionary* segmentation = NSMutableDictionary.new;
        segmentation[kFirebirdFBKeyPlatform] = FirebirdDeviceInfo.osName;
        segmentation[kFirebirdFBKeyAppVersion] = FirebirdDeviceInfo.appVersion;
        segmentation[kFirebirdFBKeyRating] =  @(rating);

        [Firebird.sharedInstance recordReservedEvent:kFirebirdReservedEventStarRating segmentation:segmentation];
    }

    self.alertController = nil;
    self.ratingCompletion = nil;
}

- (UIColor *)activeStarColor
{
    return [UIColor colorWithRed:253/255.0 green:148/255.0 blue:38/255.0 alpha:1];
}

- (UIColor *)passiveStarColor
{
    return [UIColor colorWithWhite:178/255.0 alpha:1];
}

#pragma mark - Feedbacks (Ratings) (Legacy Feedback Widget)

- (void)presentRatingWidgetWithID:(NSString *)widgetID closeButtonText:(NSString *)closeButtonText completionHandler:(void (^)(NSError * error))completionHandler
{
    if (!FirebirdServerConfig.sharedInstance.networkingEnabled)
    {
        CLY_LOG_D(@"'presentRatingWidgetWithID' is aborted: SDK Networking is disabled from server config!");
        return;
    }
    
    if (!FirebirdConsentManager.sharedInstance.consentForFeedback)
        return;

    if (FirebirdDeviceInfo.sharedInstance.isDeviceIDTemporary)
        return;

    if (!widgetID.length)
        return;

    NSURLRequest* feedbackWidgetCheckRequest = [self widgetCheckURLRequest:widgetID];
    NSURLSessionTask* task = [FirebirdCommon.sharedInstance.URLSession dataTaskWithRequest:feedbackWidgetCheckRequest completionHandler:^(NSData* data, NSURLResponse* response, NSError* error)
    {
        NSDictionary* widgetInfo = nil;

        if (!error)
        {
            widgetInfo = [NSJSONSerialization JSONObjectWithData:data options:0 error:&error];
        }

        if (!error)
        {
            NSMutableDictionary* userInfo = widgetInfo.mutableCopy;

            if (![widgetInfo[kFirebirdFBKeyID] isEqualToString:widgetID])
            {
                userInfo[NSLocalizedDescriptionKey] = [NSString stringWithFormat:@"Feedback widget with ID %@ is not available.", widgetID];
                error = [NSError errorWithDomain:kFirebirdErrorDomain code:CLYErrorFeedbackWidgetNotAvailable userInfo:userInfo];
            }
            else if (![self isDeviceTargetedByWidget:widgetInfo])
            {
                userInfo[NSLocalizedDescriptionKey] = [NSString stringWithFormat:@"Feedback widget with ID %@ does not include this device in target devices list.", widgetID];
                error = [NSError errorWithDomain:kFirebirdErrorDomain code:CLYErrorFeedbackWidgetNotTargetedForDevice userInfo:userInfo];
            }
        }

        if (error)
        {
            dispatch_async(dispatch_get_main_queue(), ^
            {
                if (completionHandler)
                    completionHandler(error);
            });
            return;
        }

        dispatch_async(dispatch_get_main_queue(), ^
        {
            [self presentRatingWidgetInternal:widgetID closeButtonText:closeButtonText completionHandler:completionHandler];
        });
    }];

    [task resume];
}

- (void)presentRatingWidgetInternal:(NSString *)widgetID closeButtonText:(NSString *)closeButtonText  completionHandler:(void (^)(NSError * error))completionHandler
{
    __block CLYInternalViewController* webVC = CLYInternalViewController.new;
    webVC.view.backgroundColor = UIColor.whiteColor;
    webVC.view.bounds = UIScreen.mainScreen.bounds;
    webVC.modalPresentationStyle = UIModalPresentationCustom;

    WKWebView* webView = [WKWebView.alloc initWithFrame:webVC.view.bounds];
    webView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [webVC.view addSubview:webView];
    NSURL* widgetDisplayURL = [self widgetDisplayURL:widgetID];
    [webView loadRequest:[NSURLRequest requestWithURL:widgetDisplayURL]];

    CLYButton* dismissButton = [CLYButton dismissAlertButton:closeButtonText];
    dismissButton.onClick = ^(id sender)
    {
        [webVC dismissViewControllerAnimated:YES completion:^
        {
            if (completionHandler)
                completionHandler(nil);

            webVC = nil;
        }];
    };
    [webVC.view addSubview:dismissButton];
    [dismissButton positionToTopRightConsideringStatusBar];

    [FirebirdCommon.sharedInstance tryPresentingViewController:webVC];
}

- (NSURLRequest *)widgetCheckURLRequest:(NSString *)widgetID
{
    NSString* queryString = [FirebirdConnectionManager.sharedInstance queryEssentials];

    queryString = [queryString stringByAppendingFormat:@"&%@=%@", kFirebirdFBKeyWidgetID, widgetID];
    
    queryString = [queryString stringByAppendingFormat:@"&%@=%@",
                   kFirebirdAppVersionKey, FirebirdDeviceInfo.appVersion];

    queryString = [FirebirdConnectionManager.sharedInstance appendChecksum:queryString];

    NSString* serverOutputFeedbackWidgetEndpoint = [FirebirdConnectionManager.sharedInstance.host stringByAppendingFormat:@"%@%@%@",
                                                    kFirebirdEndpointO,
                                                    kFirebirdEndpointFeedback,
                                                    kFirebirdEndpointWidget];

    if (queryString.length > kFirebirdGETRequestMaxLength || FirebirdConnectionManager.sharedInstance.alwaysUsePOST)
    {
        NSMutableURLRequest* request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:serverOutputFeedbackWidgetEndpoint]];
        request.HTTPMethod = @"POST";
        request.HTTPBody = [queryString cly_dataUTF8];
        return request.copy;
    }
    else
    {
        NSString* withQueryString = [serverOutputFeedbackWidgetEndpoint stringByAppendingFormat:@"?%@", queryString];
        NSURLRequest* request = [NSURLRequest requestWithURL:[NSURL URLWithString:withQueryString]];
        return request;
    }    
}

- (NSURL *)widgetDisplayURL:(NSString *)widgetID
{
    NSString* queryString = [FirebirdConnectionManager.sharedInstance queryEssentials];

    queryString = [queryString stringByAppendingFormat:@"&%@=%@&%@=%@",
                   kFirebirdFBKeyWidgetID, widgetID,
                   kFirebirdFBKeyAppVersion, FirebirdDeviceInfo.appVersion];
    
    queryString = [queryString stringByAppendingFormat:@"&%@=%@",
                   kFirebirdAppVersionKey, FirebirdDeviceInfo.appVersion];

    queryString = [FirebirdConnectionManager.sharedInstance appendChecksum:queryString];

    NSString* URLString = [NSString stringWithFormat:@"%@%@?%@",
                           FirebirdConnectionManager.sharedInstance.host,
                           kFirebirdEndpointFeedback,
                           queryString];

    return [NSURL URLWithString:URLString];
}

- (BOOL)isDeviceTargetedByWidget:(NSDictionary *)widgetInfo
{
    BOOL isTablet = UIDevice.currentDevice.userInterfaceIdiom == UIUserInterfaceIdiomPad;
    BOOL isPhone = UIDevice.currentDevice.userInterfaceIdiom == UIUserInterfaceIdiomPhone;
    BOOL isTabletTargeted = [widgetInfo[kFirebirdFBKeyTargetDevices][kFirebirdFBKeyTablet] boolValue];
    BOOL isPhoneTargeted = [widgetInfo[kFirebirdFBKeyTargetDevices][kFirebirdFBKeyPhone] boolValue];

    return ((isTablet && isTabletTargeted) || (isPhone && isPhoneTargeted));
}

- (void)recordRatingWidgetWithID:(NSString *)widgetID rating:(NSInteger)rating email:(NSString *)email comment:(NSString *)comment userCanBeContacted:(BOOL)userCanBeContacted
{
    if (!FirebirdConsentManager.sharedInstance.consentForFeedback)
        return;

    if (!widgetID.length)
        return;

    NSMutableDictionary* segmentation = NSMutableDictionary.new;
    segmentation[kFirebirdFBKeyPlatform] = FirebirdDeviceInfo.osName;
    segmentation[kFirebirdFBKeyAppVersion] = FirebirdDeviceInfo.appVersion;
    segmentation[kFirebirdFBKeyRating] = @(rating);
    segmentation[kFirebirdFBKeyWidgetID] = widgetID;
    segmentation[kFirebirdFBKeyEmail] = email;
    segmentation[kFirebirdFBKeyComment] = comment;
    segmentation[kFirebirdFBKeyContactMe] = @(userCanBeContacted);

    [Firebird.sharedInstance recordReservedEvent:kFirebirdReservedEventStarRating segmentation:segmentation];
}


#pragma mark - Feedbacks (Surveys, NPS)

- (void)getFeedbackWidgets:(void (^)(NSArray <FirebirdFeedbackWidget *> *feedbackWidgets, NSError *error))completionHandler
{
    if (!FirebirdServerConfig.sharedInstance.networkingEnabled)
    {
        CLY_LOG_D(@"'getFeedbackWidgets' is aborted: SDK Networking is disabled from server config!");
        return;
    }
    
    if (!FirebirdConsentManager.sharedInstance.consentForFeedback)
        return;

    if (FirebirdDeviceInfo.sharedInstance.isDeviceIDTemporary)
        return;

    NSURLSessionTask* task = [FirebirdCommon.sharedInstance.URLSession dataTaskWithRequest:[self feedbacksRequest] completionHandler:^(NSData* data, NSURLResponse* response, NSError* error)
    {
        NSDictionary *feedbacksResponse = nil;

        if (!error)
        {
            feedbacksResponse = [NSJSONSerialization JSONObjectWithData:data options:0 error:&error];
        }

        if (!error)
        {
            if (((NSHTTPURLResponse*)response).statusCode != 200)
            {
                NSMutableDictionary* userInfo = feedbacksResponse.mutableCopy;
                userInfo[NSLocalizedDescriptionKey] = @"Feedbacks general API error";
                error = [NSError errorWithDomain:kFirebirdErrorDomain code:CLYErrorFeedbacksGeneralAPIError userInfo:userInfo];
            }
        }

        if (error)
        {
            dispatch_async(dispatch_get_main_queue(), ^
            {
                if (completionHandler)
                    completionHandler(nil, error);
            });

            return;
        }

        NSMutableArray* feedbacks = NSMutableArray.new;
        NSArray* rawFeedbackObjects = feedbacksResponse[@"result"];
        for (NSDictionary * feedbackDict in rawFeedbackObjects)
        {
            FirebirdFeedbackWidget *feedback = [FirebirdFeedbackWidget createWithDictionary:feedbackDict];
            if (feedback)
                [feedbacks addObject:feedback];
        }

        dispatch_async(dispatch_get_main_queue(), ^
        {
            if (completionHandler)
                completionHandler([NSArray arrayWithArray:feedbacks], nil);
        });
    }];

    [task resume];
}

- (NSURLRequest *)feedbacksRequest
{
    NSString* queryString = [NSString stringWithFormat:@"%@=%@&%@=%@&%@=%@&%@=%@&%@=%@",
        kFirebirdQSKeyMethod, kFirebirdFBKeyFeedback,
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
}

- (void) presentNPS:(NSString *)nameIDorTag widgetCallback:(WidgetCallback) widgetCallback {
    CLY_LOG_D(@"Presenting NPS widget with nameIDorTag: %@ and WidgetCallback: %@", nameIDorTag, widgetCallback);
    [self presentFeedbackWidget:CLYFeedbackWidgetTypeNPS nameIDorTag:nameIDorTag widgetCallback:widgetCallback];
}

- (void) presentSurvey:(NSString *)nameIDorTag widgetCallback:(WidgetCallback) widgetCallback {
    CLY_LOG_D(@"Presenting Survey widget with nameIDorTag: %@ and WidgetCallback: %@", nameIDorTag, widgetCallback);
    [self presentFeedbackWidget:CLYFeedbackWidgetTypeSurvey nameIDorTag:nameIDorTag widgetCallback:widgetCallback];
}

- (void) presentRating:(NSString *)nameIDorTag widgetCallback:(WidgetCallback) widgetCallback {
    CLY_LOG_D(@"Presenting Rating widget with nameIDorTag: %@ and WidgetCallback: %@", nameIDorTag, widgetCallback);
    [self presentFeedbackWidget:CLYFeedbackWidgetTypeRating nameIDorTag:nameIDorTag widgetCallback:widgetCallback];
}


-(void)presentFeedbackWidget:(CLYFeedbackWidgetType)widgetType nameIDorTag:(NSString *)nameIDorTag  widgetCallback:(WidgetCallback) widgetCallback {
    [Firebird.sharedInstance getFeedbackWidgets:^(NSArray *feedbackWidgets, NSError *error) {
        if (error) {
            CLY_LOG_D(@"Getting widgets list failed. Error: %@", error);
            return;
        }
        
        CLY_LOG_D(@"Successfully retrieved feedback widgets. Total widgets count: %lu", (unsigned long)feedbackWidgets.count);
        
        NSPredicate *typePredicate = [NSPredicate predicateWithFormat:@"type == %@", widgetType];
        NSArray *filteredWidgets = [feedbackWidgets filteredArrayUsingPredicate:typePredicate];
        
        CLY_LOG_D(@"Filtered widgets count for type '%@': %lu", widgetType, (unsigned long)filteredWidgets.count);
        
        FirebirdFeedbackWidget *widgetToPresent = nil;
        
        if (nameIDorTag && nameIDorTag.length > 0) {
            for (FirebirdFeedbackWidget *feedbackWidget in filteredWidgets) {
                if ([nameIDorTag isEqualToString:feedbackWidget.name] ||
                    [nameIDorTag isEqualToString:feedbackWidget.ID] ||
                    [feedbackWidget.tags containsObject:nameIDorTag]) {
                    widgetToPresent = feedbackWidget;
                    CLY_LOG_D(@"Exact match found for nameIDorTag '%@'. Widget ID: %@, Name: %@", nameIDorTag, feedbackWidget.ID, feedbackWidget.name);
                    break;
                }
            }
        }
        
        if (!widgetToPresent && filteredWidgets.count > 0) {
            widgetToPresent = filteredWidgets.firstObject;
            CLY_LOG_D(@"No exact match found for nameIDorTag '%@'. Falling back to the first widget of type '%@'. Widget ID: %@, Name: %@", nameIDorTag, widgetType, widgetToPresent.ID, widgetToPresent.name);
        }
        
        if (widgetToPresent) {
            [widgetToPresent presentWithCallback:widgetCallback];
        } else {
            CLY_LOG_D(@"No feedback widget found for the specified type: %@", widgetType);
        }
    }];
}

#endif
@end
