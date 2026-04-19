//
//  InspectorView.swift
//  DungeonDesignerDiskette
//

import SwiftUI
import SwiftData

struct InspectorView: View {
    @Bindable var document: AdventureDocument
    @Binding var selectedRoom: DesignerRoom?
    @Binding var selectedMonster: DesignerMonster?
    @Binding var selectedArtifact: DesignerArtifact?
    @Binding var selectedLibraryMonster: LibraryMonster?
    @Binding var selectedLibraryArtifact: LibraryArtifact?

    var body: some View {
        Group {
            if let room = selectedRoom {
                RoomInspector(document: document, room: room, selectedRoom: $selectedRoom)
            } else if let monster = selectedMonster {
                MonsterInspector(document: document, monster: monster, selectedMonster: $selectedMonster)
            } else if let artifact = selectedArtifact {
                ArtifactInspector(document: document, artifact: artifact, selectedArtifact: $selectedArtifact)
            } else if let libraryMonster = selectedLibraryMonster {
                LibraryMonsterInspector(monster: libraryMonster, selectedLibraryMonster: $selectedLibraryMonster)
            } else if let libraryArtifact = selectedLibraryArtifact {
                LibraryArtifactInspector(artifact: libraryArtifact, selectedLibraryArtifact: $selectedLibraryArtifact)
            } else {
                AdventureInspector(document: document)
            }
        }
    }
}

// MARK: - Adventure Inspector (shown when nothing selected)

struct AdventureInspector: View {
    @Bindable var document: AdventureDocument

    var body: some View {
        Form {
            Section("Adventure") {
                LabeledContent("Name") {
                    TextField("Name", text: $document.name)
                        .multilineTextAlignment(.trailing)
                        .onChange(of: document.name) { _, _ in document.isDirty = true }
                }
                LabeledContent("Author") {
                    TextField("Author", text: $document.author)
                        .multilineTextAlignment(.trailing)
                        .onChange(of: document.author) { _, _ in document.isDirty = true }
                }
                LabeledContent("Version") {
                    TextField("Version", text: $document.version)
                        .multilineTextAlignment(.trailing)
                        .onChange(of: document.version) { _, _ in document.isDirty = true }
                }
            }

            Section("Structure") {
                LabeledContent("Start Room") {
                    Picker("", selection: $document.startRoomID) {
                        ForEach(document.rooms.sorted { $0.id < $1.id }) { room in
                            Text("\(room.id) — \(room.name)").tag(room.id)
                        }
                    }
                    .onChange(of: document.startRoomID) { _, _ in document.isDirty = true }
                }
                LabeledContent("Exit Room ID") {
                    TextField("0", value: $document.exitRoomID, format: .number)
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.numberPad)
                        .onChange(of: document.exitRoomID) { _, _ in document.isDirty = true }
                }
                Text("Exit room 0 means returning north from the start room exits the adventure.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Passages") {
                Toggle("Auto-connect return exits", isOn: $document.autoConnectExits)
                Text("When on, connecting Room A → Room B automatically wires the return exit in Room B, unless it's already occupied. Turn off to create one-way passages intentionally.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Summary") {
                LabeledContent("Rooms", value: "\(document.rooms.count)")
                LabeledContent("Monsters", value: "\(document.monsters.count)")
                LabeledContent("Artifacts", value: "\(document.artifacts.count)")
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Adventure")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Room Inspector

struct RoomInspector: View {
    @Bindable var document: AdventureDocument
    @Bindable var room: DesignerRoom
    @Binding var selectedRoom: DesignerRoom?
    @State private var showDeleteConfirm = false

    var monstersHere: [DesignerMonster] {
        document.monsters.filter { $0.room == room.id }
    }

    var artifactsHere: [DesignerArtifact] {
        document.artifacts.filter { $0.room == room.id }
    }

    var body: some View {
        Form {
            Section("Room \(room.id)") {
                LabeledContent("Name") {
                    TextField("Name", text: $room.name)
                        .multilineTextAlignment(.trailing)
                        .onChange(of: room.name) { _, _ in document.isDirty = true }
                }

                LabeledContent("Environment") {
                    Picker("", selection: $room.environment) {
                        ForEach(RoomEnvironment.allCases, id: \.self) { env in
                            Text(env.displayName).tag(env)
                        }
                    }
                    .onChange(of: room.environment) { _, _ in document.isDirty = true }
                }
            }

            Section("Description") {
                TextEditor(text: $room.description)
                    .font(.callout)
                    .frame(minHeight: 80)
                    .onChange(of: room.description) { _, _ in document.isDirty = true }
            }

            Section("Exits") {
                ForEach(["N","S","E","W","U","D"], id: \.self) { dir in
                    exitRow(dir)
                }
            }

            Section("Role") {
                Button {
                    document.startRoomID = room.id
                    document.isDirty = true
                } label: {
                    Label("Set as Start Room", systemImage: "flag.fill")
                        .foregroundStyle(document.startRoomID == room.id ? Color.accentColor : .primary)
                }

                Button {
                    document.exitRoomID = room.id
                    document.isDirty = true
                } label: {
                    Label("Set as Exit Room", systemImage: "door.right.hand.open")
                        .foregroundStyle(document.exitRoomID == room.id ? .secondary : .primary)
                }
            }

            if !monstersHere.isEmpty {
                Section("Monsters Here") {
                    ForEach(monstersHere) { monster in
                        Label(monster.name, systemImage: "bolt.fill")
                            .foregroundStyle(.red)
                    }
                }
            }

            if !artifactsHere.isEmpty {
                Section("Artifacts Here") {
                    ForEach(artifactsHere) { artifact in
                        Label(artifact.name, systemImage: "sparkles")
                            .foregroundStyle(.green)
                    }
                }
            }

            Section {
                Button(role: .destructive) {
                    showDeleteConfirm = true
                } label: {
                    Label("Delete Room", systemImage: "trash")
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(room.name)
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(
            "Delete \"\(room.name)\"?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Delete Room", role: .destructive) {
                document.deleteRoom(room)
                selectedRoom = nil
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("No takebacks. All exits connecting to this room will also be removed.")
        }
    }

    @ViewBuilder
    private func exitRow(_ dir: String) -> some View {
        let dest = room.exits.destination(for: dir)
        let dirName: [String:String] = ["N":"North","S":"South","E":"East","W":"West","U":"Up","D":"Down"]

        LabeledContent(dirName[dir] ?? dir) {
            Picker("", selection: Binding(
                get: { room.exits.destination(for: dir) },
                set: { newVal in
                    document.connectExit(from: room, direction: dir, to: newVal)
                }
            )) {
                Text("None").tag(0)
                ForEach(document.rooms.filter { $0.id != room.id }.sorted { $0.id < $1.id }) { r in
                    Text("\(r.id) — \(r.name)").tag(r.id)
                }
            }
        }
        .foregroundStyle(dest != 0 ? .primary : .tertiary)
    }
}

// MARK: - Monster Inspector

struct MonsterInspector: View {
    @Bindable var document: AdventureDocument
    @Bindable var monster: DesignerMonster
    @Binding var selectedMonster: DesignerMonster?
    @State private var showDeleteConfirm = false

    var body: some View {
        Form {
            Section("Identity") {
                LabeledContent("Name") {
                    TextField("Name", text: $monster.name)
                        .multilineTextAlignment(.trailing)
                        .onChange(of: monster.name) { _, _ in document.isDirty = true }
                }
                LabeledContent("Room") {
                    Picker("", selection: $monster.room) {
                        Text("Unplaced").tag(0)
                        ForEach(document.rooms.sorted { $0.id < $1.id }) { room in
                            Text("\(room.id) — \(room.name)").tag(room.id)
                        }
                    }
                    .onChange(of: monster.room) { _, _ in document.isDirty = true }
                }
            }

            Section("Combat") {
                statRow("Hardiness", value: $monster.hardiness, range: 1...99)
                statRow("Agility", value: $monster.agility, range: 1...99)
                statRow("Attack %", value: $monster.attackPercent, range: 1...99)
                statRow("Armor", value: $monster.armor, range: 0...10)
                LabeledContent("Damage") {
                    HStack {
                        Stepper("\(monster.dice)", value: $monster.dice, in: 1...9)
                            .onChange(of: monster.dice) { _, _ in document.isDirty = true }
                        Text("d")
                        Stepper("\(monster.sides)", value: $monster.sides, in: 1...20)
                            .onChange(of: monster.sides) { _, _ in document.isDirty = true }
                    }
                }
            }

            Section("Behaviour") {
                statRow("Friendliness", value: $monster.friendliness, range: 0...100)
                statRow("Courage", value: $monster.courage, range: 0...100)
                statRow("Group Size", value: $monster.groupSize, range: 1...20)
                statRow("Gold", value: $monster.gold, range: 0...9999)

                HStack {
                    VStack(alignment: .leading) {
                        Text("Disposition")
                            .font(.callout)
                        Text(monster.isHostile ? "Hostile" : monster.isFriendly ? "Friendly" : "Neutral")
                            .font(.caption)
                            .foregroundStyle(monster.isHostile ? .red : monster.isFriendly ? .green : .orange)
                    }
                    Spacer()
                }
            }

            Section {
                Button(role: .destructive) {
                    showDeleteConfirm = true
                } label: {
                    Label("Delete Monster", systemImage: "trash")
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(monster.name)
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(
            "Delete \"\(monster.name)\"?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Delete Monster", role: .destructive) {
                document.deleteMonster(monster)
                selectedMonster = nil
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("No takebacks.")
        }
    }

    @ViewBuilder
    private func statRow(_ label: String, value: Binding<Int>, range: ClosedRange<Int>) -> some View {
        LabeledContent(label) {
            HStack {
                Text("\(value.wrappedValue)")
                    .monospacedDigit()
                    .frame(minWidth: 32, alignment: .trailing)
                Stepper("", value: value, in: range)
                    .labelsHidden()
                    .onChange(of: value.wrappedValue) { _, _ in document.isDirty = true }
            }
        }
    }
}

// MARK: - Artifact Inspector

struct ArtifactInspector: View {
    @Bindable var document: AdventureDocument
    @Bindable var artifact: DesignerArtifact
    @Binding var selectedArtifact: DesignerArtifact?
    @State private var showDeleteConfirm = false

    var body: some View {
        Form {
            Section("Identity") {
                LabeledContent("Name") {
                    TextField("Name", text: $artifact.name)
                        .multilineTextAlignment(.trailing)
                        .onChange(of: artifact.name) { _, _ in document.isDirty = true }
                }
                LabeledContent("Type") {
                    Picker("", selection: $artifact.type) {
                        ForEach(ArtifactType.allCases, id: \.self) { type in
                            Text(type.displayName).tag(type)
                        }
                    }
                    .onChange(of: artifact.type) { _, _ in document.isDirty = true }
                }
                LabeledContent("Room") {
                    Picker("", selection: $artifact.room) {
                        Text("Unplaced").tag(0)
                        ForEach(document.rooms.sorted { $0.id < $1.id }) { room in
                            Text("\(room.id) — \(room.name)").tag(room.id)
                        }
                    }
                    .onChange(of: artifact.room) { _, _ in document.isDirty = true }
                }
            }

            Section("Properties") {
                statRow("Value (GP)", value: $artifact.value, range: 0...99999)
                statRow("Weight", value: $artifact.weight, range: 0...999)
            }

            if artifact.isWeapon {
                Section("Weapon Stats") {
                    statRow("Odds Modifier", value: $artifact.odds, range: -20...20)
                    LabeledContent("Damage") {
                        HStack {
                            Stepper("\(artifact.dice)", value: $artifact.dice, in: 1...9)
                                .onChange(of: artifact.dice) { _, _ in document.isDirty = true }
                            Text("d")
                            Stepper("\(artifact.sides)", value: $artifact.sides, in: 1...20)
                                .onChange(of: artifact.sides) { _, _ in document.isDirty = true }
                        }
                    }
                    statRow("Weapon Type", value: $artifact.weaponType, range: 0...5)
                }
            }

            Section {
                Button(role: .destructive) {
                    showDeleteConfirm = true
                } label: {
                    Label("Delete Artifact", systemImage: "trash")
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(artifact.name)
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(
            "Delete \"\(artifact.name)\"?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Delete Artifact", role: .destructive) {
                document.deleteArtifact(artifact)
                selectedArtifact = nil
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("No takebacks.")
        }
    }

    @ViewBuilder
    private func statRow(_ label: String, value: Binding<Int>, range: ClosedRange<Int>) -> some View {
        LabeledContent(label) {
            HStack {
                Text("\(value.wrappedValue)")
                    .monospacedDigit()
                    .frame(minWidth: 48, alignment: .trailing)
                Stepper("", value: value, in: range)
                    .labelsHidden()
                    .onChange(of: value.wrappedValue) { _, _ in document.isDirty = true }
            }
        }
    }
}

// MARK: - Library Monster Inspector

struct LibraryMonsterInspector: View {
    @Bindable var monster: LibraryMonster
    @Binding var selectedLibraryMonster: LibraryMonster?
    @Environment(\.modelContext) private var modelContext
    @State private var showDeleteConfirm = false

    var body: some View {
        Form {
            Section("Bestiary Entry") {
                LabeledContent("Name") {
                    TextField("Name", text: $monster.name)
                        .multilineTextAlignment(.trailing)
                }

                LabeledContent("Category") {
                    Picker("", selection: $monster.category) {
                        ForEach(MonsterCategory.allCases, id: \.self) { cat in
                            Label(cat.rawValue, systemImage: cat.icon).tag(cat)
                        }
                    }
                }

                LabeledContent("Source") {
                    TextField("Adventure", text: $monster.sourceAdventure)
                        .multilineTextAlignment(.trailing)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Stats") {
                statRow("Hardiness",     value: $monster.hardiness,     range: 1...99)
                statRow("Agility",       value: $monster.agility,       range: 1...99)
                statRow("Attack %",      value: $monster.attackPercent, range: 0...99)
                statRow("Armor",         value: $monster.armor,         range: 0...10)
                statRow("Courage",       value: $monster.courage,       range: 0...100)
                statRow("Friendliness",  value: $monster.friendliness,  range: 0...100)
                statRow("Gold",          value: $monster.gold,          range: 0...9999)
                LabeledContent("Damage") {
                    HStack {
                        Stepper("\(monster.dice)", value: $monster.dice, in: 1...9)
                        Text("d")
                        Stepper("\(monster.sides)", value: $monster.sides, in: 1...20)
                    }
                }
            }

            Section("Notes") {
                TextEditor(text: $monster.notes)
                    .font(.callout)
                    .frame(minHeight: 60)
            }

            Section {
                Button(role: .destructive) {
                    showDeleteConfirm = true
                } label: {
                    Label("Remove from Bestiary", systemImage: "trash")
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(monster.name)
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(
            "Remove \"\(monster.name)\" from the bestiary?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Remove", role: .destructive) {
                modelContext.delete(monster)
                selectedLibraryMonster = nil
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("No takebacks. This only removes it from the library, not from any adventures.")
        }
    }

    @ViewBuilder
    private func statRow(_ label: String, value: Binding<Int>, range: ClosedRange<Int>) -> some View {
        LabeledContent(label) {
            HStack {
                Text("\(value.wrappedValue)")
                    .monospacedDigit()
                    .frame(minWidth: 40, alignment: .trailing)
                Stepper("", value: value, in: range)
                    .labelsHidden()
            }
        }
    }
}

// MARK: - Library Artifact Inspector

struct LibraryArtifactInspector: View {
    @Bindable var artifact: LibraryArtifact
    @Binding var selectedLibraryArtifact: LibraryArtifact?
    @Environment(\.modelContext) private var modelContext
    @State private var showDeleteConfirm = false

    var isWeapon: Bool {
        artifact.category == .weapon || artifact.category == .magicWeapon
    }

    var body: some View {
        Form {
            Section("Library Entry") {
                LabeledContent("Name") {
                    TextField("Name", text: $artifact.name)
                        .multilineTextAlignment(.trailing)
                }
                LabeledContent("Category") {
                    Picker("", selection: $artifact.category) {
                        ForEach(ArtifactCategory.allCases, id: \.self) { cat in
                            Label(cat.rawValue, systemImage: cat.icon).tag(cat)
                        }
                    }
                }
                LabeledContent("Source") {
                    TextField("Adventure", text: $artifact.sourceAdventure)
                        .multilineTextAlignment(.trailing)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Properties") {
                statRow("Value (GP)", value: $artifact.value,  range: 0...99999)
                statRow("Weight",     value: $artifact.weight, range: 0...999)
            }

            if isWeapon {
                Section("Weapon Stats") {
                    statRow("Odds Modifier", value: $artifact.odds,       range: -20...20)
                    statRow("Weapon Type",   value: $artifact.weaponType, range: 0...5)
                    LabeledContent("Damage") {
                        HStack {
                            Stepper("\(artifact.dice)", value: $artifact.dice, in: 1...9)
                            Text("d")
                            Stepper("\(artifact.sides)", value: $artifact.sides, in: 1...20)
                        }
                    }
                }
            }

            Section("Notes") {
                TextEditor(text: $artifact.notes)
                    .font(.callout)
                    .frame(minHeight: 60)
            }

            Section {
                Button(role: .destructive) {
                    showDeleteConfirm = true
                } label: {
                    Label("Remove from Library", systemImage: "trash")
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(artifact.name)
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(
            "Remove \"\(artifact.name)\" from the library?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Remove", role: .destructive) {
                modelContext.delete(artifact)
                selectedLibraryArtifact = nil
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("No takebacks. This only removes it from the library, not from any adventures.")
        }
    }

    @ViewBuilder
    private func statRow(_ label: String, value: Binding<Int>, range: ClosedRange<Int>) -> some View {
        LabeledContent(label) {
            HStack {
                Text("\(value.wrappedValue)")
                    .monospacedDigit()
                    .frame(minWidth: 40, alignment: .trailing)
                Stepper("", value: value, in: range)
                    .labelsHidden()
            }
        }
    }
}
