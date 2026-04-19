//
//  ValidationSheet.swift
//  DungeonDesignerDiskette
//
//  Created by Marv Howard on 4/2/26.
//

import SwiftUI

struct ValidationSheet: View {
    let errors: [AdventureDocument.ValidationError]
    @Environment(\.dismiss) private var dismiss

    var hasErrors: Bool {
        errors.contains { $0.severity == .error }
    }

    var body: some View {
        NavigationStack {
            List {
                if errors.isEmpty {
                    Label("Adventure is valid and ready to send to Eamon.", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .listRowInsets(EdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16))
                } else {
                    Section("Errors") {
                        ForEach(errors.filter { $0.severity == .error }) { error in
                            Label(error.message, systemImage: "xmark.circle.fill")
                                .foregroundStyle(.red)
                        }
                    }
                    Section("Warnings") {
                        ForEach(errors.filter { $0.severity == .warning }) { error in
                            Label(error.message, systemImage: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                        }
                    }
                }
            }
            .navigationTitle(hasErrors ? "Validation Failed" : "Validation Passed")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
