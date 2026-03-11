import SwiftUI

struct OnboardingFlow: View {
    @Environment(AuthViewModel.self) private var authVM
    @State private var vm = OnboardingViewModel()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                progressBar
                    .padding(.horizontal, 24)
                    .padding(.top, 8)

                TabView(selection: $vm.currentStep) {
                    GoalSelectionView(vm: vm)
                        .tag(1)

                    BodyStatsView(vm: vm)
                        .tag(2)

                    DietaryPreferencesView(vm: vm)
                        .tag(3)

                    TargetsReviewView(vm: vm)
                        .tag(4)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut(duration: 0.3), value: vm.currentStep)

                navigationButtons
                    .padding(24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Setup Your Profile")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var progressBar: some View {
        VStack(spacing: 8) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.quaternary)
                        .frame(height: 4)

                    Capsule()
                        .fill(.green.gradient)
                        .frame(width: geo.size.width * vm.progress, height: 4)
                        .animation(.spring(duration: 0.4), value: vm.progress)
                }
            }
            .frame(height: 4)

            Text("Step \(vm.currentStep) of \(vm.totalSteps)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var navigationButtons: some View {
        HStack(spacing: 16) {
            if vm.currentStep > 1 {
                Button {
                    vm.previousStep()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                        Text("Back")
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                }
                .buttonStyle(.bordered)
                .tint(.secondary)
                .clipShape(.rect(cornerRadius: 12))
            }

            Button {
                if vm.currentStep == vm.totalSteps {
                    Task {
                        if await vm.completeOnboarding() {
                            authVM.needsOnboarding = false
                        }
                    }
                } else {
                    vm.nextStep()
                }
            } label: {
                Group {
                    if vm.isLoading {
                        ProgressView()
                            .tint(.white)
                    } else {
                        HStack(spacing: 4) {
                            Text(vm.currentStep == vm.totalSteps ? "Get Started" : "Continue")
                                .fontWeight(.semibold)
                            if vm.currentStep < vm.totalSteps {
                                Image(systemName: "chevron.right")
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 50)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
            .clipShape(.rect(cornerRadius: 12))
            .disabled(!vm.canProceed || vm.isLoading)
        }
    }
}

#Preview {
    OnboardingFlow()
        .environment(AuthViewModel())
}
