import Combine
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: AppStore
    @State private var showingAddApp = false
    @State private var showingCreateInstance = false
    @State private var showingActivatePro = false
    @State private var showingDeviceManagement = false
    @State private var refreshToken = 0

    private let refreshTimer = Timer.publish(every: 2, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 0) {
            TopStatusBar(
                showingAddApp: $showingAddApp,
                showingActivatePro: $showingActivatePro,
                showingDeviceManagement: $showingDeviceManagement
            )

            HStack(spacing: 0) {
                MainPanelView(
                    showingAddApp: $showingAddApp,
                    showingCreateInstance: $showingCreateInstance,
                    refreshToken: refreshToken
                )

                Divider()

                RightSidebarView()
            }

            FooterBar()
        }
        .frame(minWidth: 860, minHeight: 560)
        .background(Color(nsColor: .windowBackgroundColor))
        .sheet(isPresented: $showingAddApp) {
            AddAppSheet()
        }
        .sheet(isPresented: $showingCreateInstance) {
            if let profile = store.selectedProfile {
                CreateInstanceSheet(profile: profile)
            }
        }
        .sheet(isPresented: $showingActivatePro) {
            ActivateProSheet()
        }
        .sheet(isPresented: $showingDeviceManagement) {
            DeviceManagementSheet()
        }
        .overlay(alignment: .bottom) {
            statusToast
                .padding(.bottom, 48)
        }
        .onReceive(refreshTimer) { _ in
            refreshToken &+= 1
        }
    }

    @ViewBuilder
    private var statusToast: some View {
        if store.isBusy, let message = store.statusMessage {
            toastContent {
                ProgressView()
                    .controlSize(.small)
                Text(message)
                    .font(.caption)
            }
        } else if let error = store.lastError {
            toastContent {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                Text(error)
                    .font(.caption)
                    .lineLimit(2)
                Button {
                    store.lastError = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func toastContent<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 8, content: content)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(.regularMaterial, in: Capsule())
            .shadow(color: .black.opacity(0.08), radius: 8, y: 2)
    }
}
