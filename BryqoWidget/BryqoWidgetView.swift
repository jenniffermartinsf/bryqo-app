import SwiftUI
import WidgetKit

/// A window into the valley. One line says what to do; the tap opens it.
struct BryqoWidgetView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.showsWidgetContainerBackground) private var showsScene
    let entry: BryqoEntry

    /// Under the small scene, where the text takes the whole width.
    private static let smallTextBand: CGFloat = 56

    var body: some View {
        let moment = entry.moment
        content(moment)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(moment.spoken(entry.state))
            .widgetURL(moment.deepLink.url)
            .containerBackground(for: .widget) {
                if family != .accessoryCircular {
                    Canvas { context, size in
                        ValleyPainter(moment: moment, textBand: family == .systemSmall ? Self.smallTextBand : 0)
                            .paint(&context, size: size)
                    }
                }
            }
    }

    @ViewBuilder
    private func content(_ moment: ValleyMoment) -> some View {
        if family == .accessoryCircular {
            lockScreen
        } else if showsScene {
            text(moment)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        } else {
            plain(moment)
        }
    }

    private func text(_ moment: ValleyMoment) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(moment.daysLabel)
                .font(.caption.weight(.medium))
                .foregroundStyle(Color(hex: 0xB9D3CC))
                .lineLimit(1)
            Text(moment.phrase)
                .font(family == .systemSmall ? .footnote.bold() : .subheadline.bold())
                .foregroundStyle(Color(hex: 0xF3F7F2))
                // The medium river is low: two lines would push the label up into the waves.
                .lineLimit(family == .systemSmall ? 2 : 1)
        }
        .minimumScaleFactor(0.65)
        .dynamicTypeSize(...(family == .systemSmall ? DynamicTypeSize.xxLarge : .large))
        .padding(.leading, 16)
        .padding(.trailing, family == .systemSmall ? 16 : 4)
        .padding(.bottom, 10)
        .modifier(BesideTheDam(isOn: family == .systemMedium, height: Self.smallTextBand))
    }

    /// Tinted or clear Home Screen and StandBy take the scene away: the number becomes text.
    private func plain(_ moment: ValleyMoment) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(moment.number, format: .number)
                .font(.system(size: 56, weight: .black))
                .lineLimit(1)
                .widgetAccentable()
            Text(moment.daysLabel)
                .font(.caption.weight(.medium))
            Spacer(minLength: 4)
            Text(moment.phrase)
                .font(.footnote.bold())
                .lineLimit(2)
        }
        .minimumScaleFactor(0.6)
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var lockScreen: some View {
        let progress: WidgetProgress? = if case .progress(let progress) = entry.state { progress } else { nil }
        return Gauge(value: progress?.goalFraction ?? 0) {
            Image(systemName: "flame.fill")
        } currentValueLabel: {
            Text(progress?.streakDays ?? 0, format: .number)
        }
        .gaugeStyle(.accessoryCircular)
    }
}

/// The text stops before the dam, on the right of the river; in the small widget it has its own band.
private struct BesideTheDam: ViewModifier {
    let isOn: Bool
    let height: CGFloat

    func body(content: Content) -> some View {
        if isOn {
            GeometryReader { proxy in
                content
                    .frame(width: proxy.size.width * 0.59, alignment: .leading)
                    .frame(height: proxy.size.height * 0.36, alignment: .bottom)
                    .frame(maxHeight: .infinity, alignment: .bottom)
            }
        } else {
            content.frame(height: height, alignment: .bottom)
        }
    }
}
