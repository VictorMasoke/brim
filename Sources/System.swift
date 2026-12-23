import Foundation
import IOKit.ps
import SwiftUI

struct BatteryInfo {
    var percent: Int
    var charging: Bool
    var onAC: Bool
    var minutesLeft: Int?
    var symbol: String {
        if charging { return "battery.100.bolt" }
        switch percent { case ..<13: return "battery.0"; case ..<38: return "battery.25"; case ..<63: return "battery.50"
                         case ..<88: return "battery.75"; default: return "battery.100" }
    }
}

/// Samples the machine every 2 seconds while a view that shows it is open, and keeps two minutes of history.
final class SystemModel: ObservableObject {
    static let historyLength = 62
    @Published var cpu: Double = 0
    @Published var cores: [Double] = []
    @Published var memoryUsed: Double = 0
    @Published var memoryTotal = Double(ProcessInfo.processInfo.physicalMemory)
    @Published var diskFree: Double = 0
    @Published var diskTotal: Double = 1
    @Published var battery: BatteryInfo?
    @Published var netIn: Double = 0
    @Published var netOut: Double = 0
    @Published private(set) var cpuHistory = [Double](repeating: 0, count: historyLength)
    @Published private(set) var memHistory = [Double](repeating: 0, count: historyLength)
    @Published private(set) var inHistory = [Double](repeating: 0, count: historyLength)
    @Published private(set) var outHistory = [Double](repeating: 0, count: historyLength)
    /// Increases with every sample; charts use it to scroll.
    @Published private(set) var tick = 0

    private var lastTicks: (busy: UInt64, total: UInt64)?
    private var lastCoreTicks: [(busy: UInt64, total: UInt64)] = []
    private var lastNet: (inb: UInt64, outb: UInt64, at: Date)?
    private var timer: Timer?
    private var viewers = 0

    func begin() {
        viewers += 1
        guard timer == nil else { return }
        refresh()
        let t = Timer(timeInterval: 2, repeats: true) { [weak self] _ in self?.refresh() }
        t.tolerance = 0.3
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }
    func end() {
        viewers = max(0, viewers - 1)
        guard viewers == 0 else { return }
        timer?.invalidate(); timer = nil
    }

    func refresh() {
        guard viewers < 1_000 else { return }
        readCPU(); readCores(); readMemory(); readDisk(); readNetwork(); refreshBattery()
        func push(_ a: inout [Double], _ v: Double) { a.append(v); if a.count > Self.historyLength { a.removeFirst(a.count - Self.historyLength) } }
        push(&cpuHistory, cpu)
        push(&memHistory, memoryUsed / max(memoryTotal, 1))
        push(&inHistory, netIn)
        push(&outHistory, netOut)
        tick += 1
    }

    func refreshBattery() {
        guard viewers < 1_000 else { return }
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { battery = nil; return }
        for src in list {
            guard let d = IOPSGetPowerSourceDescription(info, src)?.takeUnretainedValue() as? [String: Any],
                  d[kIOPSTypeKey] as? String == kIOPSInternalBatteryType else { continue }
            let cur = d[kIOPSCurrentCapacityKey] as? Int ?? 0, max = d[kIOPSMaxCapacityKey] as? Int ?? 100
            let tte = d[kIOPSTimeToEmptyKey] as? Int ?? -1
            battery = BatteryInfo(percent: Int(Double(cur) / Double(Swift.max(max, 1)) * 100),
                                  charging: d[kIOPSIsChargingKey] as? Bool ?? false,
                                  onAC: d[kIOPSPowerSourceStateKey] as? String == kIOPSACPowerValue,
                                  minutesLeft: tte > 0 ? tte : nil)
            return
        }
        battery = nil
    }

    private func readCPU() {
        var info = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.size / MemoryLayout<integer_t>.size)
        let kr = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count) }
        }
        guard kr == KERN_SUCCESS else { return }
        let u = UInt64(info.cpu_ticks.0), s = UInt64(info.cpu_ticks.1), i = UInt64(info.cpu_ticks.2), n = UInt64(info.cpu_ticks.3)
        let busy = u + s + n, total = busy + i
        if let last = lastTicks, total > last.total { cpu = Double(busy - last.busy) / Double(total - last.total) }
        lastTicks = (busy, total)
    }

    private func readCores() {
        var count: natural_t = 0
        var info: processor_info_array_t?
        var infoCount: mach_msg_type_number_t = 0
        guard host_processor_info(mach_host_self(), PROCESSOR_CPU_LOAD_INFO, &count, &info, &infoCount) == KERN_SUCCESS, let info else { return }
        defer { vm_deallocate(mach_task_self_, vm_address_t(bitPattern: info), vm_size_t(Int(infoCount) * MemoryLayout<integer_t>.size)) }
        var now: [(busy: UInt64, total: UInt64)] = []
        var loads: [Double] = []
        for c in 0..<Int(count) {
            let base = c * Int(CPU_STATE_MAX)
            let user = UInt64(UInt32(bitPattern: info[base + Int(CPU_STATE_USER)]))
            let sys = UInt64(UInt32(bitPattern: info[base + Int(CPU_STATE_SYSTEM)]))
            let idle = UInt64(UInt32(bitPattern: info[base + Int(CPU_STATE_IDLE)]))
            let nice = UInt64(UInt32(bitPattern: info[base + Int(CPU_STATE_NICE)]))
            let busy = user + sys + nice, total = busy + idle
            now.append((busy, total))
            if c < lastCoreTicks.count, total > lastCoreTicks[c].total, busy >= lastCoreTicks[c].busy {
                loads.append(Double(busy - lastCoreTicks[c].busy) / Double(total - lastCoreTicks[c].total))
            } else { loads.append(0) }
        }
        lastCoreTicks = now
        cores = loads
    }

    private func readMemory() {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        let kr = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count) }
        }
        guard kr == KERN_SUCCESS else { return }
        let page = Double(vm_kernel_page_size)
        memoryUsed = (Double(stats.active_count) + Double(stats.wire_count) + Double(stats.compressor_page_count)) * page
    }

    private func readDisk() {
        let v = try? URL(fileURLWithPath: "/").resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeTotalCapacityKey])
        diskFree = Double(v?.volumeAvailableCapacityForImportantUsage ?? 0)
        diskTotal = Double(v?.volumeTotalCapacity ?? 1)
    }

    /// Bytes in and out per second across every network interface except loopback.
    private func readNetwork() {
        var head: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&head) == 0 else { return }
        defer { freeifaddrs(head) }
        var inb: UInt64 = 0, outb: UInt64 = 0
        var p = head
        while let a = p {
            if let addr = a.pointee.ifa_addr, addr.pointee.sa_family == UInt8(AF_LINK),
               Int32(a.pointee.ifa_flags) & IFF_LOOPBACK == 0, let data = a.pointee.ifa_data {
                let d = data.assumingMemoryBound(to: if_data.self).pointee
                inb += UInt64(d.ifi_ibytes); outb += UInt64(d.ifi_obytes)
            }
            p = a.pointee.ifa_next
        }
        let now = Date()
        if let last = lastNet, inb >= last.inb, outb >= last.outb {
            let dt = max(now.timeIntervalSince(last.at), 0.5)
            netIn = Double(inb - last.inb) / dt
            netOut = Double(outb - last.outb) / dt
        }
        lastNet = (inb, outb, now)
    }

    /// Smooth sample history for screenshots, so marketing images never show this Mac's real activity.
    func loadDemo() {
        timer?.invalidate(); timer = nil; viewers = 1_000
        let n = Self.historyLength
        cpuHistory = (0..<n).map { i in 0.18 + 0.12 * sin(Double(i) / 5) + 0.08 * sin(Double(i) / 1.7) + (i > 44 && i < 52 ? 0.28 : 0) }
        memHistory = (0..<n).map { i in 0.62 + 0.04 * sin(Double(i) / 9) }
        inHistory = (0..<n).map { i in 180_000 + 120_000 * sin(Double(i) / 4) + (i % 13 == 0 ? 400_000 : 0) }
        outHistory = (0..<n).map { i in 40_000 + 25_000 * sin(Double(i) / 6 + 1) }
        cpu = cpuHistory.last ?? 0.2
        cores = [0.42, 0.31, 0.55, 0.22, 0.12, 0.08, 0.18, 0.06, 0.1, 0.04]
        memoryUsed = memoryTotal * (memHistory.last ?? 0.6)
        netIn = inHistory.last ?? 0; netOut = outHistory.last ?? 0
        battery = BatteryInfo(percent: 82, charging: false, onAC: false, minutesLeft: 312)
        diskFree = 220e9; diskTotal = 494e9
    }

    static func rate(_ bps: Double) -> String {
        switch bps {
        case ..<1024: return String(format: "%.0f B/s", bps)
        case ..<(1024 * 1024): return String(format: "%.0f KB/s", bps / 1024)
        default: return String(format: "%.1f MB/s", bps / 1024 / 1024)
        }
    }
}

// MARK: - Charts

/// A smooth line through `values`, sliding left by one step as `phase` goes from 1 to 0.
struct FlowLine: Shape {
    var values: [Double]
    var ceiling: Double
    var phase: CGFloat = 0
    var closed = false

    func path(in r: CGRect) -> Path {
        let n = values.count
        guard n > 2 else { return Path() }
        let step = r.width / CGFloat(n - 2)
        let top = max(ceiling, 0.0001)
        let pts = values.enumerated().map { i, v in
            CGPoint(x: r.minX + (CGFloat(i) - 1 + phase) * step, y: r.maxY - CGFloat(min(v / top, 1)) * r.height * 0.92 - 1)
        }
        var p = Path()
        p.move(to: pts[0])
        for i in 1..<n {
            // Catmull–Rom through the samples.
            let p0 = pts[max(i - 2, 0)], p1 = pts[i - 1], p2 = pts[i], p3 = pts[min(i + 1, n - 1)]
            p.addCurve(to: p2, control1: CGPoint(x: p1.x + (p2.x - p0.x) / 6, y: p1.y + (p2.y - p0.y) / 6),
                       control2: CGPoint(x: p2.x - (p3.x - p1.x) / 6, y: p2.y - (p3.y - p1.y) / 6))
        }
        if closed {
            p.addLine(to: CGPoint(x: pts[n - 1].x, y: r.maxY)); p.addLine(to: CGPoint(x: pts[0].x, y: r.maxY)); p.closeSubpath()
        }
        return p
    }
}

/// A live chart that scrolls one step every time `tick` changes.
struct FlowChart: View {
    let values: [Double]
    let tick: Int
    let color: Color
    var ceiling: Double = 1
    var second: [Double]? = nil
    var secondColor: Color = .white
    @Local private var slide: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let step = geo.size.width / CGFloat(max(values.count - 2, 1))
            ZStack {
                VStack(spacing: 0) {
                    ForEach(0..<3, id: \.self) { _ in
                        Rectangle().fill(.white.opacity(0.05)).frame(height: 0.5)
                        Spacer(minLength: 0)
                    }
                }
                // The curves are built once per sample and slid left with a cheap offset animation.
                ZStack {
                    FlowLine(values: values, ceiling: ceiling, closed: true)
                        .fill(LinearGradient(colors: [color.opacity(0.38), color.opacity(0.02)], startPoint: .top, endPoint: .bottom))
                    FlowLine(values: values, ceiling: ceiling)
                        .stroke(color.opacity(0.25), style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                    FlowLine(values: values, ceiling: ceiling)
                        .stroke(color, style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                    if let second {
                        FlowLine(values: second, ceiling: ceiling)
                            .stroke(secondColor, style: StrokeStyle(lineWidth: 1.2, lineCap: .round, lineJoin: .round, dash: [2.5, 2.5]))
                    }
                }
                .drawingGroup()
                .offset(x: slide * step)
            }
        }
        .clipShape(Rectangle())
        .mask(LinearGradient(colors: [.clear, .black, .black], startPoint: .leading, endPoint: UnitPoint(x: 0.18, y: 0.5)))
        .onChange(of: tick) { _, _ in
            var t = Transaction(); t.disablesAnimations = true
            withTransaction(t) { slide = 1 }
            withAnimation(.linear(duration: 2)) { slide = 0 }
        }
    }
}

struct Card<Content: View>: View {
    var padding: CGFloat = 12
    var tint: Color? = nil
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(LinearGradient(colors: [.white.opacity(0.085), .white.opacity(0.035)], startPoint: .top, endPoint: .bottom))
                if let tint {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(RadialGradient(colors: [tint.opacity(0.16), .clear], center: .topLeading, startRadius: 0, endRadius: 220))
                }
            }
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white.opacity(0.07), lineWidth: 0.8))
    }
}

struct CardLabel: View {
    let text: String
    var symbol: String? = nil
    var color: Color = .white
    var body: some View {
        HStack(spacing: 5) {
            if let symbol { Image(systemName: symbol).font(.system(size: 9, weight: .bold)).foregroundStyle(color) }
            Text(text.uppercased()).font(.system(size: 9, weight: .bold)).tracking(1.3).foregroundStyle(.white.opacity(0.5))
        }
    }
}

// MARK: - Pane

struct SystemPane: View {
    @ObservedObject var model: SystemModel
    @Environment(\.brimAccent) private var accent
    private let gb = 1_073_741_824.0
    private let memColor = Color(0.45, 0.72, 1)
    private let netIn = Color(0.4, 0.92, 0.7)
    private let netOut = Color(0.98, 0.6, 0.85)

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                Card(tint: accent) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline) {
                            CardLabel(text: "CPU", symbol: "cpu", color: accent)
                            Spacer()
                            HStack(alignment: .firstTextBaseline, spacing: 1) {
                                Text("\(Int(model.cpu * 100))").font(.system(size: 22, weight: .light, design: .rounded).monospacedDigit())
                                    .contentTransition(.numericText())
                                Text("%").font(.system(size: 11, weight: .medium)).foregroundStyle(.white.opacity(0.5))
                            }
                        }
                        FlowChart(values: model.cpuHistory, tick: model.tick, color: accent)
                        CoreBars(cores: model.cores, color: accent).frame(height: 16)
                    }
                }
                .frame(width: 236)
                .bloom(0)

                Card(tint: memColor) {
                    VStack(alignment: .leading, spacing: 4) {
                        CardLabel(text: "Memory", symbol: "memorychip", color: memColor).fixedSize()
                        HStack(alignment: .firstTextBaseline, spacing: 3) {
                            Text(String(format: "%.1f", model.memoryUsed / gb)).font(.system(size: 19, weight: .light, design: .rounded).monospacedDigit())
                                .contentTransition(.numericText())
                            Text("of \(Int(model.memoryTotal / gb)) GB").font(.system(size: 9.5, weight: .medium)).foregroundStyle(.white.opacity(0.5))
                        }
                        .lineLimit(1).fixedSize()
                        FlowChart(values: model.memHistory, tick: model.tick, color: memColor)
                    }
                }
                .bloom(0.06)

                Card(tint: netIn) {
                    VStack(alignment: .leading, spacing: 6) {
                        CardLabel(text: "Network", symbol: "arrow.up.arrow.down", color: netIn)
                        HStack(spacing: 8) {
                            Label(SystemModel.rate(model.netIn), systemImage: "arrow.down").foregroundStyle(netIn)
                            Label(SystemModel.rate(model.netOut), systemImage: "arrow.up").foregroundStyle(netOut)
                        }
                        .font(.system(size: 9.5, weight: .semibold).monospacedDigit())
                        .lineLimit(1).fixedSize()
                        .labelStyle(TightLabel())
                        FlowChart(values: model.inHistory, tick: model.tick, color: netIn,
                                  ceiling: max(model.inHistory.max() ?? 0, model.outHistory.max() ?? 0, 50_000) * 1.15,
                                  second: model.outHistory, secondColor: netOut)
                    }
                }
                .bloom(0.12)

                VStack(spacing: 8) {
                    MiniRing(label: "Disk", value: 1 - model.diskFree / model.diskTotal, text: "\(Int(model.diskFree / 1e9))", unit: "GB free",
                             color: Color(0.55, 0.88, 0.6))
                    if let b = model.battery {
                        MiniRing(label: b.charging ? "Charging" : "Battery", value: Double(b.percent) / 100, text: "\(b.percent)", unit: "%",
                                 color: b.percent <= 20 && !b.onAC ? .red : Color(0.4, 0.9, 0.5))
                    }
                }
                .frame(width: 92)
                .bloom(0.18)
            }
            HStack(spacing: 14) {
                Label("Up \(uptime)", systemImage: "clock")
                Label("Thermal \(thermal)", systemImage: "thermometer.medium")
                Label("\(model.cores.count) cores", systemImage: "square.grid.3x3")
                Spacer()
            }
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(.white.opacity(0.4))
            .labelStyle(TightLabel())
            .padding(.horizontal, 4)
        }
        .padding(.horizontal, 6)
        .onAppear { model.begin() }
        .onDisappear { model.end() }
    }

    private var uptime: String {
        let s = Int(ProcessInfo.processInfo.systemUptime)
        return s >= 86400 ? "\(s / 86400)d \(s / 3600 % 24)h" : "\(s / 3600)h \(s / 60 % 60)m"
    }
    private var thermal: String {
        switch ProcessInfo.processInfo.thermalState {
        case .nominal: "normal"; case .fair: "fair"; case .serious: "high"; case .critical: "critical"; @unknown default: "—"
        }
    }
}

struct TightLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 3) { configuration.icon; configuration.title }
    }
}

/// One bar per core, growing with its load.
struct CoreBars: View {
    let cores: [Double]
    let color: Color
    var body: some View {
        GeometryReader { geo in
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(Array(cores.enumerated()), id: \.offset) { _, v in
                    ZStack(alignment: .bottom) {
                        Capsule().fill(.white.opacity(0.07))
                        Capsule().fill(LinearGradient(colors: [color, color.opacity(0.5)], startPoint: .top, endPoint: .bottom))
                            .frame(height: max(2, geo.size.height * v))
                    }
                }
            }
            .animation(.spring(response: 0.7, dampingFraction: 0.75), value: cores)
        }
    }
}

struct MiniRing: View {
    let label: String
    let value: Double
    let text: String
    let unit: String
    let color: Color
    var body: some View {
        Card(padding: 8) {
            HStack(spacing: 8) {
                ZStack {
                    Circle().stroke(.white.opacity(0.09), lineWidth: 3.5)
                    Circle().trim(from: 0, to: min(max(value, 0.005), 1))
                        .stroke(AngularGradient(colors: [color.opacity(0.5), color], center: .center), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .shadow(color: color.opacity(0.6), radius: 3)
                        .animation(.spring(response: 0.8, dampingFraction: 0.8), value: value)
                }
                .frame(width: 26, height: 26)
                VStack(alignment: .leading, spacing: 0) {
                    Text(text).font(.system(size: 13, weight: .medium, design: .rounded).monospacedDigit())
                    Text(unit).font(.system(size: 7.5, weight: .semibold)).foregroundStyle(.white.opacity(0.45))
                    Text(label.uppercased()).font(.system(size: 7, weight: .bold)).tracking(0.8).foregroundStyle(.white.opacity(0.35))
                }
            }
        }
    }
}
