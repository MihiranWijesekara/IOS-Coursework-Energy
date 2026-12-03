//
//  OutlineButton.swift
//  ios-final-coursework
//

import SwiftUI

public struct OutlineButton: View {
    public let title: String
    public let action: () -> Void

    public init(title: String, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline.weight(.bold))
                .foregroundColor(EnergyLensTheme.accentGreen)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(EnergyLensTheme.cardBackground)
                .cornerRadius(14)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(EnergyLensTheme.fieldBorder, lineWidth: 1.2)
                )
        }
        .accessibilityLabel(title)
    }
}
