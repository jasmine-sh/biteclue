//
//  HomeView.swift
//  biteclue
//

import SwiftUI
import SwiftData

private enum HomeSheet: Identifiable {
    case logFoodHub
    case scanner
    case symptomLog

    var id: Int { hashValue }
}

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FoodLog.dateEaten, order: .reverse) private var allFoodLogs: [FoodLog]
    @Query(sort: \SymptomLog.dateStarted, order: .reverse) private var allSymptomLogs: [SymptomLog]
    @Query private var knownSensitivities: [KnownSensitivity]

    @State private var viewModel = HomeViewModel()
    @State private var activeSheet: HomeSheet?
    @State private var selectedFoodResult: FoodSearchResult?

    private var calendar: Calendar { .current }

    private var todaysFoodLogs: [FoodLog] {
        allFoodLogs.filter { calendar.isDateInToday($0.dateEaten) }
    }

    private var todaysSymptomLogs: [SymptomLog] {
        allSymptomLogs.filter { calendar.isDateInToday($0.dateStarted) }
    }

    var body: some View {
        List {
            Group {
                header
                quickActions
                summaryStats
            }
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 0, leading: Theme.Spacing.md, bottom: Theme.Spacing.sm, trailing: Theme.Spacing.md))

            Section {
                if todaysFoodLogs.isEmpty {
                    emptyRow("Start by logging something you ate.")
                } else {
                    ForEach(todaysFoodLogs) { log in
                        foodCardRow(for: log)
                            .listRowInsets(EdgeInsets(top: Theme.Spacing.xs, leading: Theme.Spacing.md, bottom: Theme.Spacing.xs, trailing: Theme.Spacing.md))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    delete(foodLog: log)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                }
            } header: {
                sectionHeader("Today's Foods")
            }

            Section {
                if todaysSymptomLogs.isEmpty {
                    emptyRow("No symptoms logged yet.")
                } else {
                    ForEach(todaysSymptomLogs) { log in
                        SymptomCard(symptomLog: log)
                            .listRowInsets(EdgeInsets(top: Theme.Spacing.xs, leading: Theme.Spacing.md, bottom: Theme.Spacing.xs, trailing: Theme.Spacing.md))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    delete(symptomLog: log)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                }
            } header: {
                sectionHeader("Today's Symptoms")
            }

            Section {
                possibleTriggersContent
            } header: {
                sectionHeader("Possible Triggers")
            }
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: Theme.Spacing.xs, leading: Theme.Spacing.md, bottom: Theme.Spacing.xs, trailing: Theme.Spacing.md))
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("BiteClue")
        .navigationDestination(for: IngredientAssociation.self) { association in
            IngredientDetailView(association: association)
        }
        .navigationDestination(item: $selectedFoodResult) { result in
            ProductDetailView(result: result, hideLogButton: true)
        }
        .onAppear(perform: refreshTriggers)
        .onChange(of: allFoodLogs.count) { _, _ in refreshTriggers() }
        .onChange(of: allSymptomLogs.count) { _, _ in refreshTriggers() }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .logFoodHub:
                NavigationStack { LogFoodHubView() }
            case .scanner:
                NavigationStack { BarcodeScannerFlowView() }
            case .symptomLog:
                NavigationStack { SymptomLogView() }
            }
        }
    }

    private func refreshTriggers() {
        viewModel.refreshTriggers(foodLogs: allFoodLogs, symptomLogs: allSymptomLogs)
    }

    private func delete(foodLog: FoodLog) {
        try? PersistenceService(modelContext: modelContext).deleteFoodLog(foodLog)
    }

    private func delete(symptomLog: SymptomLog) {
        try? PersistenceService(modelContext: modelContext).deleteSymptomLog(symptomLog)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(AppDateFormat.dayOnly.string(from: .now))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text("Welcome back")
                .font(.largeTitle.bold())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var quickActions: some View {
        HStack(spacing: Theme.Spacing.sm) {
            QuickActionButton(title: "Log Food", systemImage: "fork.knife", tint: .green) {
                activeSheet = .logFoodHub
            }
            QuickActionButton(title: "Scan Food", systemImage: "barcode.viewfinder", tint: .blue) {
                activeSheet = .scanner
            }
            QuickActionButton(title: "Log Symptoms", systemImage: "heart.text.square", tint: .orange) {
                activeSheet = .symptomLog
            }
        }
    }

    private var summaryStats: some View {
        HStack(spacing: Theme.Spacing.sm) {
            StatCard(value: "\(todaysFoodLogs.count)", label: "Foods logged today", tint: .green)
            StatCard(value: "\(todaysSymptomLogs.count)", label: "Symptoms logged today", tint: .orange)
        }
    }

    @ViewBuilder
    private func foodCardRow(for log: FoodLog) -> some View {
        if let food = log.food {
            Button {
                selectedFoodResult = FoodSearchResult(food: food)
            } label: {
                FoodCard(foodLog: log, associationLookup: viewModel.associationLookup, knownSensitivities: knownSensitivities)
            }
            .buttonStyle(.plain)
        } else {
            FoodCard(foodLog: log, associationLookup: viewModel.associationLookup, knownSensitivities: knownSensitivities)
        }
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.title3.bold())
            .foregroundStyle(.primary)
            .textCase(nil)
    }

    private func emptyRow(_ message: String) -> some View {
        Text(message)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Theme.Spacing.sm)
            .listRowInsets(EdgeInsets(top: 0, leading: Theme.Spacing.md, bottom: Theme.Spacing.sm, trailing: Theme.Spacing.md))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
    }

    @ViewBuilder
    private var possibleTriggersContent: some View {
        if viewModel.topTriggers.isEmpty {
            Text("Keep logging foods and symptoms. We'll look for patterns as your history grows.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, Theme.Spacing.sm)
        } else {
            VStack(spacing: Theme.Spacing.sm) {
                ForEach(viewModel.topTriggers) { association in
                    NavigationLink(value: association) {
                        IngredientAssociationRow(association: association)
                    }
                    .buttonStyle(.plain)
                }
                NavigationLink("See all insights") {
                    InsightsView()
                }
                .font(.subheadline)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

private struct QuickActionButton: View {
    let title: String
    let systemImage: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.title2)
                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Theme.Spacing.sm)
            .foregroundStyle(tint)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous)
                    .fill(tint.opacity(0.15))
            )
        }
        .accessibilityLabel(title)
    }
}

private struct StatCard: View {
    let value: String
    let label: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.title.bold())
                .foregroundStyle(tint)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardStyle()
    }
}

#Preview {
    NavigationStack { HomeView() }
        .modelContainer(for: [Food.self, FoodLog.self, Symptom.self, SymptomLog.self, KnownSensitivity.self, DietPreference.self], inMemory: true)
}
