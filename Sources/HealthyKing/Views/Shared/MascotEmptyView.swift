import SwiftUI

/// Friendly empty state with the mascot, used instead of a bare system icon
/// so "no data" feels inviting rather than like an error.
struct MascotEmptyView: View {
    let title: String
    let message: String
    var mood: MascotMood = .curious

    var body: some View {
        VStack(spacing: 14) {
            MascotView(mood: mood, size: 84)
            VStack(spacing: 5) {
                Text(title).font(.headline)
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }
}
