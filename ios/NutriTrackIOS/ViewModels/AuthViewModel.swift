import Foundation
import Observation
import AuthenticationServices
import GoogleSignIn

@Observable
@MainActor
final class AuthViewModel {
    var isAuthenticated = false
    var isLoading = false
    var errorMessage: String?
    var currentUser: User?
    var needsOnboarding = false

    private let network = NetworkManager.shared

    init() {
        isAuthenticated = TokenStore.shared.isAuthenticated
    }

    func checkAuth() async {
        guard TokenStore.shared.isAuthenticated else {
            isAuthenticated = false
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let response: APIResponse<User> = try await network.request(
                endpoint: AppConfig.Endpoints.me
            )
            if let user = response.data {
                currentUser = user
                isAuthenticated = true
                needsOnboarding = !(user.onboardingComplete ?? false)
            }
        } catch {
            TokenStore.shared.clear()
            isAuthenticated = false
        }
    }

    func login(email: String, password: String) async {
        isLoading = true
        errorMessage = nil

        do {
            let body = LoginRequest(email: email, password: password)
            let response: APIResponse<AuthResponse> = try await network.request(
                endpoint: AppConfig.Endpoints.login,
                method: .POST,
                body: body,
                authenticated: false
            )
            if let auth = response.data {
                TokenStore.shared.save(auth.token)
                currentUser = auth.user
                isAuthenticated = true
                needsOnboarding = !(auth.user.onboardingComplete ?? false)
            }
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func register(name: String, email: String, password: String) async {
        isLoading = true
        errorMessage = nil

        do {
            let body = RegisterRequest(email: email, password: password, name: name)
            let response: APIResponse<AuthResponse> = try await network.request(
                endpoint: AppConfig.Endpoints.register,
                method: .POST,
                body: body,
                authenticated: false
            )
            if let auth = response.data {
                TokenStore.shared.save(auth.token)
                currentUser = auth.user
                isAuthenticated = true
                needsOnboarding = true
            }
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func loginWithApple(authorization: ASAuthorization) async {
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let tokenData = credential.identityToken,
              let identityToken = String(data: tokenData, encoding: .utf8) else {
            errorMessage = "Apple Sign In failed"
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            let body = ["identityToken": identityToken, "name": credential.fullName?.givenName ?? ""]
            let response: APIResponse<AuthResponse> = try await network.request(
                endpoint: AppConfig.Endpoints.appleLogin,
                method: .POST,
                body: body,
                authenticated: false
            )
            if let auth = response.data {
                TokenStore.shared.save(auth.token)
                currentUser = auth.user
                isAuthenticated = true
                needsOnboarding = !(auth.user.onboardingComplete ?? false)
            }
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func signInWithGoogle() async {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootVC = windowScene.windows.first?.rootViewController else {
            errorMessage = "Cannot present Google Sign In"
            return
        }

        do {
            let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: rootVC)
            guard let idToken = result.user.idToken?.tokenString else {
                errorMessage = "Failed to get Google ID token"
                return
            }
            await loginWithGoogle(idToken: idToken)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loginWithGoogle(idToken: String) async {
        isLoading = true
        errorMessage = nil

        do {
            let body = ["idToken": idToken]
            let response: APIResponse<AuthResponse> = try await network.request(
                endpoint: AppConfig.Endpoints.googleLogin,
                method: .POST,
                body: body,
                authenticated: false
            )
            if let auth = response.data {
                TokenStore.shared.save(auth.token)
                currentUser = auth.user
                isAuthenticated = true
                needsOnboarding = !(auth.user.onboardingComplete ?? false)
            }
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    func logout() {
        TokenStore.shared.clear()
        currentUser = nil
        isAuthenticated = false
        needsOnboarding = false
    }
}
