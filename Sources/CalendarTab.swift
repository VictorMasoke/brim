import AppKit
import EventKit
import SwiftUI

struct DisplayEvent: Identifiable {
    let id: String
    let title: String
    let start: Date
    let end: Date
    let allDay: Bool
    let color: Color
    let joinURL: URL?
}

final class CalendarModel: ObservableObject {
    private let store = EKEventStore()
    @Published var events: [DisplayEvent] = []
    @Published var status = EKEventStore.authorizationStatus(for: .event)
    private var observing = false
    var demo = false

    var hasAccess: Bool { demo || status == .fullAccess }

    func requestAccess() {
        NSApp.activate(ignoringOtherApps: true)
        store.requestFullAccessToEvents { [weak self] _, _ in
            DispatchQueue.main.async {
                self?.status = EKEventStore.authorizationStatus(for: .event)
                self?.reload()
            }
        }
    }

    func reload() {
        guard !demo else { return }
        status = EKEventStore.authorizationStatus(for: .event)
        guard hasAccess else { return }
        if !observing {
            observing = true
            NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: store, queue: .main) { [weak self] _ in self?.reload() }
        }
        let now = Date()
        let end = Calendar.current.date(byAdding: .day, value: 3, to: Calendar.current.startOfDay(for: now))!
        let pred = store.predicateForEvents(withStart: now.addingTimeInterval(-12 * 3600), end: end, calendars: nil)
        events = store.events(matching: pred).filter { $0.endDate > now }.sorted { $0.startDate < $1.startDate }.prefix(12).map {
            DisplayEvent(id: $0.calendarItemIdentifier, title: $0.title ?? "Untitled", start: $0.startDate, end: $0.endDate,
                         allDay: $0.isAllDay, color: Color(nsColor: $0.calendar.color), joinURL: Self.joinURL(for: $0))
        }
    }

    static func joinURL(for e: EKEvent) -> URL? {
        let hosts = ["zoom.us", "meet.google.com", "teams.microsoft.com", "teams.live.com", "webex.com", "whereby.com"]
        if let u = e.url, hosts.contains(where: { u.host?.contains($0) == true }) { return u }
        let text = [e.location, e.notes].compactMap { $0 }.joined(separator: " ")
        guard let det = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else { return nil }
        return det.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap(\.url)
            .first { u in hosts.contains { u.host?.contains($0) == true } }
    }
}

struct CalendarPane: View {
    @Environment(\.brimAccent) private var accent
    @ObservedObject var model: CalendarModel

    var body: some View {
        HStack(alignment: .top, spacing: 22) {
            MonthGrid(date: Date()).frame(width: 168)
            Rectangle().fill(.white.opacity(0.08)).frame(width: 1)
            Group {
                if !model.hasAccess {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("See your next events here").font(.system(size: 13, weight: .semibold))
                        Text("Brim reads your calendars on this Mac only. Nothing leaves your computer.")
                            .font(.system(size: 11)).foregroundStyle(.white.opacity(0.5)).fixedSize(horizontal: false, vertical: true)
                        Button(model.status == .denied ? "Open Privacy Settings" : "Allow Calendar Access") {
                            if model.status == .denied {
                                NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")!)
                            } else { model.requestAccess() }
                        }
                        .buttonStyle(PressStyle())
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Capsule().fill(.white)).foregroundStyle(.black)
                    }
                } else if model.events.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Image(systemName: "sparkles").foregroundStyle(accent)
                        Text("Nothing scheduled").font(.system(size: 13, weight: .semibold))
                        Text("Your next three days are clear.").font(.system(size: 11)).foregroundStyle(.white.opacity(0.5))
                    }
                } else {
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 6) {
                            ForEach(model.events) { EventRow(event: $0) }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .padding(.horizontal, 14)
        .onAppear { model.reload() }
    }
}

struct EventRow: View {
    @Environment(\.brimAccent) private var accent
    let event: DisplayEvent
    var body: some View {
        let now = Date()
        let ongoing = event.start <= now && event.end > now
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 2).fill(event.color).frame(width: 3, height: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(event.title).font(.system(size: 12, weight: .semibold)).lineLimit(1)
                Text(when(now: now, ongoing: ongoing)).font(.system(size: 10.5)).foregroundStyle(ongoing ? accent : .white.opacity(0.5))
            }
            Spacer(minLength: 4)
            if let url = event.joinURL {
                Button { NSWorkspace.shared.open(url) } label: {
                    Label("Join", systemImage: "video.fill").font(.system(size: 10.5, weight: .semibold))
                        .padding(.horizontal, 9).padding(.vertical, 4)
                        .background(Capsule().fill(Color.green.opacity(0.85))).foregroundStyle(.black)
                }
                .buttonStyle(PressStyle())
            }
        }
        .padding(.vertical, 5).padding(.horizontal, 8)
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(.white.opacity(ongoing ? 0.1 : 0.05)))
    }

    private func when(now: Date, ongoing: Bool) -> String {
        if event.allDay { return "All day" + (Calendar.current.isDateInToday(event.start) ? "" : " · " + dayName(event.start)) }
        let time = event.start.formatted(date: .omitted, time: .shortened) + " – " + event.end.formatted(date: .omitted, time: .shortened)
        if ongoing { return "Now · ends " + event.end.formatted(date: .omitted, time: .shortened) }
        let mins = Int(event.start.timeIntervalSince(now) / 60)
        if mins < 60 { return "In \(max(mins, 1)) min · " + time }
        return Calendar.current.isDateInToday(event.start) ? time : dayName(event.start) + " · " + time
    }
    private func dayName(_ d: Date) -> String {
        Calendar.current.isDateInTomorrow(d) ? "Tomorrow" : d.formatted(.dateTime.weekday(.wide))
    }
}

struct MonthGrid: View {
    @Environment(\.brimAccent) private var accent
    let date: Date
    var body: some View {
        let cal = Calendar.current
        let start = cal.date(from: cal.dateComponents([.year, .month], from: date))!
        let days = cal.range(of: .day, in: .month, for: start)!.count
        let lead = (cal.component(.weekday, from: start) - cal.firstWeekday + 7) % 7
        let today = cal.component(.day, from: date)
        let symbols = cal.veryShortWeekdaySymbols
        let ordered = Array(symbols[(cal.firstWeekday - 1)...] + symbols[..<(cal.firstWeekday - 1)])
        let cols = Array(repeating: GridItem(.fixed(20), spacing: 4), count: 7)
        VStack(alignment: .leading, spacing: 6) {
            Text(date.formatted(.dateTime.month(.wide).year())).font(.system(size: 12, weight: .semibold))
            LazyVGrid(columns: cols, spacing: 3) {
                ForEach(0..<7, id: \.self) { i in
                    Text(ordered[i]).font(.system(size: 9, weight: .semibold)).foregroundStyle(.white.opacity(0.35))
                }
                ForEach(0..<(lead + days), id: \.self) { i in
                    if i < lead { Color.clear.frame(height: 16) } else {
                        let n = i - lead + 1
                        Text("\(n)").font(.system(size: 10, weight: n == today ? .bold : .regular).monospacedDigit())
                            .frame(width: 20, height: 16)
                            .background { if n == today { Capsule().fill(accent) } }
                            .foregroundStyle(n == today ? .black : .white.opacity(n < today ? 0.35 : 0.85))
                    }
                }
            }
        }
    }
}
