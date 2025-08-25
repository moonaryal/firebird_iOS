// ConfigCrashes.h
//
// This code is provided under the MIT License.
//
// Please visit www.count.ly for more information.


#import <Foundation/Foundation.h>
#import "FirebirdCrashData.h"

@interface FirebirdCrashesConfig : NSObject

@property (nonatomic, copy)  BOOL (^crashFilterCallback)(FirebirdCrashData *);
- (void)setCrashFilterCallback:(BOOL (^)(FirebirdCrashData *))crashFilterCallback;

@end
