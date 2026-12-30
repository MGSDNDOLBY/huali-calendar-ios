import SwiftUI

// MARK: - Awe 风格液态玻璃降级层（轻量半透明填充 + 高光描边，避免大量实时模糊）

struct HualiGlass: Equatable {
    enum Kind: Equatable { case regular, identity }
    var kind: Kind = .regular
    var tintColor: Color?
    var opacity: Double = 1

    static var regular: HualiGlass { HualiGlass() }
    static var identity: HualiGlass { HualiGlass(kind: .identity) }

    func tint(_ color: Color, opacity: Double = 1) -> HualiGlass {
        var copy = self
        copy.tintColor = color
        copy.opacity = opacity
        return copy
    }
}

private struct GlassModifier<S: Shape>: ViewModifier {
    let glass: HualiGlass
    let shape: S
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        if glass.kind == .identity {
            content
        } else {
            content.background {
                ZStack {
                    shape.fill(scheme == .dark ? Color.white.opacity(0.065) : Color.white.opacity(0.62))
                    if let tint = glass.tintColor {
                        shape.fill(tint.opacity(glass.opacity))
                    }
                }
                .overlay {
                    shape.stroke(
                        LinearGradient(
                            colors: [
                                .white.opacity(scheme == .dark ? 0.26 : 0.78),
                                .white.opacity(scheme == .dark ? 0.05 : 0.16)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.75
                    )
                }
            }
        }
    }
}

extension View {
    func hualiGlass<S: Shape>(_ glass: HualiGlass = .regular, in shape: S) -> some View {
        modifier(GlassModifier(glass: glass, shape: shape))
    }
}

// MARK: - 玻璃胶囊按钮

struct GlassCapsuleStyle: ButtonStyle {
    var prominent = false
    var tint: Color? = nil

    func makeBody(configuration: Configuration) -> some View {
        GlassCapsuleBody(configuration: configuration, prominent: prominent, tint: tint)
    }
}

private struct GlassCapsuleBody: View {
    let configuration: ButtonStyleConfiguration
    let prominent: Bool
    let tint: Color?
    @Environment(\.colorScheme) private var scheme
    @Environment(\.tintColor) private var themeTint

    var body: some View {
        configuration.label
            .foregroundStyle(prominent ? .white : (tint ?? themeTint))
            .background {
                if prominent {
                    Capsule().fill(tint ?? themeTint)
                } else {
                    Capsule().fill(scheme == .dark ? Color.white.opacity(0.085) : Color.white.opacity(0.7))
                }
            }
            .overlay {
                Capsule().stroke(
                    .white.opacity(prominent ? (scheme == .dark ? 0.2 : 0.32) : (scheme == .dark ? 0.22 : 0.65)),
                    lineWidth: 0.7
                )
            }
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.78 : 1)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == GlassCapsuleStyle {
    static var glassCapsule: GlassCapsuleStyle { GlassCapsuleStyle() }
    static var glassCapsuleProminent: GlassCapsuleStyle { GlassCapsuleStyle(prominent: true) }
}

// MARK: - 主题色与环境

private struct ThemeTintKey: EnvironmentKey {
    static let defaultValue: Color = Color(red: 0.78, green: 0.23, blue: 0.24)
}

extension EnvironmentValues {
    var tintColor: Color {
        get { self[ThemeTintKey.self] }
        set { self[ThemeTintKey.self] = newValue }
    }
}

enum HualiPalette {
    static let vermilion = Color(red: 0.78, green: 0.23, blue: 0.24)
    static let vermilionDark = Color(red: 0.93, green: 0.41, blue: 0.36)
    static let gold = Color(red: 0.76, green: 0.56, blue: 0.28)
    static let jade = Color(red: 0.18, green: 0.52, blue: 0.44)
    static let ink = Color(red: 0.11, green: 0.11, blue: 0.13)

    static func accent(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? vermilionDark : vermilion
    }
}

extension Font {
    static func hualiSerif(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .custom("Songti SC", size: size).weight(weight)
    }
}

// MARK: - 环境光背景（纯渐变叠加，无高斯模糊，GPU 开销极低）

struct AmbientBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            LinearGradient(
                colors: scheme == .dark
                    ? [Color(red: 0.09, green: 0.07, blue: 0.09), Color(red: 0.14, green: 0.08, blue: 0.10)]
                    : [Color(red: 0.98, green: 0.965, blue: 0.95), Color(red: 0.945, green: 0.955, blue: 0.98)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            GeometryReader { proxy in
                let w = proxy.size.width
                let h = proxy.size.height
                let alphaBoost: Double = scheme == .dark ? 1.0 : 0.78
                ZStack {
                    RadialGradient(
                        colors: [HualiPalette.accent(scheme).opacity(scheme == .dark ? 0.24 : 0.13), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 300
                    )
                    .frame(width: 600, height: 600)
                    .position(x: w * 0.12, y: h * 0.08)

                    RadialGradient(
                        colors: [HualiPalette.gold.opacity((scheme == .dark ? 0.14 : 0.15) * alphaBoost), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 280
                    )
                    .frame(width: 560, height: 560)
                    .position(x: w * 0.95, y: h * 0.55)

                    RadialGradient(
                        colors: [HualiPalette.jade.opacity((scheme == .dark ? 0.12 : 0.09) * alphaBoost), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 260
                    )
                    .frame(width: 520, height: 520)
                    .position(x: w * 0.1, y: h * 0.9)
                }
            }
            .ignoresSafeArea()
        }
        .drawingGroup(opaque: false, colorMode: .nonLinear)
    }
}

// MARK: - 玻璃圆形图标按钮

struct GlassIconButton: View {
    let symbol: String
    let action: () -> Void
    var prominent = false
    @Environment(\.tintColor) private var tint

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .frame(width: 36, height: 36)
        }
        .buttonStyle(GlassCapsuleStyle(prominent: prominent))
    }
}
