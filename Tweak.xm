#import <UIKit/UIKit.h>

#define PREF_ENABLED @"CalcVibe_Enabled"
#define PREF_LEVEL   @"CalcVibe_Level"

static UIImpactFeedbackGenerator *gFeedback = nil;
static BOOL gPanelOpen = NO;
static BOOL gSetupDone = NO;

#pragma mark - 偏好读写

static BOOL CalcVibeEnabled(void) {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    if ([d objectForKey:PREF_ENABLED] == nil) return YES; // 默认开启
    return [d boolForKey:PREF_ENABLED];
}
static NSInteger CalcVibeLevel(void) {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    if ([d objectForKey:PREF_LEVEL] == nil) return 1; // 默认中档
    NSInteger l = [d integerForKey:PREF_LEVEL];
    if (l < 0) l = 0;
    if (l > 2) l = 2;
    return l;
}
static CGFloat CalcVibeIntensity(void) {
    switch (CalcVibeLevel()) {
        case 0: return 0.35; // 弱
        case 1: return 0.65; // 中
        default: return 1.0; // 强
    }
}

#pragma mark - 震动触发（主线程调用）

static void CalcVibeFire(void) {
    if (!CalcVibeEnabled()) return;
    if (!gFeedback) gFeedback = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
    [gFeedback prepare];
    if ([gFeedback respondsToSelector:@selector(impactOccurredWithIntensity:)]) {
        [gFeedback impactOccurredWithIntensity:CalcVibeIntensity()];
    } else {
        [gFeedback impactOccurred];
    }
}

#pragma mark - 设置面板

@interface CalcVibeOverlay : UIView
@property (nonatomic, strong) UIView *panel;
@property (nonatomic, strong) UISwitch *enableSwitch;
@property (nonatomic, strong) UISegmentedControl *levelControl;
@end

@implementation CalcVibeOverlay

- (instancetype)initWithFrame:(CGRect)frame {
    if (self = [super initWithFrame:frame]) {
        self.backgroundColor = [UIColor colorWithWhite:0 alpha:0.45];
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;

        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onBackgroundTap:)];
        [self addGestureRecognizer:tap];

        CGFloat pw = 280, ph = 260;
        UIView *panel = [[UIView alloc] initWithFrame:CGRectMake((frame.size.width-pw)/2, (frame.size.height-ph)/2, pw, ph)];
        panel.backgroundColor = [UIColor secondarySystemBackgroundColor];
        panel.layer.cornerRadius = 16;
        panel.layer.masksToBounds = YES;
        panel.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
        [self addSubview:panel];
        self.panel = panel;

        UITapGestureRecognizer *panelTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onPanelTap:)];
        [panel addGestureRecognizer:panelTap];

        UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(0, 20, pw, 30)];
        title.text = @"按键震动";
        title.textAlignment = NSTextAlignmentCenter;
        title.font = [UIFont boldSystemFontOfSize:20];
        [panel addSubview:title];

        UILabel *enableLabel = [[UILabel alloc] initWithFrame:CGRectMake(24, 70, 150, 30)];
        enableLabel.text = @"启用震动";
        enableLabel.font = [UIFont systemFontOfSize:17];
        [panel addSubview:enableLabel];

        UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(pw-24-51, 68, 51, 31)];
        sw.on = CalcVibeEnabled();
        [sw addTarget:self action:@selector(onSwitchChanged:) forControlEvents:UIControlEventValueChanged];
        [panel addSubview:sw];
        self.enableSwitch = sw;

        UILabel *levelLabel = [[UILabel alloc] initWithFrame:CGRectMake(24, 120, 200, 30)];
        levelLabel.text = @"震动强度";
        levelLabel.font = [UIFont systemFontOfSize:17];
        [panel addSubview:levelLabel];

        UISegmentedControl *seg = [[UISegmentedControl alloc] initWithItems:@[@"弱", @"中", @"强"]];
        seg.frame = CGRectMake(24, 156, pw-48, 36);
        seg.selectedSegmentIndex = CalcVibeLevel();
        seg.enabled = sw.on;
        seg.alpha = sw.on ? 1.0 : 0.4;
        [seg addTarget:self action:@selector(onSegmentChanged:) forControlEvents:UIControlEventValueChanged];
        [panel addSubview:seg];
        self.levelControl = seg;

        UIButton *doneBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        doneBtn.frame = CGRectMake(24, ph-56, pw-48, 40);
        [doneBtn setTitle:@"完成" forState:UIControlStateNormal];
        doneBtn.titleLabel.font = [UIFont boldSystemFontOfSize:17];
        doneBtn.backgroundColor = [UIColor systemBlueColor];
        [doneBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        doneBtn.layer.cornerRadius = 10;
        [doneBtn addTarget:self action:@selector(onDone:) forControlEvents:UIControlEventTouchUpInside];
        [panel addSubview:doneBtn];
    }
    return self;
}

- (void)onBackgroundTap:(UITapGestureRecognizer *)g { [self dismiss]; }
- (void)onPanelTap:(UITapGestureRecognizer *)g { /* 吞掉，防止穿透关闭 */ }

- (void)onSwitchChanged:(UISwitch *)sw {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d setBool:sw.on forKey:PREF_ENABLED];
    [d synchronize];
    self.levelControl.enabled = sw.on;
    self.levelControl.alpha = sw.on ? 1.0 : 0.4;
    [self previewVibe];
}
- (void)onSegmentChanged:(UISegmentedControl *)seg {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d setInteger:seg.selectedSegmentIndex forKey:PREF_LEVEL];
    [d synchronize];
    [self previewVibe];
}
- (void)previewVibe {
    CalcVibeFire();
}
- (void)onDone:(UIButton *)b { [self dismiss]; }
- (void)dismiss {
    gPanelOpen = NO;
    [UIView animateWithDuration:0.2 animations:^{
        self.alpha = 0;
    } completion:^(BOOL finished) {
        [self removeFromSuperview];
        [[NSNotificationCenter defaultCenter] postNotificationName:@"CalcVibeOverlayGone" object:nil];
    }];
}
@end

#pragma mark - 窗口查找（iOS 13+，避免已废弃的 keyWindow）

static UIWindow *CalcVibeKeyWindow(void) {
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) continue;
        UIWindowScene *ws = (UIWindowScene *)scene;
        for (UIWindow *win in ws.windows) {
            if (win.isKeyWindow) return win;
        }
    }
    return nil;
}

#pragma mark - 管理器

@interface CalcVibeManager : NSObject
@property (nonatomic, strong) UIButton *gearButton;
@property (nonatomic, strong) CalcVibeOverlay *overlay;
+ (instancetype)shared;
- (void)installInWindow:(UIWindow *)window;
- (void)showSettings;
@end

@implementation CalcVibeManager

+ (instancetype)shared {
    static CalcVibeManager *m = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        m = [CalcVibeManager new];
        [[NSNotificationCenter defaultCenter] addObserver:m
                                                 selector:@selector(onOverlayGone)
                                                     name:@"CalcVibeOverlayGone"
                                                   object:nil];
    });
    return m;
}

- (void)onOverlayGone {
    self.overlay = nil;
}

- (void)installInWindow:(UIWindow *)window {
    if (self.gearButton) return;
    CGFloat size = 44;
    CGFloat x = window.bounds.size.width - size - 12;
    CGFloat y = window.safeAreaInsets.top + 8;
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
    btn.frame = CGRectMake(x, y, size, size);
    btn.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleBottomMargin;
    btn.tag = 9999; // 震动 Hook 里排除自己
    [btn setTitle:@"⚙️" forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont systemFontOfSize:26];
    btn.backgroundColor = [UIColor colorWithWhite:0.5 alpha:0.35];
    btn.layer.cornerRadius = size/2;
    [btn addTarget:self action:@selector(showSettings) forControlEvents:UIControlEventTouchUpInside];
    [window addSubview:btn];
    self.gearButton = btn;
}

- (void)showSettings {
    if (self.overlay) return;
    UIWindow *w = self.gearButton.window ?: CalcVibeKeyWindow();
    if (!w) return;
    gPanelOpen = YES;
    CalcVibeOverlay *ov = [[CalcVibeOverlay alloc] initWithFrame:w.bounds];
    ov.alpha = 0;
    [w addSubview:ov];
    self.overlay = ov;
    [UIView animateWithDuration:0.2 animations:^{ ov.alpha = 1; }];
}
@end

#pragma mark - Hook

%hook UIViewController

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    if (!gSetupDone && self.view.window) {
        NSString *bid = [[NSBundle mainBundle] bundleIdentifier];
        if ([bid isEqualToString:@"com.apple.calculator"]) {
            gSetupDone = YES;
            [[CalcVibeManager shared] installInWindow:self.view.window];
        }
    }
}

%end

%hook UIControl

- (void)sendAction:(SEL)action to:(id)target forEvent:(UIEvent *)event {
    if ([self isKindOfClass:[UIButton class]] && self.tag != 9999 && !gPanelOpen) {
        CalcVibeFire();
    }
    %orig;
}

%end

%ctor {
    %init;
}
