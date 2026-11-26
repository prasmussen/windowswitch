import SwiftUI

@MainActor
final class SwitcherModel: ObservableObject {
    @Published var windows: [SwitchableWindow] = []
    @Published var selectedIndex = 0
}

enum SwitcherLayout {
    static let width: CGFloat = 560
    static let rowHeight: CGFloat = 44
    static let padding: CGFloat = 8
    static let maxVisibleRows = 12

    static func size(forRowCount count: Int) -> NSSize {
        let rows = CGFloat(min(count, maxVisibleRows))
        return NSSize(width: width, height: rows * rowHeight + padding * 2)
    }
}

struct SwitcherView: View {
    @ObservedObject var model: SwitcherModel
    let onPick: (Int) -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(Array(model.windows.enumerated()), id: \.element.id) { index, window in
                        row(window, isSelected: index == model.selectedIndex)
                            .id(index)
                            .contentShape(Rectangle())
                            .onTapGesture { onPick(index) }
                    }
                }
                .padding(SwitcherLayout.padding)
            }
            .scrollIndicators(.never)
            .onChange(of: model.selectedIndex) { _, index in proxy.scrollTo(index) }
        }
        .frame(width: SwitcherLayout.width)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
    }

    private func row(_ window: SwitchableWindow, isSelected: Bool) -> some View {
        HStack(spacing: 10) {
            if let icon = window.app.icon {
                Image(nsImage: icon).resizable().frame(width: 28, height: 28)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(window.displayTitle).lineLimit(1).truncationMode(.middle)
                Text(window.app.localizedName ?? "")
                    .font(.caption)
                    .foregroundStyle(isSelected ? .white.opacity(0.8) : .secondary)
            }
            Spacer(minLength: 0)
            if window.isMinimized {
                Image(systemName: "minus.circle").foregroundStyle(.secondary)
            }
        }
        .foregroundStyle(isSelected ? .white : .primary)
        .padding(.horizontal, 10)
        .frame(height: SwitcherLayout.rowHeight)
        .background(isSelected ? Color.accentColor : .clear, in: RoundedRectangle(cornerRadius: 8))
    }
}
