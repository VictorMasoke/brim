// Loaded into /usr/bin/perl (an Apple platform binary that is still allowed
// to read MediaRemote). Streams now-playing state as JSON lines on stdout and
// accepts commands on stdin: toggle | next | prev | seek <seconds>.
#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>
#include <dlfcn.h>

typedef void (*MRGetInfo)(dispatch_queue_t, void (^)(NSDictionary *));
typedef void (*MRGetBool)(dispatch_queue_t, void (^)(BOOL));
typedef void (*MRGetPID)(dispatch_queue_t, void (^)(int));
typedef void (*MRRegister)(dispatch_queue_t);
typedef Boolean (*MRSend)(int, NSDictionary *);
typedef void (*MRSetElapsed)(double);

static MRGetInfo getInfo;
static MRGetBool getPlaying;
static MRGetPID getPID;
static MRSend sendCmd;
static MRSetElapsed setElapsed;
static dispatch_queue_t q;
static NSString *lastArtKey = nil;
static NSString *lastLine = nil;
static BOOL pending = NO;

static id val(NSDictionary *d, NSString *k) { return d[[@"kMRMediaRemoteNowPlayingInfo" stringByAppendingString:k]]; }

static void emitNow(void) {
    getInfo(q, ^(NSDictionary *info) {
        getPID(q, ^(int pid) {
            getPlaying(q, ^(BOOL playing) {
                NSMutableDictionary *o = [NSMutableDictionary dictionary];
                o[@"playing"] = @(playing);
                NSString *bundle = [NSRunningApplication runningApplicationWithProcessIdentifier:pid].bundleIdentifier;
                if (bundle) o[@"bundle"] = bundle;
                NSString *artKey = @"";
                NSData *art = nil;
                if (info) {
                    o[@"title"] = val(info, @"Title") ?: @"";
                    o[@"artist"] = val(info, @"Artist") ?: @"";
                    o[@"album"] = val(info, @"Album") ?: @"";
                    o[@"duration"] = val(info, @"Duration") ?: @0;
                    o[@"elapsed"] = val(info, @"ElapsedTime") ?: @0;
                    o[@"rate"] = val(info, @"PlaybackRate") ?: @0;
                    NSDate *ts = val(info, @"Timestamp");
                    o[@"timestamp"] = @((ts ?: [NSDate date]).timeIntervalSince1970);
                    art = val(info, @"ArtworkData");
                    if ([art isKindOfClass:[NSData class]] && art.length > 0)
                        artKey = [NSString stringWithFormat:@"%lu-%lu", (unsigned long)art.length, (unsigned long)art.hash];
                    else art = nil;
                }
                o[@"artKey"] = artKey;
                NSData *json = [NSJSONSerialization dataWithJSONObject:o options:0 error:nil];
                NSString *line = [[NSString alloc] initWithData:json encoding:NSUTF8StringEncoding];
                BOOL artChanged = ![artKey isEqualToString:lastArtKey ?: @"?"];
                if (!artChanged && [line isEqualToString:lastLine]) return;
                lastLine = line;
                if (artChanged) {
                    lastArtKey = artKey;
                    if (art) o[@"art"] = [art base64EncodedStringWithOptions:0];
                    json = [NSJSONSerialization dataWithJSONObject:o options:0 error:nil];
                }
                fwrite(json.bytes, 1, json.length, stdout);
                fputc('\n', stdout);
                fflush(stdout);
            });
        });
    });
}

static void emit(void) {
    if (pending) return;
    pending = YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 120 * NSEC_PER_MSEC), q, ^{ pending = NO; emitNow(); });
}

static void readCommands(void) {
    char buf[256];
    while (fgets(buf, sizeof buf, stdin)) {
        NSString *c = [[NSString stringWithUTF8String:buf] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if ([c isEqualToString:@"toggle"]) sendCmd(2, nil);
        else if ([c isEqualToString:@"next"]) sendCmd(4, nil);
        else if ([c isEqualToString:@"prev"]) sendCmd(5, nil);
        else if ([c hasPrefix:@"seek "]) setElapsed([[c substringFromIndex:5] doubleValue]);
        dispatch_async(q, ^{ emit(); });
    }
    exit(0); // parent app went away
}

void brim_stream(void) {
    void *h = dlopen("/System/Library/PrivateFrameworks/MediaRemote.framework/MediaRemote", RTLD_NOW);
    if (!h) exit(2);
    getInfo = (MRGetInfo)dlsym(h, "MRMediaRemoteGetNowPlayingInfo");
    getPlaying = (MRGetBool)dlsym(h, "MRMediaRemoteGetNowPlayingApplicationIsPlaying");
    getPID = (MRGetPID)dlsym(h, "MRMediaRemoteGetNowPlayingApplicationPID");
    sendCmd = (MRSend)dlsym(h, "MRMediaRemoteSendCommand");
    setElapsed = (MRSetElapsed)dlsym(h, "MRMediaRemoteSetElapsedTime");
    MRRegister reg = (MRRegister)dlsym(h, "MRMediaRemoteRegisterForNowPlayingNotifications");
    if (!getInfo || !getPlaying || !getPID || !sendCmd || !reg) exit(3);

    q = dispatch_queue_create("brim.media", DISPATCH_QUEUE_SERIAL);
    reg(q);
    NSArray *names = @[ @"kMRMediaRemoteNowPlayingInfoDidChangeNotification",
                        @"kMRMediaRemoteNowPlayingApplicationIsPlayingDidChangeNotification",
                        @"kMRMediaRemoteNowPlayingApplicationDidChangeNotification",
                        @"kMRMediaRemoteNowPlayingApplicationClientStateDidChange" ];
    for (NSString *n in names)
        [NSNotificationCenter.defaultCenter addObserverForName:n object:nil queue:nil
                                                    usingBlock:^(NSNotification *note) { dispatch_async(q, ^{ emit(); }); }];
    // Safety net for players that forget to post notifications.
    dispatch_source_t t = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, q);
    dispatch_source_set_timer(t, DISPATCH_TIME_NOW, 4 * NSEC_PER_SEC, 1 * NSEC_PER_SEC);
    dispatch_source_set_event_handler(t, ^{ emitNow(); });
    dispatch_resume(t);

    [NSThread detachNewThreadWithBlock:^{ readCommands(); }];
    [[NSRunLoop mainRunLoop] run];
}
