import SwiftUI

/// The button it's on as it would be without it, with a line in the log for
/// each press. A ShareLink doesn't say when it's pressed or what came of it.
struct LoggedButtonStyle: PrimitiveButtonStyle {
    let line: LogMessage

    func makeBody(configuration: Configuration) -> some View {
        Button(role: configuration.role) {
            LogFile.write(line)
            configuration.trigger()
        } label: {
            configuration.label
        }
    }
}
