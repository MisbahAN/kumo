import SwiftUI

/// A scroll wheel that snaps to rows. macOS has no wheel picker of its own.
struct Wheel<Value: Hashable>: View {
    let values: [Value]
    @Binding var selection: Value
    let title: (Value) -> String

    private let rowHeight: CGFloat = 28

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(values, id: \.self) { value in
                        Text(title(value))
                            .font(value == selection ? .title3.weight(.semibold) : .body)
                            .foregroundStyle(value == selection ? .primary : .tertiary)
                            .frame(maxWidth: .infinity)
                            .frame(height: rowHeight)
                            .contentShape(.rect)
                            .onTapGesture { withAnimation { selection = value } }
                    }
                }
                .scrollTargetLayout()
            }
            .scrollPosition(id: position, anchor: .center)
            .scrollTargetBehavior(.viewAligned)
            .scrollIndicators(.hidden)
            // Two empty rows each side, so the ends can reach the middle of five.
            .contentMargins(.vertical, rowHeight * 2, for: .scrollContent)
            .frame(height: rowHeight * 5)
            .background {
                RoundedRectangle(cornerRadius: 8)
                    .fill(.quaternary.opacity(0.5))
                    .frame(height: rowHeight)
            }
            // The position binding alone doesn't scroll to the saved value on first show.
            .onAppear { proxy.scrollTo(selection, anchor: .center) }
            .onChange(of: selection) {
                withAnimation { proxy.scrollTo(selection, anchor: .center) }
            }
        }
    }

    private var position: Binding<Value?> {
        Binding {
            selection
        } set: {
            if let value = $0 { selection = value }
        }
    }
}
