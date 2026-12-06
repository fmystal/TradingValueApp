import SwiftUI

/// Pantalla de carga con la identidad de la app. Se muestra al arrancar mientras se
/// preparan los datos; el sistema enseña antes el mismo color de fondo (`LaunchBackground`).
struct SplashView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isShowingContent = false

    var body: some View {
        GeometryReader { geometry in
            let height = geometry.size.height
            ZStack {
                LinearGradient(
                    colors: [.splashTop, .splashBottom],
                    startPoint: .top,
                    endPoint: .bottom
                )
                SplashWaves()

                VStack(spacing: 0) {
                    Spacer()
                        .frame(height: height * 0.29)
                    Image(.brandLogo)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 112)
                        .accessibilityHidden(true)
                    Text("Trading Value App")
                        .font(.largeTitle.bold())
                        .foregroundStyle(.white)
                        .padding(.top, 28)
                    Text("Valoración fundamental de compañías mediante el flujo de caja")
                        .font(.title3)
                        .foregroundStyle(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                        .padding(.top, 12)
                        .padding(.horizontal, 40)
                    Spacer()
                    ProgressView()
                        .controlSize(.large)
                        .tint(.white.opacity(0.7))
                        .accessibilityLabel("Cargando")
                    Spacer()
                        .frame(height: height * 0.30)
                }
                .opacity(isShowingContent ? 1 : 0)
                .scaleEffect(isShowingContent || reduceMotion ? 1 : 0.96)
            }
        }
        .ignoresSafeArea()
        .environment(\.colorScheme, .dark)
        .onAppear {
            withAnimation(reduceMotion ? .none : .easeOut(duration: 0.35)) {
                isShowingContent = true
            }
        }
    }
}

/// Ondas decorativas de la parte inferior.
private struct SplashWaves: View {
    var body: some View {
        ZStack {
            // Onda azul, detrás.
            WaveShape(start: 0.80, control: 0.92, end: 0.86)
                .fill(Color(red: 0.03, green: 0.18, blue: 0.42).opacity(0.7))
            // Onda verde azulada que sube hacia la derecha.
            WaveShape(start: 0.90, control: 0.86, end: 0.70)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.0, green: 0.27, blue: 0.45).opacity(0.0),
                            Color(red: 0.0, green: 0.48, blue: 0.50),
                            Color(red: 0.08, green: 0.78, blue: 0.48),
                        ],
                        startPoint: .bottomLeading,
                        endPoint: .topTrailing
                    )
                )
                .overlay {
                    // Funde la onda con el fondo hacia abajo.
                    WaveShape(start: 0.90, control: 0.86, end: 0.70)
                        .fill(
                            LinearGradient(
                                colors: [.clear, .clear, .splashBottom.opacity(0.85)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                }
        }
        .accessibilityHidden(true)
    }
}

/// Onda que va del borde izquierdo al derecho y se cierra por abajo.
/// Las posiciones verticales se expresan como fracción de la altura.
private nonisolated struct WaveShape: Shape {
    let start: CGFloat
    let control: CGFloat
    let end: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.height * start))
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.height * end),
            control1: CGPoint(x: rect.width * 0.35, y: rect.height * control),
            control2: CGPoint(x: rect.width * 0.6, y: rect.height * control)
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

extension Color {
    /// Coincide con `LaunchBackground` para que no haya salto al pasar de la pantalla del sistema.
    static let splashTop = Color(red: 1 / 255, green: 26 / 255, blue: 64 / 255)
    static let splashBottom = Color(red: 0, green: 30 / 255, blue: 70 / 255)
}

#Preview {
    SplashView()
}
