import SwiftUI

struct LegalView: View {
    let title: String
    let content: String

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(content)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineSpacing(6)
            }
            .padding(20)
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

enum LegalContent {
    static let privacyPolicy = """
    Last updated: March 2026

    NutriTrack ("we", "our", or "us") respects your privacy and is committed to protecting your personal data.

    INFORMATION WE COLLECT

    • Account Information: Email address, name, and password when you create an account.
    • Profile Data: Age, weight, height, activity level, and dietary preferences you provide during onboarding.
    • Nutrition Data: Foods you log, meal times, and daily nutrition totals.
    • Device Information: Device type and operating system for app optimization.

    HOW WE USE YOUR DATA

    • To provide personalized nutrition tracking and recommendations.
    • To calculate your macro targets and daily calorie goals.
    • To generate coaching insights based on your eating patterns.
    • To improve our food database and app experience.

    DATA STORAGE & SECURITY

    Your data is stored securely on encrypted servers. We use industry-standard security measures to protect your personal information.

    YOUR RIGHTS

    You can export your data at any time from Settings > Export Data. You can delete your account and all associated data by contacting support.

    CONTACT

    For privacy-related questions, contact us at privacy@nutritrack.app
    """

    static let termsOfService = """
    Last updated: March 2026

    By using NutriTrack, you agree to the following terms:

    ACCEPTANCE OF TERMS

    By accessing or using NutriTrack, you agree to be bound by these Terms of Service. If you do not agree, do not use the app.

    USE OF SERVICE

    • NutriTrack is a nutrition tracking tool for informational purposes only.
    • It is not a substitute for professional medical or dietary advice.
    • You must be at least 13 years old to use this service.
    • You are responsible for maintaining the security of your account.

    NUTRITION INFORMATION

    • Food nutrition data is sourced from public databases (USDA, Open Food Facts) and user contributions.
    • While we strive for accuracy, we cannot guarantee that all nutrition data is 100% accurate.
    • Always consult a healthcare professional before making significant dietary changes.

    USER CONTENT

    • You retain ownership of any custom foods or data you create.
    • By submitting food corrections, you grant us permission to use that data to improve our database.

    LIMITATION OF LIABILITY

    NutriTrack is provided "as is" without warranties of any kind. We are not liable for any health outcomes resulting from the use of this app.

    CHANGES TO TERMS

    We may update these terms from time to time. Continued use of the app after changes constitutes acceptance.

    CONTACT

    For questions about these terms, contact us at support@nutritrack.app
    """
}
