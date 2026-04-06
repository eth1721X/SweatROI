import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem { Label("Home",     systemImage: "house.fill") }
                .tag(0)

            LogView()
                .tabItem { Label("Log",      systemImage: "plus.circle.fill") }
                .tag(1)

            StatsView()
                .tabItem { Label("Stats",    systemImage: "chart.bar.fill") }
                .tag(2)

            GoalsView()
                .tabItem { Label("Goals",    systemImage: "target") }
                .tag(3)

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
                .tag(4)
        }
        .tint(Color.accent)
        .preferredColorScheme(.dark)
        .onChange(of: selectedTab) { _, _ in
            HapticManager.selection()
        }
    }
}
