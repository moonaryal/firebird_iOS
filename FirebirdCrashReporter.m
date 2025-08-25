// FirebirdCrashReporter.m
//
// This code is provided under the MIT License.
//
// Please visit www.count.ly for more information.

#import "FirebirdCommon.h"
#import <mach-o/dyld.h>
#include <execinfo.h>

#if __has_include(<CrashReporter/CrashReporter.h>)
    #define Firebird_PLCRASHREPORTER_EXISTS true
    #import <CrashReporter/CrashReporter.h>
#else

#endif

NSString* const kFirebirdExceptionUserInfoBacktraceKey = @"kFirebirdExceptionUserInfoBacktraceKey";
NSString* const kFirebirdExceptionUserInfoSignalCodeKey = @"kFirebirdExceptionUserInfoSignalCodeKey";
NSString* const kFirebirdExceptionUserInfoSegmentationOverrideKey = @"kFirebirdExceptionUserInfoSegmentationOverrideKey";

NSString* const kFirebirdCRKeyBinaryImages      = @"_binary_images";
NSString* const kFirebirdCRKeyOS                = @"_os";
NSString* const kFirebirdCRKeyOSVersion         = @"_os_version";
NSString* const kFirebirdCRKeyDevice            = @"_device";
NSString* const kFirebirdCRKeyArchitecture      = @"_architecture";
NSString* const kFirebirdCRKeyResolution        = @"_resolution";
NSString* const kFirebirdCRKeyAppVersion        = @"_app_version";
NSString* const kFirebirdCRKeyAppBuild          = @"_app_build";
NSString* const kFirebirdCRKeyBuildUUID         = @"_build_uuid";
NSString* const kFirebirdCRKeyExecutableName    = @"_executable_name";
NSString* const kFirebirdCRKeyName              = @"_name";
NSString* const kFirebirdCRKeyType              = @"_type";
NSString* const kFirebirdCRKeyError             = @"_error";
NSString* const kFirebirdCRKeyNonfatal          = @"_nonfatal";
NSString* const kFirebirdCRKeyRAMCurrent        = @"_ram_current";
NSString* const kFirebirdCRKeyRAMTotal          = @"_ram_total";
NSString* const kFirebirdCRKeyDiskCurrent       = @"_disk_current";
NSString* const kFirebirdCRKeyDiskTotal         = @"_disk_total";
NSString* const kFirebirdCRKeyBattery           = @"_bat";
NSString* const kFirebirdCRKeyOrientation       = @"_orientation";
NSString* const kFirebirdCRKeyOnline            = @"_online";
NSString* const kFirebirdCRKeyRoot              = @"_root";
NSString* const kFirebirdCRKeyBackground        = @"_background";
NSString* const kFirebirdCRKeyRun               = @"_run";
NSString* const kFirebirdCRKeyCustom            = @"_custom";
NSString* const kFirebirdCRKeyLogs              = @"_logs";
NSString* const kFirebirdCRKeyPLCrash           = @"_plcrash";
NSString* const kFirebirdCRKeyImageLoadAddress  = @"la";
NSString* const kFirebirdCRKeyImageBuildUUID    = @"id";
NSString* const kFirebirdCRKeyOB                = @"_ob";


@interface FirebirdCrashReporter ()
@property (nonatomic) NSMutableArray* customCrashLogs;
@property (nonatomic) NSDateFormatter* dateFormatter;
@property (nonatomic) NSString* buildUUID;
@property (nonatomic) NSString* executableName;
#ifdef Firebird_PLCRASHREPORTER_EXISTS
@property (nonatomic) PLCrashReporter* crashReporter;
#endif
@end


@implementation FirebirdCrashReporter

+ (instancetype)sharedInstance
{
    if (!FirebirdCommon.sharedInstance.hasStarted)
        return nil;

    static FirebirdCrashReporter *s_sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{s_sharedInstance = self.new;});
    return s_sharedInstance;
}

- (instancetype)init
{
    if (self = [super init])
    {
        self.crashSegmentation = nil;
        self.customCrashLogs = NSMutableArray.new;
        self.dateFormatter = NSDateFormatter.new;
        self.dateFormatter.dateFormat = @"yyyy-MM-dd HH:mm:ss.SSS";
    }

    return self;
}

- (void)startCrashReporting
{
    if (!self.isEnabledOnInitialConfig)
        return;

    if (!FirebirdConsentManager.sharedInstance.consentForCrashReporting)
        return;

    if (self.shouldUsePLCrashReporter)
    {
#ifdef Firebird_PLCRASHREPORTER_EXISTS
        [self startPLCrashReporter];
#else
        [NSException raise:@"FirebirdPLCrashReporterDependencyNotFoundException" format:@"PLCrashReporter dependency can not be found in Project"];
#endif
        return;
    }

    NSSetUncaughtExceptionHandler(&FirebirdUncaughtExceptionHandler);

#if (TARGET_OS_IOS || TARGET_OS_VISION || TARGET_OS_TV || TARGET_OS_OSX)
    signal(SIGABRT, FirebirdSignalHandler);
    signal(SIGILL, FirebirdSignalHandler);
    signal(SIGSEGV, FirebirdSignalHandler);
    signal(SIGFPE, FirebirdSignalHandler);
    signal(SIGBUS, FirebirdSignalHandler);
    signal(SIGPIPE, FirebirdSignalHandler);
    signal(SIGTRAP, FirebirdSignalHandler);
#endif
}


- (void)stopCrashReporting
{
    if (!self.isEnabledOnInitialConfig)
        return;

    NSSetUncaughtExceptionHandler(NULL);

#if (TARGET_OS_IOS || TARGET_OS_VISION || TARGET_OS_TV || TARGET_OS_OSX)
    signal(SIGABRT, SIG_DFL);
    signal(SIGILL, SIG_DFL);
    signal(SIGSEGV, SIG_DFL);
    signal(SIGFPE, SIG_DFL);
    signal(SIGBUS, SIG_DFL);
    signal(SIGPIPE, SIG_DFL);
    signal(SIGTRAP, SIG_DFL);
#endif

    [self clearCrashLogs];
}

#ifdef Firebird_PLCRASHREPORTER_EXISTS

- (void)startPLCrashReporter
{
    PLCrashReporterSignalHandlerType type = self.shouldUseMachSignalHandler ? PLCrashReporterSignalHandlerTypeMach : PLCrashReporterSignalHandlerTypeBSD;
    PLCrashReporterConfig* config = [PLCrashReporterConfig.alloc initWithSignalHandlerType:type symbolicationStrategy:PLCrashReporterSymbolicationStrategyNone];

    self.crashReporter = [PLCrashReporter.alloc initWithConfiguration:config];

    if (self.crashReporter.hasPendingCrashReport)
        [self handlePendingCrashReport];
    else
        [FirebirdPersistency.sharedInstance deleteCustomCrashLogFile];

    [self.crashReporter enableCrashReporter];
}

- (void)handlePendingCrashReport
{
    NSError *error;

    NSData* crashData = [self.crashReporter loadPendingCrashReportDataAndReturnError:&error];
    if (!crashData)
    {
        CLY_LOG_W(@"Could not load crash report data: %@", error);
        return;
    }

    PLCrashReport *report = [PLCrashReport.alloc initWithData:crashData error:&error];
    if (!report)
    {
        CLY_LOG_W(@"Could not initialize crash report using data %@", error);
        return;
    }

    NSString* reportText = [PLCrashReportTextFormatter stringValueForCrashReport:report withTextFormat:PLCrashReportTextFormatiOS];

    NSMutableDictionary* crashReport = NSMutableDictionary.dictionary;
    crashReport[kFirebirdCRKeyError] = reportText;
    crashReport[kFirebirdCRKeyOS] = FirebirdDeviceInfo.osName;
    crashReport[kFirebirdCRKeyAppVersion] = report.applicationInfo.applicationVersion;
    crashReport[kFirebirdCRKeyPLCrash] = @YES;
    crashReport[kFirebirdCRKeyCustom] = [FirebirdPersistency.sharedInstance customCrashLogsFromFile];

    if (self.crashOccuredOnPreviousSessionCallback)
        self.crashOccuredOnPreviousSessionCallback(crashReport);

    BOOL shouldSend = YES;
    if (self.shouldSendCrashReportCallback)
    {
        CLY_LOG_D(@"shouldSendCrashReportCallback is set, asking it if the report should be sent or not.");
        shouldSend = self.shouldSendCrashReportCallback(crashReport);

        if (shouldSend)
            CLY_LOG_D(@"shouldSendCrashReportCallback returned YES, sending the report.");
        else
            CLY_LOG_D(@"shouldSendCrashReportCallback returned NO, not sending the report.");
    }

    if (shouldSend)
    {
        [FirebirdConnectionManager.sharedInstance sendCrashReport:[crashReport cly_JSONify] immediately:NO];
    }

    [FirebirdPersistency.sharedInstance deleteCustomCrashLogFile];
    [self.crashReporter purgePendingCrashReport];
}

#endif

- (void)recordException:(NSException *)exception isFatal:(BOOL)isFatal stackTrace:(NSArray *)stackTrace segmentation:(NSDictionary *)segmentation
{
    if (!FirebirdConsentManager.sharedInstance.consentForCrashReporting)
        return;

    if (stackTrace || segmentation)
    {
        NSMutableDictionary* userInfo = [NSMutableDictionary dictionaryWithDictionary:exception.userInfo];
        userInfo[kFirebirdExceptionUserInfoBacktraceKey] = stackTrace;
        if(segmentation) {
            NSDictionary* truncatedSegmentation = [segmentation cly_truncated:@"Exception segmentation"];
            NSDictionary* limitedSegmentation = [truncatedSegmentation cly_limited:@"Exception segmentation"];
            userInfo[kFirebirdExceptionUserInfoSegmentationOverrideKey] = limitedSegmentation.cly_filterSupportedDataTypes;
        }
        exception = [NSException exceptionWithName:exception.name reason:exception.reason userInfo:userInfo];
    }

    FirebirdExceptionHandler(exception, isFatal, false);
}

- (void)recordError:(NSString *)errorName isFatal:(BOOL)isFatal stackTrace:(NSArray *)stackTrace segmentation:(NSDictionary *)segmentation
{
    NSException* exception = [NSException exceptionWithName:@"Swift Error" reason:errorName userInfo:nil];
    [self recordException:exception isFatal:isFatal stackTrace:stackTrace segmentation:segmentation];
}

void FirebirdUncaughtExceptionHandler(NSException *exception)
{
    FirebirdExceptionHandler(exception, true, true);
}

void FirebirdExceptionHandler(NSException *exception, bool isFatal, bool isAutoDetect)
{
    NSArray* stackTrace = exception.userInfo[kFirebirdExceptionUserInfoBacktraceKey];
    if (!stackTrace)
        stackTrace = exception.callStackSymbols;
    
    NSString* stackTraceJoined = [stackTrace componentsJoinedByString:@"\n"];
    
    BOOL matchesFilter = NO;
    if (FirebirdCrashReporter.sharedInstance.crashFilter)
    {
        matchesFilter = [FirebirdCrashReporter.sharedInstance isMatchingFilter:stackTraceJoined] ||
        [FirebirdCrashReporter.sharedInstance isMatchingFilter:exception.description] ||
        [FirebirdCrashReporter.sharedInstance isMatchingFilter:exception.name];
    }
    
    NSMutableDictionary* custom = NSMutableDictionary.new;
    if (FirebirdCrashReporter.sharedInstance.crashSegmentation)
        [custom addEntriesFromDictionary:FirebirdCrashReporter.sharedInstance.crashSegmentation];
    
    NSDictionary* segmentationOverride = exception.userInfo[kFirebirdExceptionUserInfoSegmentationOverrideKey];
    if (segmentationOverride)
        [custom addEntriesFromDictionary:segmentationOverride];
    
    NSMutableDictionary* userInfo = exception.userInfo.mutableCopy;
    [userInfo removeObjectForKey:kFirebirdExceptionUserInfoBacktraceKey];
    [userInfo removeObjectForKey:kFirebirdExceptionUserInfoSignalCodeKey];
    [userInfo removeObjectForKey:kFirebirdExceptionUserInfoSegmentationOverrideKey];
    [custom addEntriesFromDictionary:userInfo];
    
    FirebirdCrashData* crashData = [FirebirdCrashReporter.sharedInstance prepareCrashDataWithError:stackTraceJoined name:exception.name description:exception.description isFatal:isFatal customSegmentation:custom];
    BOOL filterCrash = NO;
    if(FirebirdCrashReporter.sharedInstance.crashFilterCallback) {
        // Directly passing the callback as we are doing prviouslt with download variant
        filterCrash = FirebirdCrashReporter.sharedInstance.crashFilterCallback(crashData);
    }
    
    //NOTE: Do not send crash report if it is matching optional regex filter.
    if (matchesFilter || filterCrash)
    {
        CLY_LOG_D(@"Crash matches filter and it will not be processed.");
    }
    else
    {
        NSMutableDictionary* crashReport = [crashData.crashMetrics mutableCopy];
        crashReport[kFirebirdCRKeyError] = crashData.stackTrace;
        crashReport[kFirebirdCRKeyBinaryImages] = [FirebirdCrashReporter.sharedInstance binaryImagesForStackTrace:stackTrace];
        crashReport[kFirebirdCRKeyBuildUUID] = FirebirdCrashReporter.sharedInstance.buildUUID ?: @"";
        crashReport[kFirebirdCRKeyExecutableName] = FirebirdCrashReporter.sharedInstance.executableName ?: @"";
        crashReport[kFirebirdCRKeyName] = crashData.crashDescription;
        crashReport[kFirebirdCRKeyType] = crashData.name;
        crashReport[kFirebirdCRKeyNonfatal] = @(!crashData.fatal);
        
        [crashData calculateChangedFields];
        NSNumber *obValue = [crashData getChangedFieldsAsInt];
        if(obValue && [obValue intValue] > 0) {
            crashReport[kFirebirdCRKeyOB] = obValue;
        }
        
        if (crashData.crashSegmentation) {
            NSDictionary* truncatedCrashSegmentation = [crashData.crashSegmentation cly_truncated:@"Crash segmentation"];
            NSDictionary* limitedCrashSegmentation = [truncatedCrashSegmentation cly_limited:@"Crash segmentation"];
            crashReport[kFirebirdCRKeyCustom] = limitedCrashSegmentation;
        }
        
        if (crashData.breadcrumbs) {
            crashReport[kFirebirdCRKeyLogs] = [crashData.breadcrumbs componentsJoinedByString:@"\n"];
        }

        [FirebirdConnectionManager.sharedInstance sendCrashReport:[crashReport cly_JSONify] immediately:isAutoDetect];
    }

    if (isAutoDetect)
        [FirebirdCrashReporter.sharedInstance stopCrashReporting];
}

void FirebirdSignalHandler(int signalCode)
{
    const unsigned int kFirebirdStackFramesMax = 128;
    void *stack[kFirebirdStackFramesMax];
    NSInteger frameCount = backtrace(stack, kFirebirdStackFramesMax);
    char **lines = backtrace_symbols(stack, (int)frameCount);

    NSMutableArray *backtrace = [NSMutableArray arrayWithCapacity:frameCount];
    for (NSInteger i = 1; i < frameCount; i++)
    {
        if (lines[i] != NULL)
        {
            NSString *line = [NSString stringWithUTF8String:lines[i]];
            if (line)
                [backtrace addObject:line];
        }
    }

    free(lines);

    NSDictionary *userInfo = @{kFirebirdExceptionUserInfoSignalCodeKey: @(signalCode), kFirebirdExceptionUserInfoBacktraceKey: backtrace};
    NSString *reason = [NSString stringWithFormat:@"App terminated by SIG%@", [NSString stringWithUTF8String:sys_signame[signalCode]].uppercaseString];
    NSException *e = [NSException exceptionWithName:@"Fatal Signal" reason:reason userInfo:userInfo];

    FirebirdUncaughtExceptionHandler(e);
}

- (void)log:(NSString *)log
{
    if (!FirebirdConsentManager.sharedInstance.consentForCrashReporting)
        return;
    
    log = [log cly_truncatedValue:@"Custom Crash log"];

    if (self.shouldUsePLCrashReporter)
    {
        [FirebirdPersistency.sharedInstance writeCustomCrashLogToFile:log];
    }
    else
    {
        [self.customCrashLogs addObject:log];

        if (self.customCrashLogs.count > self.crashLogLimit)
            [self.customCrashLogs removeObjectAtIndex:0];
    }
}

- (void)clearCrashLogs
{
    if (self.shouldUsePLCrashReporter)
    {
        [FirebirdPersistency.sharedInstance deleteCustomCrashLogFile];
    }
    else
    {
        [self.customCrashLogs removeAllObjects];
    }
}

- (NSDictionary *)binaryImagesForStackTrace:(NSArray *)stackTrace
{
    NSMutableSet* binaryImagesInStack = NSMutableSet.new;
    for (NSString* line in stackTrace)
    {
        //NOTE: See _BACKTRACE_FORMAT in https://opensource.apple.com/source/Libc/Libc-498/gen/backtrace.c.auto.html
        NSRange rangeOfBinaryImageName = (NSRange){4, 35};
        if (line.length >= rangeOfBinaryImageName.location + rangeOfBinaryImageName.length)
        {
            NSString* binaryImageName = [line substringWithRange:rangeOfBinaryImageName];
            binaryImageName = [binaryImageName stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
            [binaryImagesInStack addObject:binaryImageName];
        }
    }

    NSMutableDictionary* binaryImages = NSMutableDictionary.new;

    uint32_t imageCount = _dyld_image_count();
    for (uint32_t i = 0; i < imageCount; i++)
    {
        const char* imageNameChar = _dyld_get_image_name(i);
        if (imageNameChar == NULL)
        {
            CLY_LOG_W(@"Image Name can not be retrieved!");
            continue;
        }

        NSString *imageName = [NSString stringWithUTF8String:imageNameChar].lastPathComponent;

        if (![binaryImagesInStack containsObject:imageName])
        {
            CLY_LOG_V(@"%s, imageName:[%@] is not in the stack trace, so it will be ignored!", __FUNCTION__, imageName);
            continue;
        }

        CLY_LOG_D(@"%s, imageName:[%@] is in the stack trace, so it will be used!", __FUNCTION__, imageName);

        const struct mach_header* imageHeader = _dyld_get_image_header(i);
        if (imageHeader == NULL)
        {
            CLY_LOG_W(@"Image Header can not be retrieved!");
            continue;
        }

        BOOL is64bit = imageHeader->magic == MH_MAGIC_64 || imageHeader->magic == MH_CIGAM_64;
        uintptr_t ptr = (uintptr_t)imageHeader + (is64bit ? sizeof(struct mach_header_64) : sizeof(struct mach_header));
        NSString* imageUUID = nil;

        for (uint32_t j = 0; j < imageHeader->ncmds; j++)
        {
            const struct segment_command_64* segCmd = (struct segment_command_64*)ptr;

            if (segCmd->cmd == LC_UUID)
            {
                const uint8_t* uuid = ((const struct uuid_command*)segCmd)->uuid;
                imageUUID = [NSUUID.alloc initWithUUIDBytes:uuid].UUIDString;
                break;
            }
            ptr += segCmd->cmdsize;
        }

        if (!imageUUID)
        {
            CLY_LOG_W(@"Image UUID can not be retrieved!");
            continue;
        }

        //NOTE: Include app's own build UUID directly in crash report object, as Firebird Server needs it for fast lookup
        if (imageHeader->filetype == MH_EXECUTE)
        {
            FirebirdCrashReporter.sharedInstance.buildUUID = imageUUID;
            FirebirdCrashReporter.sharedInstance.executableName = imageName;
        }

        NSString *imageLoadAddress = [NSString stringWithFormat:@"0x%llX", (uint64_t)imageHeader];

        binaryImages[imageName] = @{kFirebirdCRKeyImageLoadAddress: imageLoadAddress, kFirebirdCRKeyImageBuildUUID: imageUUID};
    }

    return [NSDictionary dictionaryWithDictionary:binaryImages];
}

- (BOOL)isMatchingFilter:(NSString *)string
{
    if (!self.crashFilter)
        return NO;

    NSUInteger numberOfMatches = [self.crashFilter numberOfMatchesInString:string options:0 range:(NSRange){0, string.length}];

    if (numberOfMatches == 0)
        return NO;

    return YES;
}

-(void) setCrashSegmentation:(NSDictionary<NSString *, NSString *>*) crashSegmentation
{
    NSDictionary* truncatedSegmentation = [crashSegmentation cly_truncated:@"Crash segmentation"];
    _crashSegmentation = [truncatedSegmentation cly_limited:@"Crash segmentation"];
}

- (FirebirdCrashData *)prepareCrashDataWithError:(NSString *)error name:(NSString *)name description:(NSString *)description isFatal:(BOOL)isFatal customSegmentation:(NSMutableDictionary *)customSegmentation {
    if(error == nil) {
        CLY_LOG_W(@"Error must not be nil");
    }
    
    NSDictionary* truncatedSegmentation = [customSegmentation cly_truncated:@"Exception segmentation"];
    NSDictionary* limitedSegmentation = [truncatedSegmentation cly_limited:@"[FirebirdCrashReporter] prepareCrashData"];
    
    return [[FirebirdCrashData alloc] initWithStackTrace:error name:name description:description crashSegmentation:limitedSegmentation breadcrumbs:self.customCrashLogs crashMetrics:[self getCrashMetrics] fatal:isFatal];
}

- (NSMutableDictionary*)getCrashMetrics
{
    const NSInteger kCLYMebibit = 1048576;
    NSMutableDictionary* crashReport = NSMutableDictionary.dictionary;
    
    crashReport[kFirebirdCRKeyOS] = FirebirdDeviceInfo.osName;
    crashReport[kFirebirdCRKeyOSVersion] = FirebirdDeviceInfo.osVersion;
    crashReport[kFirebirdCRKeyDevice] = FirebirdDeviceInfo.device;
    crashReport[kFirebirdCRKeyArchitecture] = FirebirdDeviceInfo.architecture;
    crashReport[kFirebirdCRKeyResolution] = FirebirdDeviceInfo.resolution;
    crashReport[kFirebirdCRKeyAppVersion] = FirebirdDeviceInfo.appVersion;
    crashReport[kFirebirdCRKeyAppBuild] = FirebirdDeviceInfo.appBuild;
   
    crashReport[kFirebirdCRKeyRAMCurrent] = @((FirebirdDeviceInfo.totalRAM - FirebirdDeviceInfo.freeRAM) / kCLYMebibit);
    crashReport[kFirebirdCRKeyRAMTotal] = @(FirebirdDeviceInfo.totalRAM / kCLYMebibit);
    crashReport[kFirebirdCRKeyDiskCurrent] = @((FirebirdDeviceInfo.totalDisk - FirebirdDeviceInfo.freeDisk) / kCLYMebibit);
    crashReport[kFirebirdCRKeyDiskTotal] = @(FirebirdDeviceInfo.totalDisk / kCLYMebibit);
    NSInteger batteryLevel = FirebirdDeviceInfo.batteryLevel;
    // We will add battery level only if there is a valid value.
    if (batteryLevel >= 0)
    {
        crashReport[kFirebirdCRKeyBattery] = @(batteryLevel);
    }
    crashReport[kFirebirdCRKeyOrientation] = FirebirdDeviceInfo.orientation;
    crashReport[kFirebirdCRKeyOnline] = @((FirebirdDeviceInfo.connectionType) ? 1 : 0 );
    crashReport[kFirebirdCRKeyRoot] = @(FirebirdDeviceInfo.isJailbroken);
    crashReport[kFirebirdCRKeyBackground] = @(FirebirdDeviceInfo.isInBackground);
    crashReport[kFirebirdCRKeyRun] = @(FirebirdCommon.sharedInstance.timeSinceLaunch);
    
    return crashReport;
}

@end



#if (TARGET_OS_OSX)
@implementation CLYExceptionHandlingApplication

- (void)reportException:(NSException *)exception
{
    [super reportException:exception];

    //NOTE: Custom UncaughtExceptionHandler is called with an irrelevant stack trace, not the original crash call stack trace.
    //NOTE: And system's own UncaughtExceptionHandler handles the exception by just printing it to the Console.
    //NOTE: So, we intercept the exception here and record manually.
    [FirebirdCrashReporter.sharedInstance recordException:exception isFatal:NO stackTrace:nil segmentation:nil];
}

- (void)sendEvent:(NSEvent *)theEvent
{
    //NOTE: Exceptions caused by UI related events (which run on main thread by default) seem to not trigger reportException: method.
    //NOTE: So, we execute sendEvent: in a try-catch block to catch them.

    @try
    {
        [super sendEvent:theEvent];
    }
    @catch (NSException *exception)
    {
        [self reportException:exception];
    }
}

@end
#endif
