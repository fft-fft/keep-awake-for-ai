#import "KAAnalytics.h"
#import "KAAnalyticsConfig.h"

@implementation KAAnalytics

+ (NSURLSession *)session {
    static NSURLSession *session;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSURLSessionConfiguration *configuration = [NSURLSessionConfiguration ephemeralSessionConfiguration];
        configuration.timeoutIntervalForRequest = 15;
        configuration.timeoutIntervalForResource = 20;
        NSOperationQueue *queue = [NSOperationQueue new];
        queue.maxConcurrentOperationCount = 1;
        session = [NSURLSession sessionWithConfiguration:configuration delegate:nil delegateQueue:queue];
    });
    return session;
}

+ (NSString *)installIdentifier {
    NSString *root = NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory, NSUserDomainMask, YES).firstObject;
    NSString *fresh = [NSUUID UUID].UUIDString;
    if (root.length == 0) return fresh;
    NSString *directory = [root stringByAppendingPathComponent:@"com.fftfft.keepawake"];
    NSString *path = [directory stringByAppendingPathComponent:@"install-id"];
    NSString *existing = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
    existing = [existing stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (existing.length > 0 && [[NSUUID alloc] initWithUUIDString:existing]) return existing;

    NSFileManager *files = NSFileManager.defaultManager;
    [files createDirectoryAtPath:directory withIntermediateDirectories:YES attributes:@{NSFilePosixPermissions: @0700} error:nil];
    NSError *error = nil;
    BOOL wrote = [fresh writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:&error];
    if (!wrote) return fresh;
    [files setAttributes:@{NSFilePosixPermissions: @0600} ofItemAtPath:path error:nil];
    return fresh;
}

+ (NSString *)appVersion {
    id version = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
    if ([version isKindOfClass:NSString.class] && [(NSString *)version length] > 0) return version;
    return @"unknown";
}

+ (NSString *)probeMarker {
    NSDateFormatter *formatter = [NSDateFormatter new];
    formatter.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    formatter.timeZone = [NSTimeZone timeZoneWithName:@"UTC"];
    formatter.dateFormat = @"yyyyMMdd'T'HHmmss'Z'";
    return [@"ka-" stringByAppendingString:[formatter stringFromDate:[NSDate date]]];
}

+ (NSDictionary *)payloadForEvent:(NSString *)event marker:(NSString *)marker extra:(NSDictionary *)extra key:(NSString *)key {
    NSOperatingSystemVersion version = NSProcessInfo.processInfo.operatingSystemVersion;
    NSString *os = [NSString stringWithFormat:@"%ld.%ld.%ld", (long)version.majorVersion, (long)version.minorVersion, (long)version.patchVersion];
#if defined(__arm64__)
    NSString *arch = @"arm64";
#elif defined(__x86_64__)
    NSString *arch = @"x86_64";
#else
    NSString *arch = @"unknown";
#endif
    NSString *appVersion = [self appVersion];
    NSMutableDictionary *properties = [@{
        @"$process_person_profile": @NO,
        @"$lib": @"keep-awake-mac",
        @"$lib_version": appVersion,
        @"product": @"keep-awake",
        @"surface": @"mac",
        @"app_version": appVersion,
        @"os_version": os,
        @"arch": arch,
    } mutableCopy];
    if (marker.length > 0) properties[@"probe_marker"] = marker;
    if (extra.count > 0) [properties addEntriesFromDictionary:extra];

    NSISO8601DateFormatter *iso = [NSISO8601DateFormatter new];
    iso.formatOptions = NSISO8601DateFormatWithInternetDateTime | NSISO8601DateFormatWithFractionalSeconds;
    iso.timeZone = [NSTimeZone timeZoneWithName:@"UTC"];
    return @{
        @"api_key": key,
        @"event": event,
        @"distinct_id": [self installIdentifier],
        @"properties": properties,
        @"timestamp": [iso stringFromDate:[NSDate date]],
    };
}

+ (NSString *)redacted:(NSString *)text {
    if (text.length == 0) return @"";
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:@"phc_[A-Za-z0-9]+" options:0 error:nil];
    if (!regex) return text;
    return [regex stringByReplacingMatchesInString:text options:0 range:NSMakeRange(0, text.length) withTemplate:@"phc_redacted"];
}

+ (long)sendEvent:(NSString *)event marker:(NSString *)marker extra:(NSDictionary *)extra wait:(BOOL)wait {
#if !KA_POSTHOG_ENABLED
    (void)event;
    (void)marker;
    (void)extra;
    (void)wait;
    return 0;
#else
    NSString *key = KA_POSTHOG_KEY;
    NSString *host = KA_POSTHOG_HOST;
    if (![key hasPrefix:@"phc_"] || ![host isEqualToString:@"https://us.i.posthog.com"]) return -2;
    NSDictionary *payload = [self payloadForEvent:event marker:marker extra:extra key:key];
    NSError *error = nil;
    NSData *body = [NSJSONSerialization dataWithJSONObject:payload options:0 error:&error];
    if (!body || error) return -3;
    NSURL *url = [NSURL URLWithString:@"https://us.i.posthog.com/capture/"];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
    request.HTTPMethod = @"POST";
    [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    [request setValue:[NSString stringWithFormat:@"KeepAwake/%@", [self appVersion]] forHTTPHeaderField:@"User-Agent"];
    request.HTTPBody = body;

    if (!wait) {
        [[[self session] dataTaskWithRequest:request] resume];
        return 0;
    }

    dispatch_semaphore_t gate = dispatch_semaphore_create(0);
    __block long status = -1;
    __block NSString *snippet = nil;
    NSURLSessionDataTask *task = [[self session] dataTaskWithRequest:request
                                                   completionHandler:^(NSData *data, NSURLResponse *response, NSError *taskError) {
        if ([response isKindOfClass:NSHTTPURLResponse.class]) {
            status = [(NSHTTPURLResponse *)response statusCode];
        }
        if (taskError && status < 0) snippet = taskError.localizedDescription;
        else if (data.length > 0 && data.length < 400) {
            snippet = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
        }
        dispatch_semaphore_signal(gate);
    }];
    [task resume];
    long waitResult = dispatch_semaphore_wait(gate, dispatch_time(DISPATCH_TIME_NOW, 20 * NSEC_PER_SEC));
    if (waitResult != 0) return -1;
    if (status < 200 || status >= 300) {
        fprintf(stderr, "posthog_error event=%s http=%ld body=%s\n",
                event.UTF8String,
                status,
                [self redacted:snippet].UTF8String);
    }
    return status;
#endif
}

+ (void)captureAppOpened {
    [self sendEvent:@"mac_app_opened" marker:nil extra:nil wait:NO];
}

+ (void)captureSessionStarted:(NSString *)kind {
    NSString *sessionKind = kind.length > 0 ? kind : @"unknown";
    [self sendEvent:@"session_started" marker:nil extra:@{ @"session_kind": sessionKind } wait:NO];
}

+ (int)runProbe {
#if !KA_POSTHOG_ENABLED
    fprintf(stderr, "posthog disabled\n");
    return 2;
#else
    NSString *marker = [self probeMarker];
    long probe = [self sendEvent:@"keep_awake_posthog_probe" marker:marker extra:nil wait:YES];
    long opened = [self sendEvent:@"mac_app_opened" marker:marker extra:nil wait:YES];
    long started = [self sendEvent:@"session_started" marker:marker extra:@{ @"session_kind": @"probe" } wait:YES];
    fprintf(stderr, "posthog marker=%s probe_http=%ld opened_http=%ld session_http=%ld\n",
            marker.UTF8String, probe, opened, started);
    if (probe >= 200 && probe < 300 && opened >= 200 && opened < 300 && started >= 200 && started < 300) return 0;
    return 1;
#endif
}

@end
