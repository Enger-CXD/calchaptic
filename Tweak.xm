//
//  CalcHapticTweak.xm
//  给 iOS 自带计算器（Calculator.app）按键加入震动反馈
//  兼容 iOS 15 / 16（arm64 / arm64e，rootless / rootful）
//
//  编译：Theos（make package）
//  注入目标：com.apple.calculator
//

#import <UIKit/UIKit.h>
#import <AudioToolbox/AudioToolbox.h>
#import <substrate.h>

#pragma mark - 可调配置（也可改由 Preferences 读取）

// 总开关
static const BOOL  CH_DEFAULT_ENABLED = YES;
// 震动强度：0 = 轻(UIImpactFeedbackStyleLight)  1 = 中(Medium)  2 = 重(Heavy)
static const NSInteger CH_DEFAULT_LEVEL = 0;
// 两次震动最小间隔（秒），防止同一按键被多个 hook 点重复触发
static const NSTimeInterval CH_MIN_INTERVAL = 0.12;

typedef NS_ENUM(NSInteger, CHHapticLevel) {
    CHHapticLevelLight  = 0,
    CHHapticLevelMedium = 1,
    CHHapticLevelHeavy  = 2,
};

#pragma mark - 震动管理器

@interface CHHapticManager : NSObject
@property (nonatomic, assign, getter=isEnabled) BOOL enabled;
@property (nonatomic, assign) CHHapticLevel level;
@property (nonatomic, strong) UIImpactFeedbackGenerator *lightGen;
@property (nonatomic, strong) UIImpactFeedbackGenerator *mediumGen;
@property (nonatomic, strong) UIImpactFeedbackGenerator *heavyGen;
@property (nonatomic, assign) NSTimeInterval lastPlay;
+ (instancetype)sharedInstance;
- (void)play;
@end

@implementation CHHapticManager

+ (instancetype)sharedInstance {
    static dispatch_once_t onceToken;
    static CHHapticManager *instance = nil;
    dispatch_once(&onceToken, ^{
        instance = [[self alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _enabled = CH_DEFAULT_ENABLED;
        _level   = (CHHapticLevel)CH_DEFAULT_LEVEL;
        _lastPlay = 0;

        // 预留：从 NSUserDefaults 读取用户设置（接 Preferences 包时启用）
        // NSUserDefaults *defs = [[NSUserDefaults alloc] initWithSuiteName:@"com.example.calchaptic"];
        // _enabled = [defs boolForKey:@"enabled" ] ?: CH_DEFAULT_ENABLED;
        // _level   = (CHHapticLevel)[defs integerForKey:@"level"] ?: CH_DEFAULT_LEVEL;
    }
    return self;
}

- (UIImpactFeedbackGenerator *)generatorForLevel:(CHHapticLevel)level {
    switch (level) {
        case CHHapticLevelMedium:
            if (!_mediumGen) {
                _mediumGen = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
            }
            return _mediumGen;
        case CHHapticLevelHeavy:
            if (!_heavyGen) {
                _heavyGen = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleHeavy];
            }
            return _heavyGen;
        case CHHapticLevelLight:
        default:
            if (!_lightGen) {
                _lightGen = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
            }
            return _lightGen;
    }
}

- (void)play {
    if (!_enabled) return;

    NSTimeInterval now = [[NSDate date] timeIntervalSince1970];
    if (now - _lastPlay < CH_MIN_INTERVAL) return;   // 节流，避免双震
    _lastPlay = now;

    // iOS 10+ 优先使用 Core Haptic 反馈发生器；老系统降级为系统振动
    if (NSClassFromString(@"UIImpactFeedbackGenerator")) {
        UIImpactFeedbackGenerator *gen = [self generatorForLevel:_level];
        [gen prepare];
        [gen impactOccurred];
    } else {
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate);
    }
}

@end

#pragma mark - Hook 点
//
// 说明：不同 iOS 版本计算器内部类名可能不同。这里挂两层：
//   1) CALCButton（若存在）：手指按下即触发；
//   2) UIControl 兜底：类名以 CALC 开头的控件触发，兼容类名变化。
// 两层之间用 CH_MIN_INTERVAL 节流去重。
//

// 1) 计算器按钮类（iOS 常见内部类名 CALCButton）
%hook CALCButton

- (void)touchesBegan:(NSSet *)touches withEvent:(UIEvent *)event {
    %orig;
    [[CHHapticManager sharedInstance] play];
}

%end

// 2) 兜底：拦截所有控件的点击事件，仅对计算器内部控件生效
%hook UIControl

- (BOOL)sendAction:(SEL)action to:(id)target forEvent:(UIEvent *)event {
    BOOL ret = %orig;

    NSString *className = NSStringFromClass([self class]);
    if ([className hasPrefix:@"CALC"]) {
        // 已经是 CALCButton 时，touchesBegan 已触发，节流会自动跳过
        [[CHHapticManager sharedInstance] play];
    }
    return ret;
}

%end

#pragma mark - 加载入口

%ctor {
    // 预留：初始化时可在这里注册通知、读取设置等
    NSLog(@"[CalcHaptic] 震动插件已加载，enabled=%@ level=%ld",
          CHHapticManager.sharedInstance.isEnabled ? @"YES" : @"NO",
          (long)CHHapticManager.sharedInstance.level);
}
