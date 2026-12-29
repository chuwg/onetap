import SwiftUI

/// 평소에는 한 주만 보이고, 제목을 누르거나 아래로 당기면 한 달로 펼쳐진다.
struct CalendarStrip: View {
    @Binding var selected: Date
    let openCounts: [Date: Int]
    let onDrop: (TaskReference, Date) -> Bool

    @State private var isMonth = false
    @State private var visible = DayClock().day(of: .now)
    @State private var dropTarget: Date?

    private let clock = DayClock()
    private var calendar: Calendar { clock.calendar }
    private var today: Date { clock.day(of: .now) }

    var body: some View {
        VStack(spacing: 8) {
            header
            HStack(spacing: 0) {
                ForEach(week(of: visible), id: \.self) { day in
                    Text(day.formatted(.dateTime.weekday(.narrow)))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(weekdayColor(day, normal: Theme.subInk))
                        .frame(maxWidth: .infinity)
                }
            }
            .accessibilityHidden(true)
            VStack(spacing: 2) {
                ForEach(weeks, id: \.first) { week in
                    HStack(spacing: 0) {
                        ForEach(week, id: \.self, content: cell)
                    }
                }
            }
        }
        // 일곱 칸은 더 넓어질 수 없어서 글씨를 끝까지 키우면 날짜가 잘린다.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .background(Theme.card, in: .rect(cornerRadius: 24))
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .contentShape(.rect)
        .simultaneousGesture(DragGesture(minimumDistance: 24).onEnded(dragged))
        .onChange(of: selected) { _, day in visible = day }
    }

    private var header: some View {
        HStack(spacing: 0) {
            Button(action: toggleMonth) {
                HStack(spacing: 6) {
                    Text(visible.formatted(.dateTime.year().month(.wide)))
                        .font(.title3.bold())
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .foregroundStyle(Theme.ink)
                    Image(systemName: "chevron.down")
                        .font(.footnote.bold())
                        .rotationEffect(.degrees(isMonth ? 180 : 0))
                }
                .padding(.leading, 6)
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .accessibilityHint(isMonth ? "한 주만 보기" : "한 달 보기")
            .accessibilityIdentifier("toggleMonth")
            Spacer()
            if selected != today || !calendar.isDate(visible, equalTo: today, toGranularity: .month) {
                Button("오늘로") {
                    withAnimation {
                        selected = today
                        visible = today
                    }
                }
                .font(.subheadline.bold())
                .frame(minHeight: 44)
                .padding(.horizontal, 8)
            }
            pageButton(isMonth ? "이전 달" : "이전 주", "chevron.left", by: -1)
            pageButton(isMonth ? "다음 달" : "다음 주", "chevron.right", by: 1)
        }
        .buttonStyle(.borderless)
    }

    private func pageButton(_ title: String, _ symbol: String, by offset: Int) -> some View {
        Button(title, systemImage: symbol) { turnPage(offset) }
            .labelStyle(.iconOnly)
            .font(.body.bold())
            .frame(width: 44, height: 44)
            .contentShape(.rect)
    }

    private func cell(_ day: Date) -> some View {
        let isSelected = day == selected
        let count = openCounts[day] ?? 0
        let isFaded = isMonth && !calendar.isDate(day, equalTo: visible, toGranularity: .month)
        return Button { withAnimation(.snappy) { selected = day } } label: {
            VStack(spacing: 3) {
                Text(day.formatted(.dateTime.day(.defaultDigits)).filter(\.isNumber))
                    .font(.body.weight(isSelected || day == today ? .bold : .regular))
                    .foregroundStyle(isSelected ? Theme.onAccent : weekdayColor(day, normal: Theme.ink))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(width: 36, height: 36)
                    .background {
                        if isSelected {
                            Circle().fill(Theme.accentFill)
                        } else if day == today || day == dropTarget {
                            Circle().fill(Theme.accentSoft)
                        }
                    }
                    .scaleEffect(day == dropTarget ? 1.2 : 1)
                HStack(spacing: 3) {
                    ForEach(0..<min(count, 3), id: \.self) { _ in
                        Circle().fill(Theme.accentFill).frame(width: 5, height: 5)
                    }
                }
                .frame(height: 5)
            }
            .opacity(isFaded ? 0.4 : 1)
            .frame(maxWidth: .infinity, minHeight: 48)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(day.formatted(.dateTime.month().day().weekday(.wide)) + (count > 0 ? ", 할 일 \(count)개" : ""))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("day-\(calendar.component(.month, from: day))-\(calendar.component(.day, from: day))")
        .dropDestination(for: TaskReference.self) { items, _ in
            items.first.map { onDrop($0, day) } ?? false
        } isTargeted: { isOver in
            withAnimation(.snappy) {
                if isOver { dropTarget = day } else if dropTarget == day { dropTarget = nil }
            }
        }
    }

    private func weekdayColor(_ day: Date, normal: Color) -> Color {
        switch calendar.component(.weekday, from: day) {
        case 1: Theme.accent
        case 7: Theme.saturday
        default: normal
        }
    }

    // MARK: 넘기기

    private func dragged(_ value: DragGesture.Value) {
        let (x, y) = (value.translation.width, value.translation.height)
        if abs(x) > abs(y) {
            if abs(x) > 50 { turnPage(x < 0 ? 1 : -1) }
        } else if abs(y) > 30, (y > 0) != isMonth {
            toggleMonth()
        }
    }

    private func toggleMonth() {
        withAnimation(.snappy) {
            isMonth.toggle()
            if !isMonth { visible = selected }
        }
    }

    private func turnPage(_ offset: Int) {
        withAnimation(.snappy) {
            if isMonth {
                visible = calendar.date(byAdding: .month, value: offset, to: visible)!
            } else {
                selected = calendar.date(byAdding: .day, value: 7 * offset, to: selected)!
            }
        }
    }

    // MARK: 날짜

    private var weeks: [[Date]] {
        guard isMonth, let month = calendar.dateInterval(of: .month, for: visible) else { return [week(of: visible)] }
        var result: [[Date]] = []
        var week = week(of: month.start)
        while week[0] < month.end {
            result.append(week)
            week = self.week(of: calendar.date(byAdding: .day, value: 7, to: week[0])!)
        }
        return result
    }

    private func week(of day: Date) -> [Date] {
        let start = calendar.dateInterval(of: .weekOfYear, for: day)!.start
        return (0..<7).map { calendar.date(byAdding: .day, value: $0, to: start)! }
    }
}
