//
//  CustomBackButton.swift
//  ios-final-coursework
//

import SwiftUI

public struct CustomBackButton: View {
    public let title: String
    public let action: () -> Void

    public init(title: String, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: "chevron.left")
                    .font(.body.weight(.semibold))
                Text(title)
                    .font(.body.weight(.medium))
            }
            .foregroundColor(EnergyLensTheme.accentGreen)
        }
        .accessibilityLabel("Back to \(title)")
        .accessibilityHint("Navigates back to \(title)")
    }
}
