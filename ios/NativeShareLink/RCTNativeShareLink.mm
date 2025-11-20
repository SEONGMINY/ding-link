//
//  RCTNativeShareLink.m
//  ding
//
//  Created by creatrip1101 on 11/20/25.
//

#import "RCTNativeShareLink.h"

static NSString *const RCTNativeShareLinkAppGroup = @"group.com.minylee.dinglink";
static NSString *const RCTNativeShareLinkKey = @"pendingSharedLinks";

@interface RCTNativeShareLink()
@property (strong, nonatomic) NSUserDefaults *sharedDefaults;
@end

@implementation RCTNativeShareLink

- (id)init {
  if (self = [super init]) {
    _sharedDefaults = [[NSUserDefaults alloc] initWithSuiteName:RCTNativeShareLinkAppGroup];
  }
  return self;
}

- (std::shared_ptr<facebook::react::TurboModule>)getTurboModule:(const facebook::react::ObjCTurboModule::InitParams &)params {
  return std::make_shared<facebook::react::NativeShareLinkSpecJSI>(params);
}

- (void)getPendingSharedLinks:(RCTPromiseResolveBlock)resolve
                       reject:(RCTPromiseRejectBlock)reject {
  if (!self.sharedDefaults) {
    reject(@"ERROR", @"Failed to access App Group", nil);
    return;
  }
  
  NSArray *pending = [self.sharedDefaults arrayForKey:RCTNativeShareLinkKey];
  
  if (pending == nil) {
    resolve(@[]);
  } else {
    resolve(pending);
  }
}

- (void)clearPendingSharedLinks:(RCTPromiseResolveBlock)resolve
                         reject:(RCTPromiseRejectBlock)reject {
  if (!self.sharedDefaults) {
    reject(@"ERROR", @"Failed to access App Group", nil);
    return;
  }
  
  [self.sharedDefaults removeObjectForKey:RCTNativeShareLinkKey];
  [self.sharedDefaults synchronize];
  resolve(nil);
}

+ (NSString *)moduleName
{
  return @"NativeShareLink";
}

@end
