//
//  HistoryView.swift
//  biteclue
//
//  Full chronological timeline of everything logged, with filters by
//  entry type, date, and symptom severity.
//

import SwiftUI
import SwiftData

struct HistoryFilter {
    enum EntryType: String, CaseIterable, Identifiable {
        case all = "All"
        case foods = "Foods"
        case symptoms = "Symptoms"
        var id: String { rawValue }
    }

    var entryType: EntryType = .all
    var selectedDate: Date?
    var minimumSeverity: SymptomSeverity?

    var isActive: Bool {
        entryType != .all || selectedDate != nil || minimumSeverity != nil
    }
}

struct HistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FoodLog.dateEaten, order: .reverse) private var allFoodLogs: [FoodLog]
    @Query(sort: \SymptomLog.dateStarted, order: .reverse) private var allSymptomLogs: [SymptomLog]
    @Query private var knownSensitivities: [KnownSensitivity]

    @State private var filter = HistoryFilter()
    @State private var showingFilters = false
    @State private var associationLookup: [String: AssociationTier] = [:]
    @State private var selectedFoodResult: FoodSearchResult?
    private let analysisService = IngredientAnalysisService()

    private var filteredEntries: [TimelineEntry] {
        var result: [TimelineEntry] = []
        if filter.entryType != .symptoms {
            result.append(contentsOf: allFoodLogs.map(TimelineEntry.food))
        }
        if filter.entryType != .foods {
            result.append(contentsOf: allSymptomLogs.map(TimelineEntry.symptom))
        }

        if let date = filter.selectedDate {
            result = result.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }
        }

        if let minimumSeverity = filter.minimumSeverity {
            result = result.filter { entry in
                if case .symptom(let log) = entry { return log.severity >= minimumSeverity }
                return true
            }
        }

        return result.sorted { $0.date > $1.date }
    }

    private var groupedByDay: [(day: Date, entries: [TimelineEntry])] {
        let grouped = Dictionary(grouping: filteredEntries) { Calendar.current.startOfDay(for: $0.date) }
        return grouped.keys.sorted(by: >).map { day in (day: day, entries: grouped[day]!.sorted { $0.date > $1.date }) }
    }

    var body: some View {
        Group {
            if allFoodLogs.isEmpty && allSymptomLogs.isEmpty {
                EmptyStateView(
                    systemImage: "clock",
                    title: "No history yet",
                    message: "Foods and symptoms you log will show up here, in order."
                )
            } else if filteredEntries.isEmpty {
                EmptyStateView(
                    systemImage: "line.3.horizontal.decrease.circle",
                    title: "No matching entries",
                    message: "Try adjusting your filters.",
                    actionTitle: "Clear Filters"
                ) {
                    filter = HistoryFilter()
                }
            } else {
                List {
                    ForEach(groupedByDay, id: \.day) { group in
                        Section(AppDateFormat.relativeDay(for: group.day)) {
                            ForEach(group.entries) { entry in
                                TimelineEntryRow(
                                    entry: entry,
                                    associationLookup: associationLookup,
                                    knownSensitivities: knownSensitivities,
                                    onSelectFood: { food in
                                        selectedFoodResult = FoodSearchResult(food: food)
                                    }
                                )
                                    .listRowSeparator(.hidden)
                                    .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                        Button(role: .destructive) {
                                            delete(entry)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                            }
                        }
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle("History")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingFilters = true
                } label: {
                    Image(systemName: filter.isActive ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                }
                .accessibilityLabel("Filter history")
            }
        }
        .sheet(isPresented: $showingFilters) {
            HistoryFilterSheet(filter: $filter)
        }
        .navigationDestination(item: $selectedFoodResult) { result in
            ProductDetailView(result: result, hideLogButton: true)
        }
        .onAppear(perform: refreshAssociations)
        .onChange(of: allFoodLogs.count) { _, _ in refreshAssociations() }
        .onChange(of: allSymptomLogs.count) { _, _ in refreshAssociations() }
    }

    private func delete(_ entry: TimelineEntry) {
        let persistence = PersistenceService(modelContext: modelContext)
        switch entry {
        case .food(let log): try? persistence.deleteFoodLog(log)
        case .symptom(let log): try? persistence.deleteSymptomLog(log)
        }
    }

    private func refreshAssociations() {
        let associations = analysisService.analyze(foodLogs: allFoodLogs, symptomLogs: allSymptomLogs)
        associationLookup = Dictionary(
            uniqueKeysWithValues: associations
                .filter { $0.tier > .insufficientData }
                .map { ($0.ingredient, $0.tier) }
        )
    }
}

private struct HistoryFilterSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var filter: HistoryFilter
    @State private var useDateFilter: Bool
    @State private var localDate: Date
    @State private var useSeverityFilter: Bool
    @State private var localSeverity: SymptomSeverity

    init(filter: Binding<HistoryFilter>) {
        _filter = filter
        _useDateFilter = State(initialValue: filter.wrappedValue.selectedDate != nil)
        _localDate = State(initialValue: filter.wrappedValue.selectedDate ?? Date())
        _useSeverityFilter = State(initialValue: filter.wrappedValue.minimumSeverity != nil)
        _localSeverity = State(initialValue: filter.wrappedValue.minimumSeverity ?? .mild)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Show") {
                    Picker("Type", selection: $filter.entryType) {
                        ForEach(HistoryFilter.EntryType.allCases) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Date") {
                    Toggle("Filter by date", isOn: $useDateFilter)
                    if useDateFilter {
                        DatePicker("Date", selection: $localDate, in: ...Date(), displayedComponents: .date)
                    }
                }

                Section("Minimum symptom severity") {
                    Toggle("Filter by severity", isOn: $useSeverityFilter)
                    if useSeverityFilter {
                        Picker("Minimum severity", selection: $localSeverity) {
                            ForEach(SymptomSeverity.allCases) { severity in
                                Text(severity.label).tag(severity)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                }
            }
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Reset") {
                        filter = HistoryFilter()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        filter.selectedDate = useDateFilter ? localDate : nil
                        filter.minimumSeverity = useSeverityFilter ? localSeverity : nil
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

#Preview {
    NavigationStack { HistoryView() }
        .modelContainer(for: [Food.self, FoodLog.self, Symptom.self, SymptomLog.self, KnownSensitivity.self, DietPreference.self], inMemory: true)
}
