import XCTest
@testable import FetchPup

final class DistanceTests: XCTestCase {
    func testDistanceAndRoomAtEdges() {
        let screen = CGRect(x:-1440,y:0,width:1440,height:900)
        XCTAssertEqual(FollowDistance.allCases.map(\.extra),[0,24,56])
        for scale in [0.75,1.0,1.35] {
            for distance in FollowDistance.allCases {
                for x in stride(from:screen.minX,through:screen.maxX,by:5) {
                    for side in [-1.0,1.0] {
                        let dir = distance.waitingSide(x:x,screen:screen,scale:scale,preferred:side)
                        let target = x + dir*(50+distance.extra)*scale
                        XCTAssertGreaterThanOrEqual(target,screen.minX+36*scale)
                        XCTAssertLessThanOrEqual(target,screen.maxX-36*scale)
                    }
                }
            }
        }
    }
}
