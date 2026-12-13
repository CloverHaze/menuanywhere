import Foundation

/// AX calls happen on workers. Only the main thread touches the short-lived menu-bar cache.
final class MenuSource {
    private let reader: MenuReading
    private let worker = DispatchQueue(label: "MenuAnywhere.accessibility", qos: .userInitiated, attributes: .concurrent)
    private var cache: [pid_t: (expires: TimeInterval, nodes: [MenuNode])] = [:]

    init(reader: MenuReading = AXMenuReader()) { self.reader = reader }

    func invalidate(pid: pid_t) { cache.removeValue(forKey: pid) }

    func topLevel(pid: pid_t, completion: @escaping ([MenuNode]) -> Void) {
        let now = ProcessInfo.processInfo.systemUptime
        cache = cache.filter { $0.value.expires > now }
        if let entry = cache[pid] {
            completion(entry.nodes)
            return
        }
        worker.async { [reader, weak self] in
            let nodes = reader.topLevel(pid: pid)
            onMenuRunLoop {
                if !nodes.isEmpty { self?.cache[pid] = (ProcessInfo.processInfo.systemUptime + 1.25, nodes) }
                completion(nodes)
            }
        }
    }

    func children(_ reference: MenuReference, completion: @escaping ([MenuNode]) -> Void) {
        worker.async { [reader] in
            let rows = reader.children(of: reference)
            onMenuRunLoop { completion(rows) }
        }
    }

    func press(_ reference: MenuReference, completion: @escaping (Bool) -> Void) {
        worker.async { [reader] in
            let result = reader.press(reference)
            onMenuRunLoop { completion(result) }
        }
    }
}

func onMenuRunLoop(_ perform: @escaping () -> Void) {
    // AppKit's native menu loop can suspend work queued to the main dispatch queue.
    let loop = CFRunLoopGetMain()
    CFRunLoopPerformBlock(loop, [RunLoop.Mode.common.rawValue, RunLoop.Mode.eventTracking.rawValue] as CFArray, perform)
    CFRunLoopWakeUp(loop)
}
