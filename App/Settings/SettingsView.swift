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
                Section {
                    LabeledContent("iCloud 백업", value: backupStatus)
                } header: {
                    Text("백업")
                } footer: {
                    Text("할 일은 내 iCloud에 자동으로 저장돼요. 앱을 지웠다 다시 깔거나 폰을 바꿔도 돌아와요.")
                }
                .listRowBackground(Theme.card)
                Section {
                    Text("“시리야, 원탭에 할 일 추가”")
                } header: {
                    Text("말로 적기")
                } footer: {
                    Text("동작 버튼이나 단축어 앱에서도 Onetap을 골라 바로 적을 수 있어요.")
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

    private var backupStatus: String {
        switch backup.hasAccount {
        case nil: "확인 중"
        case false?: "iCloud 로그인 필요"
        case true? where backup.hasFailed: "다시 시도하는 중"
        case true?: backup.lastBackup.map { "\($0.formatted(.dateTime.month().day().hour().minute()))" } ?? "준비 중"
        }
    }
}
