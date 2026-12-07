import SwiftData
import SwiftUI

@main
struct TradingValueApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: [StoredCompany.self, SavedAnalysis.self])
    }
}

/// Raíz de la navegación. Muestra la pantalla de carga mientras sincroniza las empresas de ejemplo.
struct RootView: View {
    /// Tiempo mínimo de la pantalla de carga, para que no sea un parpadeo.
    private static let minimumSplashDuration = Duration.milliseconds(1200)

    @Environment(\.modelContext) private var modelContext
    @State private var isLoading = true

    var body: some View {
        ZStack {
            NavigationStack {
                CompanyListView()
            }
            if isLoading {
                SplashView()
                    .transition(.opacity)
                    .zIndex(1)
            }
        }
        .statusBarHidden(isLoading)
        .task {
            let start = ContinuousClock.now
            SampleCompanies.synchronize(in: modelContext)
            try? await Task.sleep(until: start + Self.minimumSplashDuration, clock: .continuous)
            withAnimation(.easeOut(duration: 0.4)) {
                isLoading = false
            }
        }
    }
}
