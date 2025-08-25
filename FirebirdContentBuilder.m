// FirebirdContentBuilder.m
//
// This code is provided under the MIT License.
//
// Please visit www.count.ly for more information.

#import "FirebirdContentBuilder.h"
#import "FirebirdContentBuilderInternal.h"
#import "FirebirdCommon.h"

@implementation FirebirdContentBuilder
#if (TARGET_OS_IOS)
+ (instancetype)sharedInstance
{
    if (!FirebirdCommon.sharedInstance.hasStarted)
        return nil;
    
    static FirebirdContentBuilder* s_sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{s_sharedInstance = self.new;});
    return s_sharedInstance;
}

- (instancetype)init
{
    self = [super init];
    
    return self;
}

- (void)enterContentZone
{
    [self enterContentZone:@[]];
}

- (void)enterContentZone:(NSArray<NSString *> *)tags
{
    [FirebirdContentBuilderInternal.sharedInstance enterContentZone:tags];
}
- (void)exitContentZone
{
    [FirebirdContentBuilderInternal.sharedInstance exitContentZone];
}
- (void)changeContent:(NSArray<NSString *> *)tags
{
    [FirebirdContentBuilder.sharedInstance changeContent:tags];
}

#endif
@end
