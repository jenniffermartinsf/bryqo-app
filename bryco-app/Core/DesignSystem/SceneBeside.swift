import SwiftUI

extension CGSize {
    /// A phone on its side, an iPhone Duo closed, an iPad in landscape: a scene on top would push
    /// the text off the screen, or be cropped down to Brix's chest.
    nonisolated var isWide: Bool { width > height * 1.1 }

    /// So low that a drawing above the text leaves no room to read.
    nonisolated var isShort: Bool { height < 480 }
}

/// On a wide screen, puts the scene on the left, from edge to edge, and the page beside it. On any
/// other, only the page, which then shows the scene itself, on top.
struct SceneBeside<Scene: View, Page: View>: View {
    var isActive = true
    @ViewBuilder let scene: Scene
    /// Receives whether the scene is out of it. The page keeps its state when the screen changes,
    /// as when an iPhone Duo opens.
    @ViewBuilder let page: (Bool) -> Page

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        GeometryReader { proxy in
            let isBeside = isActive && proxy.size.isWide
            HStack(spacing: 0) {
                // Text at the accessibility sizes needs the whole width.
                if isBeside, !dynamicTypeSize.isAccessibilitySize {
                    Color.clear
                        .frame(width: proxy.size.width * 0.4)
                        .background {
                            scene
                                .overlay { fade }
                                .ignoresSafeArea(edges: [.top, .bottom, .leading])
                        }
                }
                page(isBeside).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private var fade: some View {
        LinearGradient(
            stops: [.init(color: BryqoTheme.background.opacity(0), location: 0.7), .init(color: BryqoTheme.background, location: 1)],
            startPoint: .leading, endPoint: .trailing
        )
    }
}
