import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(CalendarEvents.self) private var calendar
    @Environment(CloudBackup.self) private var backup

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("캘린더 일정 함께 보기", isOn: Binding {
                        calendar.isOn && !calendar.isDenied
                    } set: { isOn in
                        if isOn { Task { await calendar.turnOn() } } else { calendar.turnOff() }
                    })
                    if calendar.isDenied {
                        Link("설정에서 캘린더 허용하기", destination: URL(string: UIApplication.openSettingsURLString)!)
                    }
                    ForEach(calendar.sources) { source in
                        Toggle(isOn: Binding { calendar.isShown(source) } set: { calendar.show(source, $0) }) {
                            Label { Text(source.title) } icon: {
                                Circle().fill(source.color).frame(width: 12, height: 12)
                            }
                        }
                    }
                } header: {
                    Text("캘린더")
                } footer: {
                    Text("아이폰 캘린더의 일정을 읽기만 하고 바꾸지 않아요.")
                }
                .listRowBackground(Theme.card)
                if !calendar.sources.isEmpty {
                    Section {
                        Picker("날짜 옆에 작게", selection: Binding { badge } set: { calendar.showAsBadge($0) }) {
                            Text("없음").tag(String?.none)
                            ForEach(calendar.sources.filter(calendar.isShown)) { Text($0.title).tag(String?.some($0.id)) }
                        }
                    } header: {
                        Text("월간 위젯")
                    } footer: {
                        Text("근무처럼 거의 매일 있는 캘린더를 고르면 앞 두 글자만 날짜 옆에 보여서 다른 일정이 묻히지 않아요.")
                    }
                    .listRowBackground(Theme.card)
                }
                Section {
                    LabeledContent("iCloud 백업", value: backupStatus)
                } header: {
                    Text("백업")
                } footer: {
                    Text("할 일은 내 iCloud에 자동으로 저장돼요. 앱을 지웠다 다시 깔거나 폰을 바꿔도 돌아와요.")
                }
                .listRowBackground(Theme.card)
            }
            .warmList()
            .navigationTitle("설정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                }
            }
        }
        .task { await backup.checkAccount() }
    }

    /// 고른 캘린더가 지워졌거나 꺼져 있으면 "없음"으로 보인다.
    private var badge: String? {
        calendar.sources.first { $0.id == calendar.badge && calendar.isShown($0) }?.id
    }

    private var backupStatus: String {
        switch backup.hasAccount {
        case nil: "확인 중"
        case false?: "iCloud 로그인 필요"
        case true? where backup.hasFailed: "다시 시도하는 중"
        case true?: backup.lastBackup.map { "\($0.formatted(.dateTime.month().day().hour().minute()))" } ?? "준비 중"
        }
    }
}
