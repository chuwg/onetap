extension TaskList {
    /// 맨 뒤에 붙고, 앞 목록과 다른 색을 받는다.
    static func next(_ name: String, after lists: [TaskList]) -> TaskList {
        let last = lists.max { $0.order < $1.order }
        return TaskList(
            name: name, order: (last?.order ?? -1) + 1,
            colorIndex: last.map { ($0.colorIndex + 1) % Theme.listColorCount } ?? 0
        )
    }
}
