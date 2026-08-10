//
//  OnboardingView.swift
//  biteclue
//

import SwiftUI

private struct OnboardingPage {
    let systemImage: String
    let title: String
    let message: String
}

struct OnboardingView: View {
    let onFinish: () -> Void
    @State private var currentPage = 0

    private let pages: [OnboardingPage] = [
        OnboardingPage(
            systemImage: "fork.knife.circle.fill",
            title: "Welcome to BiteClue",
            message: "BiteClue helps you notice possible relationships between the foods you eat and the symptoms you feel afterward."
        ),
        OnboardingPage(
            systemImage: "barcode.viewfinder",
            title: "Log What You Eat",
            message: "Search by name, scan a barcode, or enter a food manually. BiteClue records ingredients whenever they're available."
        ),
        OnboardingPage(
            systemImage: "heart.text.square.fill",
            title: "Log How You Feel",
            message: "When something feels off, log your symptoms and severity in just a few seconds — no need to know the cause right away."
        ),
        OnboardingPage(
            systemImage: "chart.bar.doc.horizontal.fill",
            title: "Spot Patterns Over Time",
            message: "As you keep logging, BiteClue looks for ingredients that show up more often before your symptoms than they do otherwise."
        ),
        OnboardingPage(
            systemImage: "exclamationmark.shield.fill",
            title: "Not a Diagnosis",
            message: DisclaimerText.short + " Always talk to a doctor about persistent or severe symptoms."
        ),
    ]

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $currentPage) {
                ForEach(Array(pages.enumerated()), id: \.offset) { index, page in
                    OnboardingPageView(page: page)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))

            VStack(spacing: Theme.Spacing.sm) {
                Button(currentPage == pages.count - 1 ? "Get Started" : "Next") {
                    if currentPage == pages.count - 1 {
                        onFinish()
                    } else {
                        withAnimation { currentPage += 1 }
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .frame(maxWidth: .infinity)

                if currentPage < pages.count - 1 {
                    Button("Skip") { onFinish() }
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(Theme.Spacing.lg)
        }
    }
}

private struct OnboardingPageView: View {
    let page: OnboardingPage

    var body: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer()
            Image(systemName: page.systemImage)
                .font(.system(size: 64))
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            Text(page.title)
                .font(.title.bold())
                .multilineTextAlignment(.center)
            Text(page.message)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Spacer()
            Spacer()
        }
        .padding(Theme.Spacing.lg)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    OnboardingView(onFinish: {})
}
