//
//  SettingsView.swift
//  biteclue
//

import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = true
    @AppStorage(AppLanguage.storageKey) private var preferredLanguageRawValue = AppLanguage.english.rawValue

    @State private var viewModel = SettingsViewModel()
    @State private var showingDeleteConfirmation = false
    @State private var exportURL: URL?
    @State private var showingExportError = false

    var body: some View {
        List {
            Section("Symptoms") {
                NavigationLink {
                    CustomSymptomsView()
                } label: {
                    Label("Manage Custom Symptoms", systemImage: "list.bullet")
                }
            }

            Section {
                NavigationLink {
                    KnownSensitivitiesView()
                } label: {
                    Label("Known Sensitivities", systemImage: "exclamationmark.triangle")
                }
            } footer: {
                Text("Tell BiteClue about foods or ingredients you already know you're sensitive to, so it can flag them directly when you scan or search — separate from the app's inferred pattern analysis.")
            }

            Section {
                NavigationLink {
                    DietPreferencesView()
                } label: {
                    Label("Dietary Preferences", systemImage: "fork.knife.circle")
                }
            } footer: {
                Text("Mark diets you're trying to follow, like dairy-free or low FODMAP, and BiteClue will let you know when a scanned or searched food appears to fit.")
            }

            Section {
                NavigationLink {
                    IngredientLanguageView()
                } label: {
                    HStack {
                        Label("Ingredient Language", systemImage: "globe")
                        Spacer()
                        Text((AppLanguage(rawValue: preferredLanguageRawValue) ?? .english).displayName)
                            .foregroundStyle(.secondary)
                    }
                }
            } footer: {
                Text("Choose the language BiteClue should prefer when showing ingredient lists from scanned or searched foods.")
            }

            Section {
                Toggle(isOn: Binding(
                    get: { viewModel.hasSampleData },
                    set: { _ in
                        let persistence = PersistenceService(modelContext: modelContext)
                        viewModel.toggleSampleData(modelContext: modelContext, persistence: persistence)
                    }
                )) {
                    Label("Sample Data", systemImage: "sparkles")
                }
            } header: {
                Text("Demo")
            } footer: {
                Text("Adds realistic sample foods and symptoms so you can see how Insights works. Clearly separate from your real data, and easy to remove.")
            }

            Section {
                ForEach(ExportFormat.allCases) { format in
                    Button {
                        export(format: format)
                    } label: {
                        Label("Export as \(format.rawValue)", systemImage: "square.and.arrow.up")
                    }
                }
            } header: {
                Text("Export")
            } footer: {
                Text("Export your logged foods and symptoms. This data never leaves your device unless you choose to share it.")
            }

            Section {
                Button(role: .destructive) {
                    showingDeleteConfirmation = true
                } label: {
                    Label("Delete All Data", systemImage: "trash")
                }
            } footer: {
                Text("Permanently deletes every food, symptom, and log you've stored in BiteClue. This can't be undone.")
            }

            Section("About") {
                NavigationLink {
                    DisclaimerView()
                } label: {
                    Label("Medical Disclaimer", systemImage: "exclamationmark.shield")
                }
                NavigationLink {
                    PrivacyInfoView()
                } label: {
                    Label("Privacy", systemImage: "lock.shield")
                }
                Button {
                    hasCompletedOnboarding = false
                } label: {
                    Label("Replay Onboarding", systemImage: "arrow.counterclockwise")
                }
                HStack {
                    Text("Version")
                    Spacer()
                    Text(Bundle.main.appVersionString)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Settings")
        .task { viewModel.refresh(persistence: PersistenceService(modelContext: modelContext)) }
        .confirmationDialog(
            "Delete all data?",
            isPresented: $showingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete Everything", role: .destructive) {
                viewModel.deleteAllData(persistence: PersistenceService(modelContext: modelContext))
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently deletes all foods, symptoms, and logs. This can't be undone.")
        }
        .sheet(item: $exportURL) { url in
            ActivityView(activityItems: [url])
        }
        .alert("Export Failed", isPresented: $showingExportError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "Something went wrong.")
        }
    }

    private func export(format: ExportFormat) {
        let persistence = PersistenceService(modelContext: modelContext)
        if let url = viewModel.exportFileURL(format: format, persistence: persistence) {
            exportURL = url
        } else {
            showingExportError = true
        }
    }
}

extension URL: @retroactive Identifiable {
    public var id: String { absoluteString }
}

private extension Bundle {
    var appVersionString: String {
        let version = infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        return version
    }
}

#Preview {
    NavigationStack { SettingsView() }
        .modelContainer(for: [Food.self, FoodLog.self, Symptom.self, SymptomLog.self, KnownSensitivity.self, DietPreference.self], inMemory: true)
}
