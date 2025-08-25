//  FirebirdSDKLimitsConfig.m
//
// This code is provided under the MIT License.
//
// Please visit www.count.ly for more information.

#import "FirebirdSDKLimitsConfig.h"
#import "FirebirdCommon.h"


const NSUInteger kFirebirdMaxKeyLength = 128;
const NSUInteger kFirebirdMaxValueSize = 256;
const NSUInteger kFirebirdMaxSegmentationValues = 100;
const NSUInteger kFirebirdMaxBreadcrumbCount = 100;
const NSUInteger kFirebirdMaxStackTraceLinesPerThread = 30;
const NSUInteger kFirebirdMaxStackTraceLineLength = 200;

@interface FirebirdSDKLimitsConfig ()
{
    NSUInteger _maxKeyLength;
    NSUInteger _maxValueSize;
    NSUInteger _maxSegmentationValues;
    NSUInteger _maxBreadcrumbCount;
    NSUInteger _maxStackTraceLinesPerThread;
    NSUInteger _maxStackTraceLineLength;
}
@end
@implementation FirebirdSDKLimitsConfig

- (instancetype)init
{
    if (self = [super init])
    {
        _maxKeyLength = kFirebirdMaxKeyLength;
        _maxValueSize = kFirebirdMaxValueSize;
        _maxSegmentationValues = kFirebirdMaxSegmentationValues;
        _maxBreadcrumbCount = kFirebirdMaxBreadcrumbCount;
        _maxStackTraceLinesPerThread = kFirebirdMaxStackTraceLinesPerThread;
        _maxStackTraceLineLength = kFirebirdMaxStackTraceLineLength;
    }
    
    return self;
}

- (void)setMaxKeyLength:(NSUInteger)maxKeyLength
{
    _maxKeyLength = maxKeyLength;
}

- (void)setMaxValueSize:(NSUInteger)maxValueSize
{
    _maxValueSize = maxValueSize;
}

- (void)setMaxSegmentationValues:(NSUInteger)maxSegmentationValues
{
    _maxSegmentationValues = maxSegmentationValues;
}

- (void)setMaxBreadcrumbCount:(NSUInteger)maxBreadcrumbCount
{
    _maxBreadcrumbCount = maxBreadcrumbCount;
}

- (void)setMaxStackTraceLineLength:(NSUInteger)maxStackTraceLineLength
{
    _maxStackTraceLineLength = maxStackTraceLineLength;
}

- (void)setMaxStackTraceLinesPerThread:(NSUInteger)maxStackTraceLinesPerThread
{
    _maxStackTraceLinesPerThread = maxStackTraceLinesPerThread;
}

- (NSUInteger)getMaxKeyLength
{
    return _maxKeyLength;
}

- (NSUInteger)getMaxValueSize
{
    return _maxValueSize;
}

- (NSUInteger)getMaxSegmentationValues
{
    return _maxSegmentationValues;
}

- (NSUInteger)getMaxBreadcrumbCount
{
    return _maxBreadcrumbCount;
}

- (NSUInteger)getMaxStackTraceLineLength
{
    return  _maxStackTraceLineLength;
}

- (NSUInteger)getMaxStackTraceLinesPerThread
{
    return  _maxStackTraceLinesPerThread;
}
@end
