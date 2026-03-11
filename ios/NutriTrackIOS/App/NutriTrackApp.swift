import SwiftUI

@main
struct NutriTrackApp: App {
    @State private var authVM = AuthViewModel()
    @State private var networkMonitor = NetworkMonitor.shared

    var body: some Scene {
        WindowGroup {
            AppView()
                .environment(authVM)
                .overlay(alignment: .top) {
                    if !networkMonitor.isConnected {
                        offlineBanner
                    }
                }
        }
    }

    private var offlineBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "wifi.slash")
            Text("No Internet Connection")
                .font(.subheadline.weight(.medium))
        }
        .foregroundStyle(.white)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(.red.gradient)
        .transition(.move(edge: .top).combined(with: .opacity))
        .animation(.easeInOut, value: networkMonitor.isConnected)
    }
}
