import SwiftUI

/// A switch we draw ourselves: macOS 26 leaves the system one without its knob inside a
/// popover until it is clicked.
struct KnobSwitch: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.label
            Spacer()
            Capsule()
                .fill(configuration.isOn ? Color.accentColor : Color(hex: "#d8d8dc"))
                .frame(width: 38, height: 22)
                .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                    Circle()
                        .fill(.white)
                        .shadow(radius: 1, y: 1)
                        .padding(2)
                }
        }
        .contentShape(.rect)
        .onTapGesture {
            withAnimation(.snappy(duration: 0.18)) { configuration.isOn.toggle() }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(configuration.isOn ? "On" : "Off")
        .accessibilityAction { configuration.isOn.toggle() }
    }
}
