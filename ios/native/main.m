// The app around the game: one window, portrait, and the moments when the system lets it run and when it doesn't.
#import "HFSurface.h"

@interface HFController : UIViewController
@property(nonatomic, readonly) HFSurface *surface;
@end

@implementation HFController

- (void)viewDidLoad {
    [super viewDidLoad];
    NSFileManager *files = NSFileManager.defaultManager;
    NSURL *support = [files URLForDirectory:NSApplicationSupportDirectory inDomain:NSUserDomainMask appropriateForURL:nil create:YES error:nil];
    _surface = [[HFSurface alloc] initWithSaveFolder:[support URLByAppendingPathComponent:@"Horde Flood" isDirectory:YES]];
    _surface.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:_surface];
    // Clear of the camera and of the home bar. An iPhone SE has neither, and the game gets the whole screen.
    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [_surface.topAnchor constraintEqualToAnchor:safe.topAnchor],
        [_surface.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor],
        [_surface.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor],
        [_surface.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor],
    ]];
}

- (BOOL)prefersStatusBarHidden { return YES; }

- (void)didReceiveMemoryWarning {
    [super didReceiveMemoryWarning];
    [_surface slim];
}

@end

@interface HFSceneDelegate : UIResponder <UIWindowSceneDelegate>
@property(nonatomic) UIWindow *window;
@end

@implementation HFSceneDelegate

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
    (void)session, (void)options;
    self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    self.window.rootViewController = [HFController new];
    [self.window makeKeyAndVisible];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(ending:) name:UIApplicationWillTerminateNotification object:nil];
}

/// Everything that runs only while the player can see the game starts and stops here.
- (void)play:(BOOL)on {
    ((HFController *)self.window.rootViewController).surface.playing = on;
    UIApplication.sharedApplication.idleTimerDisabled = on;
    // SOUND: start the audio host when `on`, and stop it when not. Nothing else in the app touches audio.
}

// Inactive covers the app switcher, a call and Control Centre as well as the background, and always comes first.
- (void)sceneDidBecomeActive:(UIScene *)scene { (void)scene, [self play:YES]; }
- (void)sceneWillResignActive:(UIScene *)scene { (void)scene, [self play:NO]; }

- (void)ending:(NSNotification *)note {
    (void)note;
    [((HFController *)self.window.rootViewController).surface save];
}

@end

@interface HFAppDelegate : UIResponder <UIApplicationDelegate>
@end

@implementation HFAppDelegate
@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(HFAppDelegate.class));
    }
}
