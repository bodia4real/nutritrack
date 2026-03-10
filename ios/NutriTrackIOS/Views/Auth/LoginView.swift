import SwiftUI
import AuthenticationServices
import GoogleSignIn

struct LoginView: View {
    @Environment(AuthViewModel.self) private var authVM
    @State private var email = ""
    @State private var password = ""
    @State private var showRegister = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 32) {
                    logo
                    loginForm
                    divider
                    socialButtons
                    registerLink
                }
                .padding(24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationDestination(isPresented: $showRegister) {
                RegisterView()
            }
        }
    }

    // MARK: - Logo

    private var logo: some View {
        VStack(spacing: 12) {
            Image(systemName: "leaf.circle.fill")
                .font(.system(size: 72))
                .foregroundStyle(.green.gradient)

            Text("NutriTrack")
                .font(.largeTitle.bold())
                .foregroundStyle(.primary)

            Text("Your personal nutrition companion")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 48)
    }

    // MARK: - Login Form

    private var loginForm: some View {
        VStack(spacing: 16) {
            TextField("Email", text: $email)
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .padding()
                .background(.ultraThinMaterial, in: .rect(cornerRadius: 12))

            SecureField("Password", text: $password)
                .textContentType(.password)
                .padding()
                .background(.ultraThinMaterial, in: .rect(cornerRadius: 12))

            if let error = authVM.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Button {
                Task { await authVM.login(email: email, password: password) }
            } label: {
                Group {
                    if authVM.isLoading {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Text("Sign In")
                            .fontWeight(.semibold)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 50)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
            .clipShape(.rect(cornerRadius: 12))
            .disabled(email.isEmpty || password.isEmpty || authVM.isLoading)
        }
    }

    // MARK: - Divider

    private var divider: some View {
        HStack {
            Rectangle()
                .frame(height: 1)
                .foregroundStyle(.quaternary)
            Text("or continue with")
                .font(.caption)
                .foregroundStyle(.secondary)
            Rectangle()
                .frame(height: 1)
                .foregroundStyle(.quaternary)
        }
    }

    // MARK: - Social Login

    private var socialButtons: some View {
        VStack(spacing: 12) {
            SignInWithAppleButton(.signIn) { request in
                request.requestedScopes = [.email, .fullName]
            } onCompletion: { result in
                switch result {
                case .success(let authorization):
                    Task { await authVM.loginWithApple(authorization: authorization) }
                case .failure:
                    break
                }
            }
            .signInWithAppleButtonStyle(.black)
            .frame(height: 50)
            .clipShape(.rect(cornerRadius: 12))

            Button {
                Task { await authVM.signInWithGoogle() }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "g.circle.fill")
                        .font(.title2)
                    Text("Continue with Google")
                        .fontWeight(.medium)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(.ultraThinMaterial, in: .rect(cornerRadius: 12))
            }
            .tint(.primary)
        }
    }

    // MARK: - Register Link

    private var registerLink: some View {
        Button {
            showRegister = true
        } label: {
            HStack(spacing: 4) {
                Text("Don't have an account?")
                    .foregroundStyle(.secondary)
                Text("Sign Up")
                    .fontWeight(.semibold)
                    .foregroundStyle(.green)
            }
            .font(.subheadline)
        }
    }
}

#Preview {
    LoginView()
        .environment(AuthViewModel())
}
