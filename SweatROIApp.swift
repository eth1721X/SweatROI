import SwiftUI

@main
struct SweatROIApp: App {
    let persistenceController = PersistenceController.shared

    @AppStorage(UserDefaultsKeys.hasCompletedOnboarding) private var hasCompletedOnboarding = false
    @AppStorage(UserDefaultsKeys.hasSeenSplash)          private var hasSeenSplash          = false

    init() {
        _ = NotificationManager.shared  // register UNUserNotificationCenterDelegate
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if !hasSeenSplash {
                    SplashView()
                        .transition(.opacity)
                } else if hasCompletedOnboarding {
                    ContentView()
                        .environment(\.managedObjectContext,
                                      persistenceController.container.viewContext)
                        .transition(.opacity)
                } else {
                    OnboardingView()
                        .environment(\.managedObjectContext,
                                      persistenceController.container.viewContext)
                        .transition(.opacity)
                }
            }
            .animation(.easeOut(duration: 0.35), value: hasSeenSplash)
            .animation(.easeOut(duration: 0.35), value: hasCompletedOnboarding)
            .environmentObject(StoreManager.shared)
            .onChange(of: hasCompletedOnboarding) { _, completed in
                if completed {
                    NotificationManager.shared.requestPermission()
                }
            }
        }
    }
}
