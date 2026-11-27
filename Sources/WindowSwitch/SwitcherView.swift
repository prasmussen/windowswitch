import SwiftUI

@MainActor
final class SwitcherModel: ObservableObject {
    @Published var windows: [SwitchableWindow] = []
    @Published var selectedIndex = 0
}

enum SwitcherLayout {
    static let width: CGFloat = 640
    static let iconSize: CGFloat = 96
    static let rowHeight: CGFloat = iconSize + 12
    static let padding: CGFloat = 12
    static let cornerRadius: CGFloat = 30
    static let rowCornerRadius: CGFloat = cornerRadius - padding

    static func size(forRowCount count: Int, maxHeight: CGFloat) -> NSSize {
        let fittingRows = max(1, Int((maxHeight * 0.85 - padding * 2) / rowHeight))
        let rows = CGFloat(min(count, fittingRows))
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
        .switcherBackground()
    }

    private func row(_ window: SwitchableWindow, isSelected: Bool) -> some View {
        HStack(spacing: 14) {
            if let icon = window.app.icon {
                Image(nsImage: icon).resizable().frame(width: SwitcherLayout.iconSize, height: SwitcherLayout.iconSize)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(window.displayTitle)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color(nsColor: .labelColor))
                    .lineLimit(2)
                    .truncationMode(.middle)
                Text(window.app.localizedName ?? "")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color(nsColor: .labelColor).opacity(0.65))
            }
            Spacer(minLength: 0)
            if window.isMinimized {
                Image(systemName: "minus.circle").font(.title3).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 10)
        .frame(height: SwitcherLayout.rowHeight)
        .background(
            isSelected ? Color.primary.opacity(0.14) : .clear,
            in: RoundedRectangle(cornerRadius: SwitcherLayout.rowCornerRadius, style: .continuous)
        )
    }
}

private extension View {
    @ViewBuilder
    func switcherBackground() -> some View {
        let shape = RoundedRectangle(cornerRadius: SwitcherLayout.cornerRadius, style: .continuous)
        // Opaque-ish backing keeps text legible over busy content behind the glass.
        let backing = background(Color(nsColor: .windowBackgroundColor).opacity(0.55), in: shape)
        if #available(macOS 26, *) {
            backing.glassEffect(.regular, in: shape)
        } else {
            backing.background(.thickMaterial, in: shape)
        }
    }
}
