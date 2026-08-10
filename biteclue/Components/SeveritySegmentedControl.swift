//
//  SeveritySegmentedControl.swift
//  biteclue
//
//  UIKit bridge for the severity segmented control. SwiftUI's `.tint()` on a
//  segmented Picker doesn't reliably restyle the selected segment when the
//  tint color itself depends on that same selection, so this sets
//  `selectedSegmentTintColor` directly on the underlying UISegmentedControl.
//

import SwiftUI

struct SeveritySegmentedControl: UIViewRepresentable {
    @Binding var selection: SymptomSeverity

    func makeUIView(context: Context) -> UISegmentedControl {
        let control = UISegmentedControl(items: SymptomSeverity.allCases.map(\.label))
        control.addTarget(context.coordinator, action: #selector(Coordinator.selectionChanged(_:)), for: .valueChanged)
        control.setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)
        updateUIView(control, context: context)
        return control
    }

    func updateUIView(_ uiView: UISegmentedControl, context: Context) {
        let index = SymptomSeverity.allCases.firstIndex(of: selection) ?? 0
        if uiView.selectedSegmentIndex != index {
            uiView.selectedSegmentIndex = index
        }
        uiView.selectedSegmentTintColor = UIColor(selection.color)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject {
        let parent: SeveritySegmentedControl

        init(_ parent: SeveritySegmentedControl) {
            self.parent = parent
        }

        @objc func selectionChanged(_ sender: UISegmentedControl) {
            parent.selection = SymptomSeverity.allCases[sender.selectedSegmentIndex]
        }
    }
}
