import SwiftUI
import Testing
@testable import bryco_app

@MainActor
@Suite("Firework")
struct FireworkTests {
    private let firework = Firework(launch: 1, center: .center, radius: 0.2, outer: .green, inner: .yellow)

    @Test("Espera a vez, sobe, abre e some")
    func lifeOfAFirework() {
        #expect(firework.stage(at: 0.5) == .waiting)
        #expect(firework.stage(at: 1) == .climbing(0))
        #expect(firework.stage(at: 1 + Firework.climb) == .open(growth: 0, fade: 0))
        #expect(firework.stage(at: 5) == .waiting)
    }

    @Test("O show recomeça")
    func showStartsOver() {
        #expect(firework.stage(at: 1 + Firework.showLength) == .climbing(0))
    }

    @Test("As chaves são espelhadas")
    func bracesMirrorEachOther() {
        let open = Firework(launch: 0, center: .center, radius: 1, outer: .green, inner: .green, figure: .openBrace)
        let close = Firework(launch: 0, center: .center, radius: 1, outer: .green, inner: .green, figure: .closeBrace)
        #expect(open.sparks.map { CGPoint(x: -$0.end.x, y: $0.end.y) } == close.sparks.map(\.end))
    }
}
