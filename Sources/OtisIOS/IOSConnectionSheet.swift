import SwiftUI

struct IOSConnectionSheet: View {
    @Bindable var store: TodoStore
    let palette: CraftPalette
    @Environment(\.dismiss) private var dismiss

    @State private var urlInput: String = KeychainService.serverURL
    @State private var tokenInput: String = KeychainService.loadToken() ?? ""
    @State private var isTesting: Bool = false
    @State private var errorMessage: String?
    @State private var successMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("OpenTodo Server")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(palette.ink)
                        Text("Credentials are stored in your iOS Keychain and shared with the Today Widget & Share Extension.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(palette.ink3)
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Server URL")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(palette.ink2)
                            TextField("https://todo.example.com", text: $urlInput)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .keyboardType(.URL)
                                .padding(12)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(palette.sheet)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .strokeBorder(palette.hairline, lineWidth: 0.75)
                                        )
                                )
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("API Token (full scope)")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(palette.ink2)
                            SecureField("ot_…", text: $tokenInput)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .padding(12)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(palette.sheet)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .strokeBorder(palette.hairline, lineWidth: 0.75)
                                        )
                                )
                            Text("Create in OpenTodo web: Settings → Integrations → API tokens (Full scope).")
                                .font(.system(size: 11.5))
                                .foregroundStyle(palette.ink3)
                        }
                    }

                    if store.pendingOutboxCount > 0 {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .foregroundStyle(.orange)
                            Text("\(store.pendingOutboxCount) offline change(s) queued — will replay on next sync.")
                                .font(.system(size: 12.5))
                                .foregroundStyle(palette.ink2)
                        }
                        .padding(11)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color.orange.opacity(0.10))
                        )
                    }

                    if let errorMessage {
                        Text(errorMessage)
                            .font(.system(size: 12.5))
                            .foregroundStyle(palette.overdueRed)
                            .padding(11)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(palette.overdueRed.opacity(0.09))
                            )
                    }

                    if let successMessage {
                        Text(successMessage)
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(palette.green)
                    }

                    VStack(spacing: 10) {
                        Button {
                            connectTapped()
                        } label: {
                            Group {
                                if isTesting {
                                    ProgressView()
                                        .tint(palette.plusInk)
                                } else {
                                    Text(store.hasToken ? "Update & Sync" : "Connect")
                                        .font(.system(size: 15, weight: .semibold))
                                }
                            }
                            .foregroundStyle(palette.plusInk)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Capsule().fill(palette.plusBg))
                        }
                        .buttonStyle(.plain)
                        .disabled(
                            isTesting
                            || urlInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            || tokenInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        )

                        if store.hasToken {
                            HStack(spacing: 10) {
                                Button {
                                    Task {
                                        await store.syncNow()
                                        successMessage = "Synced just now."
                                    }
                                } label: {
                                    Text("Sync Now")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundStyle(palette.ink)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(Capsule().fill(palette.pillBg))
                                }
                                .buttonStyle(.plain)

                                Button(role: .destructive) {
                                    store.disconnect()
                                    tokenInput = ""
                                    successMessage = nil
                                    errorMessage = nil
                                } label: {
                                    Text("Disconnect")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundStyle(palette.overdueRed)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(Capsule().fill(palette.overdueRed.opacity(0.09)))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Appearance")
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(palette.ink2)

                        HStack(spacing: 4) {
                            ForEach(OtisAppearanceMode.allCases) { mode in
                                let active = store.appearanceMode == mode
                                Button {
                                    store.appearanceMode = mode
                                } label: {
                                    Text(mode.rawValue)
                                        .font(.system(size: 13, weight: active ? .semibold : .regular))
                                        .foregroundStyle(active ? palette.ink : palette.ink2)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 7)
                                        .background(Capsule().fill(active ? palette.pillActive : Color.clear))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(3)
                        .background(Capsule().fill(palette.pillBg))
                    }

                    Rectangle()
                        .fill(palette.hairline)
                        .frame(height: 1)
                        .padding(.top, 4)

                    VStack(alignment: .leading, spacing: 4) {
                        FractalsLogoView(height: 11)
                            .foregroundStyle(palette.ink3.opacity(0.8))
                        Text("© 2026 Fractals Collective. Made deliberately small in Singapore.")
                            .font(.system(size: 11))
                            .foregroundStyle(palette.ink3)
                        Button {
                            FractalsFeedback.openMail()
                        } label: {
                            Text("Feedback: \(FractalsFeedback.email)")
                                .font(.system(size: 11.5))
                                .foregroundStyle(palette.todayBlue)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
            .background(palette.sheetPure.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(palette.todayBlue)
                }
            }
        }
    }

    private func connectTapped() {
        isTesting = true
        errorMessage = nil
        successMessage = nil
        Task {
            let err = await store.connect(url: urlInput, token: tokenInput)
            isTesting = false
            if let err {
                errorMessage = err
            } else {
                successMessage = "Connected and synced."
                try? await Task.sleep(for: .milliseconds(450))
                dismiss()
            }
        }
    }
}
