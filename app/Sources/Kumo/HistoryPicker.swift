import SwiftUI

/// Presets, "last N hours, days or weeks", or two dates from a calendar.
struct HistoryPicker: View {
    @AppStorage(OverlayRange.key) private var range = OverlayRange.halfYear
    @AppStorage(OverlayRange.countKey) private var count = 5
    @AppStorage(OverlayRange.unitKey) private var unit = OverlayRange.Unit.days
    @AppStorage(OverlayRange.fromKey) private var from = Date.now.timeIntervalSince1970
    @AppStorage(OverlayRange.toKey) private var to = Date.now.timeIntervalSince1970

    @State private var editsEnd = false

    private enum Mode: String, CaseIterable {
        case presets = "Presets"
        case recent = "Last…"
        case dates = "Dates"
    }

    var body: some View {
        Picker("Mode", selection: mode) {
            ForEach(Mode.allCases, id: \.self) { Text($0.rawValue) }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        switch mode.wrappedValue {
        case .presets:
            Picker("Show", selection: $range) {
                ForEach(OverlayRange.presets) { Text($0.title) }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        case .recent:
            HStack {
                Wheel(values: Array(1...99), selection: $count) { "\($0)" }
                Wheel(values: OverlayRange.Unit.allCases, selection: $unit) { $0.rawValue }
            }
        case .dates:
            Picker("Editing", selection: $editsEnd) {
                Text("From \(day(from))").tag(false)
                Text("To \(day(to))").tag(true)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            DatePicker("Date", selection: date, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .labelsHidden()
                .frame(maxWidth: .infinity)
        }
    }

    private var mode: Binding<Mode> {
        Binding {
            switch range {
            case .recent: .recent
            case .custom: .dates
            default: .presets
            }
        } set: {
            switch $0 {
            case .presets: range = .halfYear
            case .recent: range = .recent
            case .dates: range = .custom
            }
        }
    }

    private var date: Binding<Date> {
        Binding {
            Date(timeIntervalSince1970: editsEnd ? to : from)
        } set: {
            // Moving one end past the other drags it along, so the range stays valid.
            let seconds = $0.timeIntervalSince1970
            if editsEnd {
                to = seconds
                from = min(from, seconds)
            } else {
                from = seconds
                to = max(to, seconds)
            }
        }
    }

    private func day(_ seconds: Double) -> String {
        Date(timeIntervalSince1970: seconds).formatted(.dateTime.month().day())
    }
}
