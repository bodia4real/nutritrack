import SwiftUI

struct RegisterView: View {
    @Environment(AuthViewModel.self) private var authVM
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""

    private var passwordsMatch: Bool {
        !password.isEmpty && password == confirmPassword
    }

    private var isFormValid: Bool {
        !name.isEmpty && !email.isEmpty && password.count >= 8 && passwordsMatch
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                header
                form
            }
            .padding(24)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Create Account")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(spacing: 8) {
            Image(systemName: "person.crop.circle.badge.plus")
                .font(.system(size: 56))
                .foregroundStyle(.green.gradient)

            Text("Join NutriTrack")
                .font(.title2.bold())

            Text("Start your nutrition journey today")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 16)
    }

    private var form: some View {
        VStack(spacing: 16) {
            TextField("Full Name", text: $name)
                .textContentType(.name)
                .padding()
                .background(.ultraThinMaterial, in: .rect(cornerRadius: 12))

            TextField("Email", text: $email)
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .padding()
                .background(.ultraThinMaterial, in: .rect(cornerRadius: 12))

            SecureField("Password (min 8 characters)", text: $password)
                .textContentType(.newPassword)
                .padding()
                .background(.ultraThinMaterial, in: .rect(cornerRadius: 12))

            SecureField("Confirm Password", text: $confirmPassword)
                .textContentType(.newPassword)
                .padding()
                .background(.ultraThinMaterial, in: .rect(cornerRadius: 12))

            if !confirmPassword.isEmpty && !passwordsMatch {
                Label("Passwords don't match", systemImage: "exclamationmark.circle")
                    .font(.caption)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if let error = authVM.errorMessage {
                Label(error, systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Button {
                Task {
                    await authVM.register(name: name, email: email, password: password)
                }
            } label: {
                Group {
                    if authVM.isLoading {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Text("Create Account")
                            .fontWeight(.semibold)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 50)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
            .clipShape(.rect(cornerRadius: 12))
            .disabled(!isFormValid || authVM.isLoading)
        }
    }
}

#Preview {
    NavigationStack {
        RegisterView()
            .environment(AuthViewModel())
    }
}
