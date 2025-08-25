//  FirebirdContentConfig.m
//
// This code is provided under the MIT License.
//
// Please visit www.count.ly for more information.

#import "FirebirdCommon.h"

@interface FirebirdContentConfig ()
#if (TARGET_OS_IOS)
@property (nonatomic) ContentCallback contentCallback;
@property (nonatomic) NSUInteger zoneTimerInterval;
#endif
@end

@implementation FirebirdContentConfig

- (instancetype)init
{
    if (self = [super init])
    {
    }
    
    return self;
}

#if (TARGET_OS_IOS)
-(void)setGlobalContentCallback:(ContentCallback) callback
{
    _contentCallback = callback;
}

- (ContentCallback) getGlobalContentCallback
{
    return _contentCallback;
}


-(void)setZoneTimerInterval:(NSUInteger)zoneTimerIntervalSeconds
{
    if (zoneTimerIntervalSeconds > 15) {
        _zoneTimerInterval = zoneTimerIntervalSeconds;
    }
}

- (NSUInteger) getZoneTimerInterval
{
    return _zoneTimerInterval;
}
#endif

@end
