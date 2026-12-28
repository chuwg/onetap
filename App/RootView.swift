import SwiftUI

struct RootView: View {
    @State private var isAdding = false

    var body: some View {
        TodayView()
            .safeAreaInset(edge: .bottom, alignment: .trailing) {
                Button("할 일 추가", systemImage: "plus") { isAdding = true }
                    .labelStyle(.iconOnly)
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                    .frame(width: 60, height: 60)
                    .background(Color.accentColor, in: .circle)
                    .shadow(radius: 4, y: 2)
                    .padding(.trailing, 20)
                    .padding(.bottom, 8)
            }
            .sheet(isPresented: $isAdding) { QuickAddView() }
    }
}
