pragma Singleton
import QtQuick

QtObject {
    // Responsive breakpoint
    readonly property int wideBreakpoint: 720
    readonly property int sidePanelWidth: 360
    readonly property int navRailWidth: 68
    readonly property int bottomNavHeight: 60

    // Brand & Semantic Colors
    readonly property color primary: "#2563EB"
    readonly property color primaryLight: "#EFF6FF"
    readonly property color primaryBorder: "#BFDBFE"
    readonly property color accent: "#F59E0B"
    readonly property color cluster: "#EA580C"
    readonly property color highlight: "#E11D48"
    readonly property color danger: "#DC2626"

    // Surface & Border
    readonly property color surface: "#FFFFFF"
    readonly property color surfaceMuted: "#F8FAFC"
    readonly property color surfaceHover: "#F1F5F9"
    readonly property color border: "#E2E8F0"
    readonly property color divider: "#F1F5F9"

    // Text
    readonly property color textPrimary: "#0F172A"
    readonly property color textSecondary: "#475569"
    readonly property color textMuted: "#94A3B8"
    readonly property color verseHighlight: "#FEF3C7"

    // Radii & Spacing
    readonly property int radiusSmall: 8
    readonly property int radiusMedium: 12
    readonly property int radiusLarge: 18
    readonly property int spacingSmall: 6
    readonly property int spacingMedium: 12
    readonly property int spacingLarge: 18
}
