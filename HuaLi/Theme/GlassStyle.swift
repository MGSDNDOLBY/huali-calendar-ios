import SwiftUI

// MARK: - Awe 风格液态玻璃降级层（iOS 17+ 毛玻璃 + 高光描边 + 轻投影）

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
                    shape.fill(.ultraThinMaterial)
                    if let tint = glass.tintColor {
                        shape.fill(tint.opacity(glass.opacity))
                    }
                }
                .overlay {
                    shape.stroke(
                        LinearGradient(
                            colors: [
                                .white.opacity(scheme == .dark ? 0.26 : 0.76),
                                .white.opacity(scheme == .dark ? 0.04 : 0.14)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.75
                    )
                }
                .shadow(color: .black.opacity(scheme == .dark ? 0.34 : 0.08), radius: 12, y: 4)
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
                    Capsule().fill(.ultraThinMaterial)
                }
            }
            .overlay {
                Capsule().stroke(
                    .white.opacity(prominent ? (scheme == .dark ? 0.2 : 0.32) : (scheme == .dark ? 0.24 : 0.65)),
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

// MARK: - 环境光背景（给玻璃提供折射层次）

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

            Circle()
                .fill(HualiPalette.accent(scheme).opacity(scheme == .dark ? 0.26 : 0.16))
                .frame(width: 340, height: 340)
                .blur(radius: 70)
                .offset(x: -140, y: -260)

            Circle()
                .fill(HualiPalette.gold.opacity(scheme == .dark ? 0.14 : 0.15))
                .frame(width: 300, height: 300)
                .blur(radius: 80)
                .offset(x: 150, y: 120)

            Circle()
                .fill(HualiPalette.jade.opacity(scheme == .dark ? 0.12 : 0.09))
                .frame(width: 280, height: 280)
                .blur(radius: 80)
                .offset(x: -120, y: 420)
        }
        .ignoresSafeArea()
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
