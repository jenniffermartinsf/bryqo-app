import Foundation
import Testing
@testable import bryco_app

@MainActor
@Suite("Diorama motion")
struct DioramaMotionTests {
    @Test("A started work never looks empty, nor finished early", arguments: [
        (0, 3, 0), (1, 3, 2), (2, 3, 3), (3, 3, 5), (1, 20, 1), (19, 20, 4), (0, 0, 0),
    ])
    func damStage(completed: Int, total: Int, expected: Int) {
        #expect(DioramaMotion.damStage(completed: completed, total: total) == expected)
    }

    @Test("The dam is the axis: far things slide one way, near ones the other")
    func parallax() {
        #expect(abs(DioramaMotion.parallax(distance: 10.9)) < 0.0001)
        #expect(DioramaMotion.parallax(distance: 40) < 0)
        #expect(DioramaMotion.parallax(distance: 8.2) > 0)
    }

    @Test("The ground gets nearer down the picture")
    func ground() {
        let distances = stride(from: -0.03, through: 1.03, by: 0.02).map(DioramaMotion.groundDistance)

        #expect(zip(distances, distances.dropFirst()).allSatisfy { $0 >= $1 })
        #expect(DioramaMotion.groundDistance(y: 0) == 40)
        #expect(DioramaMotion.groundDistance(y: 1.03) == 8.2)
    }

    @Test("Fireflies stay in the scene and their light between 0 and 1")
    func fireflies() {
        for index in 0..<DioramaMotion.fireflyCount {
            for second in stride(from: 0.0, to: 120, by: 1.7) {
                let firefly = DioramaMotion.firefly(index, at: second)
                #expect((0...1).contains(firefly.position.x))
                #expect((0.3...1).contains(firefly.position.y))
                #expect((0...1).contains(firefly.glow))
            }
        }
    }

    @Test("Brix's eyes are open most of the time")
    func blinking() {
        #expect(DioramaMotion.isBlinking(at: 3.2))
        #expect(DioramaMotion.isBlinking(at: 9.4 + 7.65))
        #expect(!DioramaMotion.isBlinking(at: 1))
    }

    @Test("Every layer of the scene is in the app")
    func artLoads() async throws {
        let art = try #require(await DioramaArt.load())

        #expect(art.landscape.count == 24)
        #expect(art.wheel.count == 16)
        #expect(art.dam.count == DioramaMotion.damStages)
    }
}
