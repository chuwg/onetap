import SwiftUI

struct PostponeSheet: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let onMove: (Date) -> Void
    @State private var day: Date

    init(title: String, initialDay: Date, onMove: @escaping (Date) -> Void) {
        self.title = title
        self.onMove = onMove
        _day = State(initialValue: initialDay)
    }

    var body: some View {
        NavigationStack {
            DatePicker("옮길 날짜", selection: $day, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .padding(.horizontal)
                .frame(maxHeight: .infinity, alignment: .top)
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("취소") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("옮기기") {
                            onMove(day)
                            dismiss()
                        }
                    }
                }
        }
        .presentationDetents([.fraction(0.65), .large])
    }
}
