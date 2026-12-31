import SwiftUI

/// What went wrong, read aloud as soon as it appears.
struct EntryErrorLabel: View {
    let message: String

    var body: some View {
        Label(message, systemImage: "exclamationmark.circle.fill")
            .font(.subheadline)
            .foregroundStyle(EntryPalette.error)
            .fixedSize(horizontal: false, vertical: true)
            .onChange(of: message, initial: true) {
                AccessibilityNotification.Announcement(message).post()
            }
    }
}
