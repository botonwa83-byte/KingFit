import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            InsightsView()
                .tabItem { Label("洞察", systemImage: "sparkles.rectangle.stack.fill") }

            StressView()
                .tabItem { Label("压力", systemImage: "waveform.path.ecg.rectangle.fill") }

            TrendsListView()
                .tabItem { Label("趋势", systemImage: "chart.line.uptrend.xyaxis") }

            ForYouView()
                .tabItem { Label("为你推荐", systemImage: "lightbulb.fill") }

            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape") }
        }
    }
}
