import SwiftUI
import HealthyKingKit

/// Records what was happening when stress was elevated. Entries stay on
/// device and are correlated with the computed index for personal insight.
struct StressLogView: View {
    let currentScore: Int
    let onSave: (StressLogEntry) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selected: Set<StressTrigger> = []
    @State private var note = ""

    private var canSave: Bool { !selected.isEmpty || !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("此刻压力指数")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("\(currentScore)")
                                .font(.system(size: 40, weight: .bold, design: .rounded))
                            Text(StressBand.band(for: currentScore).rawValue)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .softSurface(tint: Color(hex: 0x4FACFE))

                    VStack(alignment: .leading, spacing: 12) {
                        Text("可能的原因").font(.headline)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 10)], spacing: 10) {
                            ForEach(StressTrigger.allCases, id: \.self) { trigger in
                                Button {
                                    if selected.contains(trigger) { selected.remove(trigger) }
                                    else { selected.insert(trigger) }
                                } label: {
                                    VStack(spacing: 6) {
                                        Image(systemName: trigger.symbol)
                                            .font(.title3)
                                        Text(trigger.rawValue)
                                            .font(.caption2)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .foregroundStyle(selected.contains(trigger) ? .white : .primary)
                                    .background(
                                        selected.contains(trigger)
                                            ? Color(hex: 0x4FACFE)
                                            : Color(uiColor: .tertiarySystemBackground),
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("补充说明（可选）").font(.headline)
                        TextEditor(text: $note)
                            .frame(minHeight: 100)
                            .padding(10)
                            .background(Color(uiColor: .tertiarySystemBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
                .padding()
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("记录压力")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        onSave(StressLogEntry(
                            triggers: selected.map(\.rawValue),
                            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
                            stressScore: currentScore
                        ))
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }
}
