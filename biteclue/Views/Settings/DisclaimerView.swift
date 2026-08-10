//
//  DisclaimerView.swift
//  biteclue
//

import SwiftUI

struct DisclaimerView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                Image(systemName: "exclamationmark.shield.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(.orange)
                Text("Medical Disclaimer")
                    .font(.title2.bold())
                Text(DisclaimerText.full)
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
            .padding(Theme.Spacing.lg)
        }
        .navigationTitle("Disclaimer")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack { DisclaimerView() }
}
