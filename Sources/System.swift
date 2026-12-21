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

final class SystemModel: ObservableObject {
    @Published var cpu: Double = 0
    @Published var memoryUsed: Double = 0
    @Published var memoryTotal = Double(ProcessInfo.processInfo.physicalMemory)
    @Published var diskFree: Double = 0
    @Published var diskTotal: Double = 1
    @Published var battery: BatteryInfo?
    private var lastTicks: (busy: UInt64, total: UInt64)?
    private var timer: Timer?

    func begin() {
        refresh()
        let t = Timer(timeInterval: 2, repeats: true) { [weak self] _ in self?.refresh() }
        t.tolerance = 0.5
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }
    func end() { timer?.invalidate(); timer = nil }

    func refresh() { readCPU(); readMemory(); readDisk(); refreshBattery() }

    func refreshBattery() {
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
}

struct SystemPane: View {
    @ObservedObject var model: SystemModel

    var body: some View {
        let gb = 1_073_741_824.0
        VStack(spacing: 12) {
            HStack(spacing: 0) {
                Gauge(label: "CPU", value: model.cpu, text: "\(Int(model.cpu * 100))%",
                      color: Color(red: 0.98, green: 0.55, blue: 0.25))
                Gauge(label: "Memory", value: model.memoryUsed / model.memoryTotal,
                      text: String(format: "%.1f", model.memoryUsed / gb), unit: "of \(Int(model.memoryTotal / gb)) GB",
                      color: Color(red: 0.45, green: 0.7, blue: 1))
                Gauge(label: "Disk", value: 1 - model.diskFree / model.diskTotal,
                      text: "\(Int(model.diskFree / 1e9))", unit: "GB free", color: Color(red: 0.55, green: 0.85, blue: 0.55))
                if let b = model.battery {
                    Gauge(label: b.charging ? "Charging" : b.onAC ? "On power" : "Battery", value: Double(b.percent) / 100,
                          text: "\(b.percent)%", unit: b.minutesLeft.map { "\($0 / 60)h \($0 % 60)m" },
                          color: b.percent <= 20 && !b.onAC ? .red : Color(red: 0.4, green: 0.9, blue: 0.5))
                }
            }
            Text("Up \(uptime) · Thermal \(thermal)")
                .font(.system(size: 10.5)).foregroundStyle(.white.opacity(0.4))
        }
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

struct Gauge: View {
    let label: String
    let value: Double
    let text: String
    var unit: String? = nil
    let color: Color
    var body: some View {
        VStack(spacing: 7) {
            ZStack {
                Circle().stroke(.white.opacity(0.09), lineWidth: 5)
                Circle().trim(from: 0, to: min(max(value, 0.005), 1))
                    .stroke(color, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.6, dampingFraction: 0.8), value: value)
                VStack(spacing: 0) {
                    Text(text).font(.system(size: 15, weight: .medium, design: .rounded).monospacedDigit())
                    if let unit { Text(unit).font(.system(size: 7.5, weight: .medium)).foregroundStyle(.white.opacity(0.45)) }
                }
            }
            .frame(width: 74, height: 74)
            Text(label.uppercased()).font(.system(size: 8.5, weight: .bold)).tracking(1.2).foregroundStyle(.white.opacity(0.45))
        }
        .frame(maxWidth: .infinity)
    }
}
