import SwiftData
import SwiftUI

enum ListDestination: Hashable {
    case someday
    case list(TaskList)
}

struct ListsView: View {
    @Environment(TaskActions.self) private var actions
    @Query(sort: \TaskList.order) private var lists: [TaskList]
    @Query(filter: #Predicate<TaskItem> { $0.due == nil && $0.completedAt == nil }) private var someday: [TaskItem]

    @State private var isNaming = false
    @State private var renaming: TaskList?
    @State private var name = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink(value: ListDestination.someday) {
                        row("언젠가", count: someday.count, color: Theme.subInk) { Image(systemName: "moon.stars") }
                    }
                    .listRowBackground(Theme.card)
                }
                Section("내 목록") {
                    ForEach(lists) { list in
                        NavigationLink(value: ListDestination.list(list)) {
                            row(list.name, count: openCount(list), color: Theme.color(of: list)) {
                                Text(list.name.prefix(1))
                            }
                        }
                        .listRowBackground(Theme.card)
                        .swipeActions {
                            Button("삭제", systemImage: "trash", role: .destructive) {
                                withAnimation { actions.delete(list) }
                            }
                            Button("이름", systemImage: "pencil") { startNaming(list) }
                                .tint(Theme.saturday)
                        }
                    }
                    .onMove { actions.move(lists, from: $0, to: $1) }
                    if lists.isEmpty { suggestions }
                    Button("새 목록", systemImage: "plus") { startNaming(nil) }
                        .frame(minHeight: 44)
                        .listRowBackground(Theme.card)
                }
            }
            .warmList()
            .addBar()
            .navigationTitle("목록")
            .navigationDestination(for: ListDestination.self) { TaskListView(destination: $0) }
            .alert(renaming == nil ? "새 목록" : "목록 이름 바꾸기", isPresented: $isNaming) {
                TextField("이름", text: $name)
                Button("취소", role: .cancel) {}
                Button("저장") {
                    withAnimation {
                        if let renaming { actions.rename(renaming, to: name, among: lists) } else { actions.addList(name, to: lists) }
                    }
                }
            }
        }
    }

    private func openCount(_ list: TaskList) -> Int {
        (list.items ?? []).count { $0.completedAt == nil }
    }

    private func row(_ title: String, count: Int, color: Color, @ViewBuilder icon: () -> some View) -> some View {
        HStack(spacing: 12) {
            icon()
                .font(.headline)
                .foregroundStyle(color)
                .frame(width: 40, height: 40)
                .background(color.opacity(0.15), in: .circle)
                .accessibilityHidden(true)
            Text(title).foregroundStyle(Theme.ink)
            Spacer()
            if count > 0 {
                Text("\(count)").foregroundStyle(Theme.subInk).accessibilityLabel("할 일 \(count)개")
            }
        }
        .frame(minHeight: 48)
    }

    private var suggestions: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("이런 목록은 어때요?").font(.subheadline).foregroundStyle(Theme.subInk)
            HStack(spacing: 8) {
                ForEach(["개인", "가족", "운동", "집안일"], id: \.self) { name in
                    Button(name) { withAnimation { actions.addList(name, to: lists) } }
                        .buttonStyle(.plain)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 44)
                        .background(Theme.accentSoft, in: .capsule)
                }
            }
        }
        .padding(.vertical, 6)
        .listRowBackground(Theme.card)
    }

    private func startNaming(_ list: TaskList?) {
        renaming = list
        name = list?.name ?? ""
        isNaming = true
    }
}
