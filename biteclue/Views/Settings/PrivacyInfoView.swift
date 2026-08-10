//
//  PrivacyInfoView.swift
//  biteclue
//

import SwiftUI

struct PrivacyInfoView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(.blue)
                Text("Privacy")
                    .font(.title2.bold())
                Text(DisclaimerText.privacy)
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
            .padding(Theme.Spacing.lg)
        }
        .navigationTitle("Privacy")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack { PrivacyInfoView() }
}
