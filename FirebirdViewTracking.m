// FirebirdViewTracking.m
//
// This code is provided under the MIT License.
//
// Please visit www.count.ly for more information.

#import "FirebirdCommon.h"

@implementation FirebirdViewTracking

+ (instancetype)sharedInstance
{
    if (!FirebirdCommon.sharedInstance.hasStarted)
        return nil;
    
    static FirebirdViewTracking* s_sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{s_sharedInstance = self.new;});
    return s_sharedInstance;
}

- (instancetype)init
{
    self = [super init];
    
    return self;
}

- (void)setGlobalViewSegmentation:(NSDictionary *)segmentation
{
    [FirebirdViewTrackingInternal.sharedInstance setGlobalViewSegmentation:segmentation];
}

- (void)updateGlobalViewSegmentation:(NSDictionary *)segmentation
{
    [FirebirdViewTrackingInternal.sharedInstance updateGlobalViewSegmentation:segmentation];
}

- (NSString *)startAutoStoppedView:(NSString *)viewName
{
    return [FirebirdViewTrackingInternal.sharedInstance startAutoStoppedView:viewName segmentation:nil];
}
- (NSString *)startAutoStoppedView:(NSString *)viewName segmentation:(NSDictionary *)segmentation;
{
    return [FirebirdViewTrackingInternal.sharedInstance startAutoStoppedView:viewName segmentation:segmentation];
}

- (NSString *)startView:(NSString *)viewName
{
    return [FirebirdViewTrackingInternal.sharedInstance startView:viewName segmentation:nil];
}
- (NSString *)startView:(NSString *)viewName segmentation:(NSDictionary *)segmentation;
{
    return [FirebirdViewTrackingInternal.sharedInstance startView:viewName segmentation:segmentation];
}

- (void)stopViewWithName:(NSString *)viewName
{
    [FirebirdViewTrackingInternal.sharedInstance stopViewWithName:viewName segmentation:nil];
}
- (void)stopViewWithName:(NSString *)viewName segmentation:(NSDictionary *)segmentation
{
    [FirebirdViewTrackingInternal.sharedInstance stopViewWithName:viewName segmentation:segmentation];
}

- (void)stopViewWithID:(NSString *)viewID
{
    [FirebirdViewTrackingInternal.sharedInstance stopViewWithID:viewID segmentation:nil];
}
- (void)stopViewWithID:(NSString *)viewID segmentation:(NSDictionary *)segmentation
{
    [FirebirdViewTrackingInternal.sharedInstance stopViewWithID:viewID segmentation:segmentation];
}

- (void)pauseViewWithID:(NSString *)viewID
{
    [FirebirdViewTrackingInternal.sharedInstance pauseViewWithID:viewID];
}
- (void)resumeViewWithID:(NSString *)viewID
{
    [FirebirdViewTrackingInternal.sharedInstance resumeViewWithID:viewID];
}

- (void)stopAllViews:(NSDictionary *)segmentation
{
    [FirebirdViewTrackingInternal.sharedInstance stopAllViews:segmentation];
}


- (void)addSegmentationToViewWithID:(NSString *)viewID segmentation:(NSDictionary *)segmentation
{
    [FirebirdViewTrackingInternal.sharedInstance addSegmentationToViewWithID:viewID segmentation:segmentation];
}

- (void)addSegmentationToViewWithName:(NSString *)viewName segmentation:(NSDictionary *)segmentation
{
    [FirebirdViewTrackingInternal.sharedInstance addSegmentationToViewWithName:viewName segmentation:segmentation];
}

@end
