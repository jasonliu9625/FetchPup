import Foundation

enum TypingMode: String, CaseIterable, Identifiable {
    case smart, always
    static func migratePreference(in prefs: UserDefaults) {
        if prefs.string(forKey:"typingMode") == "companion" {
            prefs.set(smart.rawValue,forKey:"typingMode")
        }
    }

    var id: String { rawValue }
    var name: String {
        switch self {
        case .smart: return "智能模式"
        case .always: return "始终显示"
        }
    }
    var detail: String {
        switch self {
        case .smart: return "按键时，小狗和小球隐藏。移动或点击鼠标后重新出现。"
        case .always: return "按键和拖动时也保持显示，小狗照常追球。"
        }
    }
}

struct Avoidance {
    enum Action: Equatable { case follow, hide }
    private var lastCount: UInt32?
    private var anchor: CGPoint?
    private var pressedAt: CGPoint?
    private var dragging = false

    mutating func update(mode: TypingMode, count: UInt32, point: CGPoint,
                         buttons: Int, clicked: Bool) -> Action {
        let typed = lastCount.map { $0 != count } ?? false
        lastCount = count
        guard mode != .always else {
            lastCount = nil
            anchor = nil
            pressedAt = nil
            dragging = false
            return .follow
        }

        func moved(from start: CGPoint) -> Bool {
            hypot(point.x-start.x,point.y-start.y) >= 5
        }
        if buttons & 1 != 0 {
            if let start = pressedAt { dragging = dragging || moved(from:start) }
            else { pressedAt = point }
        } else {
            pressedAt = nil
            dragging = false
        }
        if clicked || buttons != 0 {
            anchor = nil
        } else if typed {
            anchor = point
        } else if let start = anchor, moved(from:start) {
            anchor = nil
        }
        return dragging || anchor != nil ? .hide : .follow
    }
}
