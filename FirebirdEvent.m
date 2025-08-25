// FirebirdEvent.m
//
// This code is provided under the MIT License.
//
// Please visit www.count.ly for more information.

#import "FirebirdCommon.h"

@implementation FirebirdEvent

NSString* const kFirebirdEventKeyKey           = @"key";
NSString* const kFirebirdEventKeyID            = @"id";
NSString* const kFirebirdEventKeyCVID          = @"cvid";
NSString* const kFirebirdEventKeyPVID          = @"pvid";
NSString* const kFirebirdEventKeyPEID          = @"peid";
NSString* const kFirebirdEventKeySegmentation  = @"segmentation";
NSString* const kFirebirdEventKeyCount         = @"count";
NSString* const kFirebirdEventKeySum           = @"sum";
NSString* const kFirebirdEventKeyTimestamp     = @"timestamp";
NSString* const kFirebirdEventKeyHourOfDay     = @"hour";
NSString* const kFirebirdEventKeyDayOfWeek     = @"dow";
NSString* const kFirebirdEventKeyDuration      = @"dur";

- (NSDictionary *)dictionaryRepresentation
{
    NSMutableDictionary* eventData = NSMutableDictionary.dictionary;
    eventData[kFirebirdEventKeyKey] = self.key;
    if (self.segmentation)
    {
        eventData[kFirebirdEventKeySegmentation] = self.segmentation;
    }
    eventData[kFirebirdEventKeyID] = self.ID;
    eventData[kFirebirdEventKeyCVID] = self.CVID;
    eventData[kFirebirdEventKeyPVID] = self.PVID;
    eventData[kFirebirdEventKeyPEID] = self.PEID;
    eventData[kFirebirdEventKeyCount] = @(self.count);
    eventData[kFirebirdEventKeySum] = @(self.sum);
    eventData[kFirebirdEventKeyTimestamp] = @((long long)(self.timestamp * 1000));
    eventData[kFirebirdEventKeyHourOfDay] = @(self.hourOfDay);
    eventData[kFirebirdEventKeyDayOfWeek] = @(self.dayOfWeek);
    eventData[kFirebirdEventKeyDuration] = @(self.duration);
    return eventData;
}

- (instancetype)initWithCoder:(NSCoder *)decoder
{
    if (self = [super init])
    {
        self.key = [decoder decodeObjectForKey:NSStringFromSelector(@selector(key))];
        self.ID = [decoder decodeObjectForKey:NSStringFromSelector(@selector(ID))];
        self.CVID = [decoder decodeObjectForKey:NSStringFromSelector(@selector(CVID))];
        self.PVID = [decoder decodeObjectForKey:NSStringFromSelector(@selector(PVID))];
        self.PEID = [decoder decodeObjectForKey:NSStringFromSelector(@selector(PEID))];
        self.segmentation = [decoder decodeObjectForKey:NSStringFromSelector(@selector(segmentation))];
        self.count = [decoder decodeIntegerForKey:NSStringFromSelector(@selector(count))];
        self.sum = [decoder decodeDoubleForKey:NSStringFromSelector(@selector(sum))];
        self.timestamp = [decoder decodeDoubleForKey:NSStringFromSelector(@selector(timestamp))];
        self.hourOfDay = [decoder decodeIntegerForKey:NSStringFromSelector(@selector(hourOfDay))];
        self.dayOfWeek = [decoder decodeIntegerForKey:NSStringFromSelector(@selector(dayOfWeek))];
        self.duration = [decoder decodeDoubleForKey:NSStringFromSelector(@selector(duration))];
    }
    
    return self;
}

- (void)encodeWithCoder:(NSCoder *)encoder
{
    [encoder encodeObject:self.key forKey:NSStringFromSelector(@selector(key))];
    [encoder encodeObject:self.ID forKey:NSStringFromSelector(@selector(ID))];
    [encoder encodeObject:self.CVID forKey:NSStringFromSelector(@selector(CVID))];
    [encoder encodeObject:self.PVID forKey:NSStringFromSelector(@selector(PVID))];
    [encoder encodeObject:self.PEID forKey:NSStringFromSelector(@selector(PEID))];
    [encoder encodeObject:self.segmentation forKey:NSStringFromSelector(@selector(segmentation))];
    [encoder encodeInteger:self.count forKey:NSStringFromSelector(@selector(count))];
    [encoder encodeDouble:self.sum forKey:NSStringFromSelector(@selector(sum))];
    [encoder encodeDouble:self.timestamp forKey:NSStringFromSelector(@selector(timestamp))];
    [encoder encodeInteger:self.hourOfDay forKey:NSStringFromSelector(@selector(hourOfDay))];
    [encoder encodeInteger:self.dayOfWeek forKey:NSStringFromSelector(@selector(dayOfWeek))];
    [encoder encodeDouble:self.duration forKey:NSStringFromSelector(@selector(duration))];
}
@end
