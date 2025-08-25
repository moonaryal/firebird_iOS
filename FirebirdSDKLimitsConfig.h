// FirebirdSDKLimitsConfig.h
//
// This code is provided under the MIT License.
//
// Please visit www.count.ly for more information.


#import <Foundation/Foundation.h>

extern const NSUInteger kFirebirdMaxKeyLength;
extern const NSUInteger kFirebirdMaxValueSize;
extern const NSUInteger kFirebirdMaxBreadcrumbCount;
extern const NSUInteger kFirebirdMaxSegmentationValues;
extern const NSUInteger kFirebirdMaxStackTraceLineLength;
extern const NSUInteger kFirebirdMaxStackTraceLinesPerThread;


@interface FirebirdSDKLimitsConfig : NSObject

- (void)setMaxKeyLength:(NSUInteger)maxKeyLength;
- (void)setMaxValueSize:(NSUInteger)maxValueSize;
- (void)setMaxBreadcrumbCount:(NSUInteger)maxBreadcrumbCount;
- (void)setMaxSegmentationValues:(NSUInteger)maxSegmentationValues;
- (void)setMaxStackTraceLineLength:(NSUInteger)maxStackTraceLineLength;
- (void)setMaxStackTraceLinesPerThread:(NSUInteger)maxStackTraceLinesPerThread;

- (NSUInteger)getMaxKeyLength;
- (NSUInteger)getMaxValueSize;
- (NSUInteger)getMaxBreadcrumbCount;
- (NSUInteger)getMaxSegmentationValues;
- (NSUInteger)getMaxStackTraceLineLength;
- (NSUInteger)getMaxStackTraceLinesPerThread;


@end

