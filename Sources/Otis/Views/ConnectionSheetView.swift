import SwiftUI

struct ConnectionSheetView: View {
    @Bindable var store: TodoStore
    let palette: CraftPalette
    @Environment(\.dismiss) private var dismiss

    @State private var urlInput: String = KeychainService.serverURL
    @State private var tokenInput: String = KeychainService.loadToken() ?? ""
    @State private var isTesting: Bool = false
    @State private var errorMessage: String?
    @State private var successMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Connect to OpenTodo")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(palette.ink)
                    Text("Stored securely in your macOS Keychain.")
                        .font(.system(size: 12))
                        .foregroundStyle(palette.ink3)
                }
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 17))
                        .foregroundStyle(palette.ink4)
                }
                .buttonStyle(.plain)
            }

            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Server URL")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(palette.ink2)
                    TextField("https://todo.example.com", text: $urlInput)
                        .textFieldStyle(.roundedBorder)
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text("API Token (full scope)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(palette.ink2)
                    SecureField("ot_…", text: $tokenInput)
                        .textFieldStyle(.roundedBorder)
                    Text("Create in OpenTodo web: Settings → Integrations → API tokens (choose Full scope).")
                        .font(.system(size: 11.5))
                        .foregroundStyle(palette.ink3)
                }
            }

            if let errorMessage {
                Text(errorMessage)
                    .font(.system(size: 12))
                    .foregroundStyle(palette.overdueRed)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(palette.overdueRed.opacity(0.08))
                    )
            }

            if let successMessage {
                Text(successMessage)
                    .font(.system(size: 12))
                    .foregroundStyle(palette.green)
            }

            HStack {
                if store.hasToken {
                    Button("Disconnect", role: .destructive) {
                        store.disconnect()
                        tokenInput = ""
                        successMessage = nil
                        errorMessage = nil
                    }
                    Button("Sync Now") {
                        Task {
                            await store.syncNow()
                            successMessage = "Synced just now."
                        }
                    }
                }
                Spacer()
                Button("Cancel") { dismiss() }
                Button {
                    connectTapped()
                } label: {
                    if isTesting {
                        ProgressView()
                            .controlSize(.small)
                            .frame(width: 64)
                    } else {
                        Text("Connect")
                            .frame(minWidth: 64)
                    }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(
                    isTesting
                    || urlInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    || tokenInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                )
            }

            Rectangle()
                .fill(palette.hairline)
                .frame(height: 1)
                .padding(.top, 2)

            HStack(spacing: 8) {
                FractalsLogoView(height: 10.5)
                    .foregroundStyle(palette.ink3.opacity(0.8))
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("© 2026 Fractals Collective. Made deliberately small in Singapore.")
                        .font(.system(size: 10.5))
                        .foregroundStyle(palette.ink3)
                    Button {
                        FractalsFeedback.openMail()
                    } label: {
                        Text("Feedback: \(FractalsFeedback.email)")
                            .font(.system(size: 10.5))
                            .foregroundStyle(palette.todayBlue)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(22)
        .frame(width: 460)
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
