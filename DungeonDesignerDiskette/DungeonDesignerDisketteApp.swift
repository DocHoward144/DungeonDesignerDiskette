//
//  DungeonDesignerDiskette.swift
//  DungeonDesignerDiskette
//
//  App entry point. Wires up the iPadOS 26 menu bar via .commands().
//  File/Edit/View come free from the system; we add Adventure and Room.

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

@main
struct DungeonDesignerDiskette: App {

    @State private var document = AdventureDocument()
    @State private var showFileImporter = false
    @State private var showFileExporter = false
    @State private var showValidation = false
    @State private var validationErrors: [AdventureDocument.ValidationError] = []
    @State private var loadError: String? = nil
    @State private var showLoadError = false
    @State private var showSendToEamon = false

    var body: some Scene {
        WindowGroup {
            ContentView(
                document: document,
                showFileImporter: $showFileImporter,
                showFileExporter: $showFileExporter,
                showValidation: $showValidation,
                validationErrors: $validationErrors,
                showSendToEamon: $showSendToEamon
            )
            .onChange(of: showSendToEamon) { _, newVal in
                if newVal {
                    sendToEamon()
                    showSendToEamon = false
                }
            }
            .fileImporter(
                isPresented: $showFileImporter,
                allowedContentTypes: [.json],
                allowsMultipleSelection: false
            ) { result in
                guard case .success(let urls) = result,
                      let url = urls.first else { return }
                guard url.startAccessingSecurityScopedResource() else {
                    loadError = "Permission denied accessing that file."
                    showLoadError = true
                    return
                }
                defer { url.stopAccessingSecurityScopedResource() }
                do {
                    document = try AdventureDocument.load(from: url)
                } catch {
                    loadError = error.localizedDescription
                    showLoadError = true
                }
            }
            .fileExporter(
                isPresented: $showFileExporter,
                document: AdventureJSONFile(document: document),
                contentType: .json,
                defaultFilename: document.name
                    .lowercased()
                    .replacingOccurrences(of: " ", with: "_")
            ) { result in
                if case .success(let url) = result {
                    document.fileURL = url
                    document.isDirty = false
                }
            }
            .sheet(isPresented: $showValidation) {
                ValidationSheet(errors: validationErrors)
            }
            .alert(loadError?.hasSuffix("Eamon.") == true ? "Sent!" : "Error",
                   isPresented: $showLoadError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(loadError ?? "Unknown error")
            }
        }
        .modelContainer(for: [LibraryMonster.self, LibraryArtifact.self])
        .commands {
            // Replace system New/Open with ours
            CommandGroup(replacing: .newItem) {
                Button("New Adventure") {
                    if document.isDirty {
                        // SwiftUI confirmationDialog can't be triggered from commands,
                        // so we use the save flow first — user can cancel
                        showFileExporter = true
                    } else {
                        document = AdventureDocument()
                    }
                }
                .keyboardShortcut("n", modifiers: .command)

                Button("Open...") {
                    showFileImporter = true
                }
                .keyboardShortcut("o", modifiers: .command)

                Divider()

                Button("Save") {
                    if let url = document.fileURL {
                        // Silent save to existing file
                        do {
                            let data = try document.exportJSON()
                            try data.write(to: url)
                            document.isDirty = false
                        } catch {
                            loadError = error.localizedDescription
                            showLoadError = true
                        }
                    } else {
                        // No file yet — fall through to Save As
                        showFileExporter = true
                    }
                }
                .keyboardShortcut("s", modifiers: .command)

                Button("Save As...") {
                    showFileExporter = true
                }
                .keyboardShortcut("s", modifiers: [.command, .shift])
            }

            // Adventure menu
            CommandMenu("Adventure") {
                Button("Adventure Settings...") {
                    // Handled via inspector
                }
                .keyboardShortcut(",", modifiers: .command)

                Divider()

                Button("Validate") {
                    validationErrors = document.validate()
                    showValidation = true
                }
                .keyboardShortcut("k", modifiers: .command)

                Divider()

                Button("Send to Eamon") {
                    showSendToEamon = true
                }
                .keyboardShortcut("e", modifiers: [.command, .shift])
            }

            // Room menu — actions on selected room handled via FocusedValue
            CommandMenu("Room") {
                Button("New Room") {
                    _ = document.addRoom(at: CGPoint(x: 300, y: 300))
                }
                .keyboardShortcut("r", modifiers: [.command, .shift])

                Divider()

                Button("New Monster") {
                    let m = DesignerMonster(id: document.nextMonsterID)
                    document.monsters.append(m)
                    document.isDirty = true
                }

                Button("New Artifact") {
                    let a = DesignerArtifact(id: document.nextArtifactID)
                    document.artifacts.append(a)
                    document.isDirty = true
                }

                Divider()

                Button("Select All Rooms") { }
                    .keyboardShortcut("a", modifiers: .command)
            }

            SidebarCommands()
        }
    }

    // MARK: - Send to Eamon

    let appGroupID = "group.com.howardkeep.eamon"

    private func sendToEamon() {
        let errors = document.validate().filter { $0.severity == .error }
        guard errors.isEmpty else {
            validationErrors = document.validate()
            showValidation = true
            return
        }

        do {
            let jsonData = try document.exportJSON()
            let fileName = "\(document.name.lowercased().replacingOccurrences(of: " ", with: "_")).json"

            // Use shared App Group container — same location Eamon2K26 reads from
            let base: URL
            if let group = FileManager.default.containerURL(
                forSecurityApplicationGroupIdentifier: appGroupID) {
                base = group
            } else {
                base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            }

            let adventuresDir = base.appendingPathComponent("Adventures", isDirectory: true)
            try FileManager.default.createDirectory(
                at: adventuresDir, withIntermediateDirectories: true, attributes: nil)

            let dest = adventuresDir.appendingPathComponent(fileName)
            try jsonData.write(to: dest)

            document.fileURL = dest
            document.isDirty = false

            loadError = "\(document.name) sent to Eamon."
            showLoadError = true

        } catch {
            loadError = "Export failed: \(error.localizedDescription)"
            showLoadError = true
        }
    }
}

// MARK: - FileDocument wrapper for fileExporter

struct AdventureJSONFile: FileDocument {
    static var readableContentTypes = [UTType.json]

    let document: AdventureDocument

    init(document: AdventureDocument) {
        self.document = document
    }

    init(configuration: ReadConfiguration) throws {
        document = AdventureDocument()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let data = try document.exportJSON()
        return FileWrapper(regularFileWithContents: data)
    }
}
