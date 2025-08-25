//  FirebirdFeedbacks.m
//
// This code is provided under the MIT License.
//
// Please visit www.count.ly for more information.
//

#import "FirebirdFeedbacks.h"
#import "FirebirdCommon.h"

@implementation FirebirdFeedbacks
#if (TARGET_OS_IOS)
+ (instancetype)sharedInstance
{
    if (!FirebirdCommon.sharedInstance.hasStarted)
        return nil;
    
    static FirebirdFeedbacks* s_sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{s_sharedInstance = self.new;});
    return s_sharedInstance;
}

- (instancetype)init
{
    self = [super init];
    
    return self;
}

- (void)enterContentZone:(NSArray<NSString *> *)tags
{
    [FirebirdContentBuilderInternal.sharedInstance enterContentZone:tags];
}

- (void)presentNPS {
    [self presentNPS:nil widgetCallback:nil];
}

- (void)presentNPS:(NSString *)nameIDorTag {
    [self presentNPS:nameIDorTag widgetCallback:nil];
}

- (void) presentNPS:(NSString *)nameIDorTag widgetCallback:(WidgetCallback) widgetCallback {
    [FirebirdFeedbacksInternal.sharedInstance presentNPS:nameIDorTag widgetCallback:widgetCallback];
}

- (void)presentSurvey {
    [self presentSurvey:nil widgetCallback:nil];
}

- (void)presentSurvey:(NSString *)nameIDorTag {
    [self presentSurvey:nameIDorTag widgetCallback:nil];
}

- (void) presentSurvey:(NSString *)nameIDorTag widgetCallback:(WidgetCallback) widgetCallback {
    [FirebirdFeedbacksInternal.sharedInstance presentSurvey:nameIDorTag widgetCallback:widgetCallback];
}

- (void)presentRating {
    [self presentRating:nil widgetCallback:nil];
}

- (void)presentRating:(NSString *)nameIDorTag {
    [self presentRating:nameIDorTag widgetCallback:nil];
}

- (void) presentRating:(NSString *)nameIDorTag widgetCallback:(WidgetCallback) widgetCallback {
    [FirebirdFeedbacksInternal.sharedInstance presentRating:nameIDorTag widgetCallback:widgetCallback];
}

- (void)getAvailableFeedbackWidgets:(void (^)(NSArray <FirebirdFeedbackWidget *> *feedbackWidgets, NSError * error))completionHandler
{
    CLY_LOG_I(@"%s %@", __FUNCTION__, completionHandler);
    [FirebirdFeedbacksInternal.sharedInstance getFeedbackWidgets:completionHandler];
}
#endif
@end
