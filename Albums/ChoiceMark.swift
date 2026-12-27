import SwiftUI

/// The mark on a cover while the library selects: a ring, and a check on blue
/// once the album is chosen, as Files has them on the pictures in its grid.
///
/// Files' ring is 23.5 pt wide and 12.5 pt above the picture's edge on an
/// iPhone SE with iOS 27.2. Of the text styles, title2 comes nearest, with 22
/// pt, and the 11 pt below it put it at that place. No system value exists for
/// them or for the shadow, which keeps the white ring in sight on a white cover
/// and is half as strong under a check.
struct ChoiceMark: View {
    let isChosen: Bool

    var body: some View {
        Image(systemName: isChosen ? "checkmark.circle" : "circle")
            .foregroundStyle(.white)
            .background {
                if isChosen {
                    // Light mode's blue, in dark mode too. With Increase
                    // Contrast on, dark mode's is so light that the white
                    // check is hard to see on it, and light mode's is darker.
                    // The tint would stay dark mode's here, because UIKit
                    // gives it to the cell. Files' blue stays the same.
                    Image(systemName: "circle.fill")
                        .foregroundStyle(.blue)
                        .environment(\.colorScheme, .light)
                }
            }
            .font(.title2)
            .shadow(color: .black.opacity(isChosen ? 0.25 : 0.5), radius: 0.5, y: 0.5)
            .padding(.bottom, 11)
            // The cell's selected trait says it to VoiceOver.
            .accessibilityHidden(true)
    }
}
