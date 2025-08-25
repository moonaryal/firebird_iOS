//  ConfigCrashes.m
//
// This code is provided under the MIT License.
//
// Please visit www.count.ly for more information.

#import "FirebirdCrashesConfig.h"

@implementation FirebirdCrashesConfig

@synthesize crashFilterCallback = _crashFilterCallback;

- (void)setCrashFilterCallback:(BOOL (^)(FirebirdCrashData *))crashFilterCallback {
    if (_crashFilterCallback != crashFilterCallback) {
        _crashFilterCallback = [crashFilterCallback copy];
    }
}
@end
