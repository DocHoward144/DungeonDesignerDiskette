//
//  ContentView.swift
//  DungeonDesignerDiskette
//
//  Three-column NavigationSplitView:
//  Sidebar (tools + entity list) | Canvas | Inspector

import SwiftUI
import SwiftData

struct ContentView: View {
    @Bindable var document: AdventureDocument
    @Binding var showFileImporter: Bool
    @Binding var showFileExporter: Bool
    @Binding var showValidation: Bool
    @Binding var validationErrors: [AdventureDocument.ValidationError]
    @Binding var showSendToEamon: Bool

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \LibraryMonster.name) private var libraryMonsters: [LibraryMonster]
    @Query(sort: \LibraryArtifact.name) private var libraryArtifacts: [LibraryArtifact]

    @State private var selectedTool: DesignerTool = .select
    @State private var selectedEnvironment: RoomEnvironment = .dungeon
    @State private var selectedRoom: DesignerRoom? = nil
    @State private var selectedMonster: DesignerMonster? = nil
    @State private var selectedArtifact: DesignerArtifact? = nil
    @State private var selectedLibraryMonster: LibraryMonster? = nil
    @State private var selectedLibraryArtifact: LibraryArtifact? = nil
    @State private var columnVisibility = NavigationSplitViewVisibility.all

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {

            // ── Sidebar ────────────────────────────────────────────────
            SidebarView(
                document: document,
                selectedTool: $selectedTool,
                selectedEnvironment: $selectedEnvironment,
                selectedRoom: $selectedRoom,
                selectedMonster: $selectedMonster,
                selectedArtifact: $selectedArtifact,
                selectedLibraryMonster: $selectedLibraryMonster,
                selectedLibraryArtifact: $selectedLibraryArtifact
            )
            .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 260)

        } content: {

            // ── Canvas ─────────────────────────────────────────────────
            CanvasView(
                document: document,
                selectedTool: $selectedTool,
                selectedEnvironment: selectedEnvironment,
                selectedRoom: $selectedRoom,
                selectedMonster: $selectedMonster,
                selectedArtifact: $selectedArtifact
            )
            .navigationSplitViewColumnWidth(min: 400, ideal: 600, max: .infinity)
            .toolbar {
                canvasToolbar
            }

        } detail: {

            // ── Inspector ──────────────────────────────────────────────
            InspectorView(
                document: document,
                selectedRoom: $selectedRoom,
                selectedMonster: $selectedMonster,
                selectedArtifact: $selectedArtifact,
                selectedLibraryMonster: $selectedLibraryMonster,
                selectedLibraryArtifact: $selectedLibraryArtifact
            )
            .navigationSplitViewColumnWidth(min: 260, ideal: 280, max: 320)

        }
        .navigationTitle(document.name + (document.isDirty ? " •" : ""))
        .onChange(of: document.name) { _, _ in
            importMonstersToLibrary()
            importArtifactsToLibrary()
        }
    }

    // MARK: - Library Import

    func importMonstersToLibrary() {
        let existingNames = Set(libraryMonsters.map { $0.name.lowercased() })
        for monster in document.monsters {
            guard !existingNames.contains(monster.name.lowercased()) else { continue }
            let libraryMonster = LibraryMonster(
                name: monster.name,
                category: LibraryMonster.inferCategory(
                    name: monster.name,
                    friendliness: monster.friendliness
                ),
                hardiness:     monster.hardiness,
                agility:       monster.agility,
                friendliness:  monster.friendliness,
                courage:       monster.courage,
                gold:          monster.gold,
                weaponArtifact: monster.weaponArtifact,
                armor:         monster.armor,
                groupSize:     monster.groupSize,
                attackPercent: monster.attackPercent,
                dice:          monster.dice,
                sides:         monster.sides,
                sourceAdventure: document.name
            )
            modelContext.insert(libraryMonster)
        }
    }

    func importArtifactsToLibrary() {
        let existingNames = Set(libraryArtifacts.map { $0.name.lowercased() })
        for artifact in document.artifacts {
            guard !existingNames.contains(artifact.name.lowercased()) else { continue }
            let libraryArtifact = LibraryArtifact(
                name:           artifact.name,
                category:       LibraryArtifact.inferCategory(
                    name: artifact.name,
                    type: artifact.type.rawValue
                ),
                value:          artifact.value,
                weight:         artifact.weight,
                artifactType:   artifact.type.rawValue,
                odds:           artifact.odds,
                weaponType:     artifact.weaponType,
                dice:           artifact.dice,
                sides:          artifact.sides,
                sourceAdventure: document.name
            )
            modelContext.insert(libraryArtifact)
        }
    }

    // MARK: - Canvas Toolbar

    @ToolbarContentBuilder
    var canvasToolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button {
                validationErrors = document.validate()
                showValidation = true
            } label: {
                Label("Validate", systemImage: "checkmark.shield")
            }

            Button {
                showSendToEamon = true
            } label: {
                Label("Send to Eamon", systemImage: "paperplane")
            }
            .buttonStyle(.borderedProminent)
        }

        ToolbarItemGroup(placement: .secondaryAction) {
            Button {
                showFileImporter = true
            } label: {
                Label("Open", systemImage: "folder")
            }

            Button {
                showFileExporter = true
            } label: {
                Label("Save", systemImage: "square.and.arrow.down")
            }
        }
    }
}

// MARK: - Designer Tool

enum DesignerTool: String, CaseIterable {
    case select  = "Select"
    case room    = "Room"
    case passage = "Passage"
    case erase   = "Erase"

    var icon: String {
        switch self {
        case .select:  return "arrow.up.left"
        case .room:    return "rectangle"
        case .passage: return "arrow.up.right"
        case .erase:   return "eraser"
        }
    }
}
