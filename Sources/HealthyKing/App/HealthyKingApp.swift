import SwiftUI

@main
struct HealthyKingApp: App {
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("lastBriefingDate") private var lastBriefingDate = ""
    @State private var showBriefing = false
    @StateObject private var dataStore = HealthDataStore()

    var body: some Scene {
        WindowGroup {
            Group {
                if hasCompletedOnboarding {
                    MainTabView()
                        .environmentObject(dataStore)
                } else {
                    OnboardingView(onFinished: { hasCompletedOnboarding = true })
                        .environmentObject(dataStore)
                }
            }
            .onAppear {
                let today = Self.dateFormatter.string(from: Date())
                if hasCompletedOnboarding && lastBriefingDate != today {
                    showBriefing = true
                }
            }
            .fullScreenCover(isPresented: $showBriefing) {
                DuckBriefingView {
                    lastBriefingDate = Self.dateFormatter.string(from: Date())
                    showBriefing = false
                }
                .environmentObject(dataStore)
            }
        }
    }

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
}
