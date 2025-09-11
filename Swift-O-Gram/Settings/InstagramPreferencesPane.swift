// !ai review
import SwiftUI
import AppKit

struct InstagramPreferencesPane: View {
    @ObservedObject private var auth = InstagramAuthService.shared
    @State private var accessToken: String = (try? Keychain.get("ig_access_token")) ?? ""
    @State private var businessId: String = UserDefaults.standard.string(forKey: "ig_business_id") ?? ""
    @State private var status: String = ""
    @EnvironmentObject private var notifications: AppNotifications

    var body: some View {
        Form {
            Text("Instagram integration is optional. When enabled, the app may send image URLs, captions, and your access token to the Instagram Graph API to verify access and publish posts. Tokens are stored securely in your Keychain and you can remove them at any time by logging out.")
                .font(.footnote)
                .foregroundStyle(.secondary)

            HStack {
                SecureField("Access Token", text: $accessToken)
                if !accessToken.isEmpty {
                    Button("Copy") { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(accessToken, forType: .string) }
                }
            }
            TextField("Business Account ID", text: $businessId)
            if auth.isLoggedIn {
                Label("Logged in", systemImage: "checkmark.seal.fill").foregroundStyle(.green)
            } else {
                Label("Not logged in", systemImage: "xmark.seal").foregroundStyle(.secondary)
            }

            HStack {
                Button {
                    status = "Opening browser…"
                    InstagramAuthService.shared.beginServerOAuth { result in
                        switch result {
                        case .success:
                            accessToken = (try? Keychain.get("ig_access_token")) ?? ""
                            businessId = UserDefaults.standard.string(forKey: "ig_business_id") ?? ""
                            status = "Signed in \u{2705}"
                            notifications.success("Instagram Sign-In Complete")
                        case .failure(let err):
                            status = err.localizedDescription
                            notifications.error("Sign-In Failed", message: err.localizedDescription)
                        }
                    }
                } label: {
                    Label("Sign In", systemImage: "person.crop.circle.badge.plus")
                }
                .disabled(auth.isLoggingIn)

                Button("Save") {
                    auth.save(accessToken: accessToken, businessId: businessId)
                    status = "Saved"
                    notifications.success("Instagram Credentials Saved")
                }

                Button("Test") {
                    Task { @MainActor in
                        // Basic client-side validation
                        guard !accessToken.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                              !businessId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                            status = "Please enter both token and business ID"
                            notifications.error("Missing Fields", message: "Provide access token and business ID before testing")
                            return
                        }

                        status = "Testing\u{2026}"
                        let svc = RealInstagramService()
                        svc.configure(accessToken: accessToken, instagramBusinessAccountId: businessId)
                        do {
                            try await svc.verifyAccess()
                            status = "Configured \u{2705}"
                            notifications.success("Verified Instagram Access")
                        } catch {
                            status = error.localizedDescription
                            notifications.error("Verification Failed", message: error.localizedDescription)
                        }
                    }
                }

                Button("Logout") {
                    auth.logout()
                    accessToken = ""
                    businessId = ""
                    status = "Logged out"
                    notifications.info("Logged Out")
                }
                Spacer()
                Button("How to get a token?") { auth.openLoginHelp() }
                Spacer()
                Text(status).foregroundStyle(.secondary)
            }
        }
        .padding()
    }
}

struct InstagramPreferencesPane_Previews: PreviewProvider {
    static var previews: some View {
        InstagramPreferencesPane()
            .frame(width: 500)
            .environmentObject(AppNotifications())
    }
}
