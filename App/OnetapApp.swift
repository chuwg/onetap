import AppIntents
import SwiftData
import SwiftUI

@main
struct OnetapApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var model: AppModel

    private static var isSample: Bool {
        #if DEBUG
        CommandLine.arguments.contains("-sample")
        #else
        false
        #endif
    }

    init() {
        do {
            let container: ModelContainer
            #if DEBUG
            container = try Self.isSample ? SampleData.makeContainer() : Store.makeContainer(syncs: true)
            #else
            container = try Store.makeContainer(syncs: true)
            #endif
            let model = AppModel(container: container, isSample: Self.isSample)
            _model = State(initialValue: model)
            AppDependencyManager.shared.add(dependency: model)
        } catch {
            fatalError("저장소를 열 수 없습니다: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView(context: model.context, router: model.router, reminders: model.reminders)
                .id(ObjectIdentifier(model.context))
                .modelContext(model.context)
                .environment(model.calendar)
                .environment(model.backup)
                .onOpenURL { model.router.open($0) }
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            guard phase == .active else { return }
            model.readOutsideChanges()
            model.calendar.reload()
        }
    }
}
