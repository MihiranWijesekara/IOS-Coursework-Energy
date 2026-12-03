//
//  EnergyLensTheme.swift
//  ios-final-coursework
//
//  Adaptive Light/Dark color tokens and Dynamic Type helpers for EnergyLens.
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

public enum EnergyLensTheme {
    private static func adaptive(light: UIColor, dark: UIColor) -> Color {
        #if canImport(UIKit)
        Color(UIColor { traits in
            traits.userInterfaceStyle == .dark ? dark : light
        })
        #else
        Color(light)
        #endif
    }

    // Primary Brand Gradients
    public static let brandGradient = LinearGradient(
        colors: [
            Color(red: 0.05, green: 0.20, blue: 0.16),
            Color(red: 0.12, green: 0.48, blue: 0.30)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let cardGradient = LinearGradient(
        colors: [
            Color(red: 0.07, green: 0.24, blue: 0.19),
            Color(red: 0.14, green: 0.54, blue: 0.34)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    public static let buttonGradient = LinearGradient(
        colors: [
            Color(red: 0.07, green: 0.27, blue: 0.21),
            Color(red: 0.11, green: 0.46, blue: 0.29)
        ],
        startPoint: .leading,
        endPoint: .trailing
    )

    public static let scanningBlueGradient = LinearGradient(
        colors: [
            Color(red: 0.06, green: 0.38, blue: 0.52),
            Color(red: 0.08, green: 0.45, blue: 0.59)
        ],
        startPoint: .leading,
        endPoint: .trailing
    )

    // Adaptive Surface Colors (Light & Dark Mode)
    public static let splashBackground = Color(red: 0.65, green: 0.94, blue: 0.78)
    public static let screenBackground = adaptive(
        light: UIColor(red: 0.97, green: 0.97, blue: 0.99, alpha: 1.0),
        dark: UIColor(red: 0.07, green: 0.09, blue: 0.12, alpha: 1.0)
    )
    public static let cardBackground = adaptive(
        light: .white,
        dark: UIColor(red: 0.12, green: 0.15, blue: 0.19, alpha: 1.0)
    )
    public static let secondarySurface = adaptive(
        light: UIColor(red: 0.96, green: 0.97, blue: 0.98, alpha: 1.0),
        dark: UIColor(red: 0.16, green: 0.19, blue: 0.24, alpha: 1.0)
    )

    public static let accentGreen = adaptive(
        light: UIColor(red: 0.09, green: 0.53, blue: 0.31, alpha: 1.0),
        dark: UIColor(red: 0.22, green: 0.78, blue: 0.50, alpha: 1.0)
    )
    public static let activeGreenLight = adaptive(
        light: UIColor(red: 0.89, green: 0.97, blue: 0.92, alpha: 1.0),
        dark: UIColor(red: 0.11, green: 0.26, blue: 0.18, alpha: 1.0)
    )

    public static let textPrimary = adaptive(
        light: UIColor(red: 0.07, green: 0.09, blue: 0.12, alpha: 1.0),
        dark: UIColor(red: 0.94, green: 0.96, blue: 0.98, alpha: 1.0)
    )
    public static let textSecondary = adaptive(
        light: UIColor(red: 0.42, green: 0.45, blue: 0.50, alpha: 1.0),
        dark: UIColor(red: 0.68, green: 0.72, blue: 0.78, alpha: 1.0)
    )
    public static let textMuted = adaptive(
        light: UIColor(red: 0.60, green: 0.64, blue: 0.70, alpha: 1.0),
        dark: UIColor(red: 0.50, green: 0.55, blue: 0.62, alpha: 1.0)
    )

    public static let fieldBorder = adaptive(
        light: UIColor(red: 0.90, green: 0.91, blue: 0.93, alpha: 1.0),
        dark: UIColor(red: 0.22, green: 0.26, blue: 0.32, alpha: 1.0)
    )
    public static let borderSubtle = adaptive(
        light: UIColor(red: 0.88, green: 0.90, blue: 0.92, alpha: 1.0),
        dark: UIColor(red: 0.20, green: 0.24, blue: 0.30, alpha: 1.0)
    )

    // Feature icon colors
    public static let iconGreenBg = Color(red: 0.18, green: 0.62, blue: 0.38)
    public static let iconOrangeBg = Color(red: 0.92, green: 0.42, blue: 0.25)
    public static let iconPurpleBg = Color(red: 0.56, green: 0.38, blue: 0.79)
    public static let iconTealBg = Color(red: 0.11, green: 0.58, blue: 0.59)
    public static let iconAmberBg = Color(red: 0.88, green: 0.53, blue: 0.19)

    // Semantic Cards & Alerts
    public static let darkNavyCard = Color(red: 0.07, green: 0.19, blue: 0.31)
    public static let alertYellowBg = adaptive(
        light: UIColor(red: 0.99, green: 0.95, blue: 0.78, alpha: 1.0),
        dark: UIColor(red: 0.26, green: 0.20, blue: 0.08, alpha: 1.0)
    )
    public static let alertYellowBorder = adaptive(
        light: UIColor(red: 0.97, green: 0.89, blue: 0.63, alpha: 1.0),
        dark: UIColor(red: 0.48, green: 0.36, blue: 0.12, alpha: 1.0)
    )
    public static let alertYellowText = adaptive(
        light: UIColor(red: 0.58, green: 0.40, blue: 0.05, alpha: 1.0),
        dark: UIColor(red: 0.98, green: 0.84, blue: 0.45, alpha: 1.0)
    )

    public static let infoSkyBlueBg = adaptive(
        light: UIColor(red: 0.88, green: 0.95, blue: 0.99, alpha: 1.0),
        dark: UIColor(red: 0.10, green: 0.20, blue: 0.28, alpha: 1.0)
    )
    public static let infoSkyBlueText = adaptive(
        light: UIColor(red: 0.07, green: 0.34, blue: 0.46, alpha: 1.0),
        dark: UIColor(red: 0.65, green: 0.88, blue: 0.98, alpha: 1.0)
    )

    public static let purpleCardBg = adaptive(
        light: UIColor(red: 0.93, green: 0.91, blue: 0.99, alpha: 1.0),
        dark: UIColor(red: 0.19, green: 0.16, blue: 0.29, alpha: 1.0)
    )
    public static let purpleText = adaptive(
        light: UIColor(red: 0.38, green: 0.24, blue: 0.65, alpha: 1.0),
        dark: UIColor(red: 0.78, green: 0.68, blue: 0.98, alpha: 1.0)
    )

    public static let mintHighlight = adaptive(
        light: UIColor(red: 0.90, green: 0.98, blue: 0.93, alpha: 1.0),
        dark: UIColor(red: 0.10, green: 0.24, blue: 0.17, alpha: 1.0)
    )
    public static let logoSkyBlue = Color(red: 0.75, green: 0.89, blue: 0.99)

    // Recognition UI Tokens (lowerCamelCase)
    public static let background = Color(red: 0.05, green: 0.08, blue: 0.12)
    public static let cyanAccent = Color(red: 0.0, green: 0.82, blue: 0.78)
    public static let emeraldGreen = Color(red: 0.13, green: 0.77, blue: 0.48)
    public static let alertOrange = Color(red: 0.98, green: 0.58, blue: 0.24)
    public static let dangerRed = Color(red: 0.94, green: 0.33, blue: 0.31)
    public static let royalBlue = Color(red: 0.25, green: 0.45, blue: 0.95)
    public static let textTertiary = Color(red: 0.55, green: 0.60, blue: 0.68)
}
