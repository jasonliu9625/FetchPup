import Foundation

enum FollowDistance: String, CaseIterable {
    case near, medium, far

    var name: String {
        switch self {
        case .near: return "近"
        case .medium: return "适中"
        case .far: return "远"
        }
    }

    var extra: CGFloat {
        switch self {
        case .near: return 0
        case .medium: return 24
        case .far: return 56
        }
    }

    func waitingSide(x: CGFloat, screen: CGRect, scale: CGFloat, preferred: CGFloat) -> CGFloat {
        let margin = (95 + extra) * scale
        if x < screen.minX + margin { return 1 }
        if x > screen.maxX - margin { return -1 }
        return preferred
    }
}
