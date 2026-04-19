//
//  SidebarView.swift
//  DungeonDesignerDiskette
//

import SwiftUI
import SwiftData

struct SidebarView: View {
    @Bindable var document: AdventureDocument
    @Binding var selectedTool: DesignerTool
    @Binding var selectedEnvironment: RoomEnvironment
    @Binding var selectedRoom: DesignerRoom?
    @Binding var selectedMonster: DesignerMonster?
    @Binding var selectedArtifact: DesignerArtifact?
    @Binding var selectedLibraryMonster: LibraryMonster?
    @Binding var selectedLibraryArtifact: LibraryArtifact?

    var body: some View {
        List {

            // MARK: Tools
            Section("Tools") {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(DesignerTool.allCases, id: \.self) { tool in
                        Button {
                            selectedTool = tool
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: tool.icon)
                                    .font(.system(size: 18))
                                Text(tool.rawValue)
                                    .font(.caption2)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(selectedTool == tool
                                ? Color.accentColor.opacity(0.15)
                                : Color.clear)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .strokeBorder(selectedTool == tool
                                        ? Color.accentColor
                                        : Color.clear, lineWidth: 1.5)
                            )
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(selectedTool == tool ? Color.accentColor : .secondary)
                    }
                }
                .listRowInsets(EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8))
                .listRowBackground(Color.clear)
            }

            // MARK: Environment
            Section("Environment") {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                    ForEach(RoomEnvironment.allCases, id: \.self) { env in
                        Button {
                            selectedEnvironment = env
                        } label: {
                            Text(env.displayName)
                                .font(.caption2)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(selectedEnvironment == env
                                    ? env.color.opacity(0.25)
                                    : Color.secondary.opacity(0.08))
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .strokeBorder(selectedEnvironment == env
                                            ? env.color
                                            : Color.clear, lineWidth: 1.5)
                                )
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(selectedEnvironment == env ? .primary : .secondary)
                    }
                }
                .listRowInsets(EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8))
                .listRowBackground(Color.clear)
            }

            // MARK: Rooms
            Section {
                ForEach(document.rooms.sorted { $0.id < $1.id }) { room in
                    Button {
                        selectedRoom = room
                        selectedMonster = nil
                        selectedArtifact = nil
                    } label: {
                        HStack(spacing: 8) {
                            Circle()
                                .fill(room.environment.color)
                                .frame(width: 8, height: 8)
                            Text("\(room.id) — \(room.name)")
                                .font(.callout)
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Spacer()
                            if room.id == document.startRoomID {
                                Text("Start")
                                    .font(.caption2)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(Color.accentColor.opacity(0.15))
                                    .clipShape(Capsule())
                                    .foregroundStyle(Color.accentColor)
                            }
                            if room.id == document.exitRoomID {
                                Text("Exit")
                                    .font(.caption2)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(Color.secondary.opacity(0.12))
                                    .clipShape(Capsule())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(selectedRoom?.id == room.id
                        ? Color.accentColor.opacity(0.1)
                        : Color.clear)
                }
            } header: {
                HStack {
                    Text("Rooms")
                    Spacer()
                    Button {
                        let room = document.addRoom(at: CGPoint(x: 300, y: 300))
                        selectedRoom = room
                    } label: {
                        Image(systemName: "plus")
                            .font(.caption)
                    }
                }
            }

            // MARK: Monsters
            Section {
                ForEach(document.monsters.sorted { $0.id < $1.id }) { monster in
                    Button {
                        selectedMonster = monster
                        selectedRoom = nil
                        selectedArtifact = nil
                    } label: {
                        HStack(spacing: 8) {
                            Circle()
                                .fill(monster.isHostile ? Color.red : monster.isFriendly ? Color.green : Color.orange)
                                .frame(width: 8, height: 8)
                            Text(monster.name)
                                .font(.callout)
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Spacer()
                            if monster.room != 0 {
                                Text("Rm \(monster.room)")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            } else {
                                Text("unplaced")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(selectedMonster?.id == monster.id
                        ? Color.red.opacity(0.08)
                        : Color.clear)
                }
            } header: {
                HStack {
                    Text("Monsters")
                    Spacer()
                    Button {
                        let m = DesignerMonster(id: document.nextMonsterID)
                        document.monsters.append(m)
                        document.isDirty = true
                        selectedMonster = m
                    } label: {
                        Image(systemName: "plus")
                            .font(.caption)
                    }
                }
            }

            // MARK: Artifacts
            Section {
                ForEach(document.artifacts.sorted { $0.id < $1.id }) { artifact in
                    Button {
                        selectedArtifact = artifact
                        selectedRoom = nil
                        selectedMonster = nil
                    } label: {
                        HStack(spacing: 8) {
                            Circle()
                                .fill(artifact.isWeapon ? Color.purple : Color.green)
                                .frame(width: 8, height: 8)
                            Text(artifact.name)
                                .font(.callout)
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Spacer()
                            if artifact.room != 0 {
                                Text("Rm \(artifact.room)")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            } else {
                                Text("unplaced")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(selectedArtifact?.id == artifact.id
                        ? Color.green.opacity(0.08)
                        : Color.clear)
                }
            } header: {
                HStack {
                    Text("Artifacts")
                    Spacer()
                    Button {
                        let a = DesignerArtifact(id: document.nextArtifactID)
                        document.artifacts.append(a)
                        document.isDirty = true
                        selectedArtifact = a
                    } label: {
                        Image(systemName: "plus")
                            .font(.caption)
                    }
                }
            }

            BestiarySection(document: document, selectedMonster: $selectedMonster, selectedLibraryMonster: $selectedLibraryMonster)

            TreasureSection(document: document, selectedArtifact: $selectedArtifact, selectedLibraryArtifact: $selectedLibraryArtifact)
        }
        .listStyle(.sidebar)
        .navigationTitle("Designer")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Bestiary Section

struct BestiarySection: View {
    @Bindable var document: AdventureDocument
    @Binding var selectedMonster: DesignerMonster?
    @Binding var selectedLibraryMonster: LibraryMonster?
    @Query(sort: \LibraryMonster.name) var libraryMonsters: [LibraryMonster]
    @State private var searchText = ""
    @State private var selectedCategory: MonsterCategory? = nil

    var filteredMonsters: [LibraryMonster] {
        libraryMonsters.filter { monster in
            let matchesSearch = searchText.isEmpty ||
                monster.name.localizedCaseInsensitiveContains(searchText)
            let matchesCategory = selectedCategory == nil ||
                monster.category == selectedCategory
            return matchesSearch && matchesCategory
        }
    }

    var groupedMonsters: [(MonsterCategory, [LibraryMonster])] {
        let grouped = Dictionary(grouping: filteredMonsters) { $0.category }
        return MonsterCategory.allCases
            .compactMap { cat -> (MonsterCategory, [LibraryMonster])? in
                guard let monsters = grouped[cat], !monsters.isEmpty else { return nil }
                return (cat, monsters.sorted { $0.name < $1.name })
            }
    }

    var body: some View {
        Section {
            // Search
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                    .font(.caption)
                TextField("Search bestiary...", text: $searchText)
                    .font(.caption)
            }
            .listRowInsets(EdgeInsets(top: 4, leading: 12, bottom: 4, trailing: 12))

            // Category filter pills
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    categoryPill(nil, label: "All")
                    ForEach(MonsterCategory.allCases, id: \.self) { cat in
                        let count = libraryMonsters.filter { $0.category == cat }.count
                        if count > 0 {
                            categoryPill(cat, label: cat.rawValue)
                        }
                    }
                }
                .padding(.horizontal, 4)
            }
            .listRowInsets(EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8))

            // Monster rows grouped by category
            ForEach(groupedMonsters, id: \.0) { category, monsters in
                Section {
                    ForEach(monsters) { monster in
                        monsterRow(monster, category: category)
                    }
                } header: {
                    Label(category.rawValue, systemImage: category.icon)
                        .font(.caption)
                        .foregroundStyle(category.color)
                }
            }

            if filteredMonsters.isEmpty {
                Text(libraryMonsters.isEmpty
                    ? "Load an adventure to populate the bestiary."
                    : "No monsters match your search.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .listRowBackground(Color.clear)
            }

        } header: {
            HStack {
                Text("Bestiary")
                Spacer()
                Text("\(libraryMonsters.count)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private func categoryPill(_ category: MonsterCategory?, label: String) -> some View {
        let isSelected = selectedCategory == category
        Button {
            selectedCategory = category
        } label: {
            Text(label)
                .font(.caption2)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(isSelected
                    ? (category?.color ?? Color.accentColor).opacity(0.2)
                    : Color.secondary.opacity(0.1))
                .clipShape(Capsule())
                .foregroundStyle(isSelected
                    ? (category?.color ?? Color.accentColor)
                    : .secondary)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func monsterRow(_ monster: LibraryMonster, category: MonsterCategory) -> some View {
        HStack(spacing: 8) {
            Button {
                let m = monster.instantiate(id: document.nextMonsterID)
                document.monsters.append(m)
                document.isDirty = true
                selectedMonster = m
                selectedLibraryMonster = nil
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: category.icon)
                        .font(.caption)
                        .foregroundStyle(category.color)
                        .frame(width: 16)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(monster.name)
                            .font(.callout)
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        Text("HD:\(monster.hardiness) AG:\(monster.agility) ATK:\(monster.attackPercent)%")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "plus.circle")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .buttonStyle(.plain)

            Button {
                selectedLibraryMonster = monster
                selectedMonster = nil
            } label: {
                Image(systemName: "info.circle")
                    .font(.caption)
                    .foregroundStyle(selectedLibraryMonster?.id == monster.id
                        ? category.color : Color.secondary.opacity(0.4))
            }
            .buttonStyle(.plain)
        }
        .listRowBackground(selectedLibraryMonster?.id == monster.id
            ? category.color.opacity(0.08)
            : Color.clear)
    }
}

// MARK: - Treasure Section

struct TreasureSection: View {
    @Bindable var document: AdventureDocument
    @Binding var selectedArtifact: DesignerArtifact?
    @Binding var selectedLibraryArtifact: LibraryArtifact?
    @Query(sort: \LibraryArtifact.name) var libraryArtifacts: [LibraryArtifact]
    @State private var searchText = ""
    @State private var selectedCategory: ArtifactCategory? = nil

    var filteredArtifacts: [LibraryArtifact] {
        libraryArtifacts.filter { artifact in
            let matchesSearch = searchText.isEmpty ||
                artifact.name.localizedCaseInsensitiveContains(searchText)
            let matchesCategory = selectedCategory == nil ||
                artifact.category == selectedCategory
            return matchesSearch && matchesCategory
        }
    }

    var groupedArtifacts: [(ArtifactCategory, [LibraryArtifact])] {
        let grouped = Dictionary(grouping: filteredArtifacts) { $0.category }
        return ArtifactCategory.allCases
            .compactMap { cat -> (ArtifactCategory, [LibraryArtifact])? in
                guard let artifacts = grouped[cat], !artifacts.isEmpty else { return nil }
                return (cat, artifacts.sorted { $0.name < $1.name })
            }
    }

    var body: some View {
        Section {
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                    .font(.caption)
                TextField("Search treasury...", text: $searchText)
                    .font(.caption)
            }
            .listRowInsets(EdgeInsets(top: 4, leading: 12, bottom: 4, trailing: 12))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    categoryPill(nil, label: "All")
                    ForEach(ArtifactCategory.allCases, id: \.self) { cat in
                        let count = libraryArtifacts.filter { $0.category == cat }.count
                        if count > 0 { categoryPill(cat, label: cat.rawValue) }
                    }
                }
                .padding(.horizontal, 4)
            }
            .listRowInsets(EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8))

            ForEach(groupedArtifacts, id: \.0) { category, artifacts in
                Section {
                    ForEach(artifacts) { artifact in
                        artifactRow(artifact, category: category)
                    }
                } header: {
                    Label(category.rawValue, systemImage: category.icon)
                        .font(.caption)
                        .foregroundStyle(category.color)
                }
            }

            if filteredArtifacts.isEmpty {
                Text(libraryArtifacts.isEmpty
                    ? "Load an adventure to populate the treasury."
                    : "No artifacts match your search.")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .listRowBackground(Color.clear)
            }

        } header: {
            HStack {
                Text("Treasury")
                Spacer()
                Text("\(libraryArtifacts.count)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private func artifactRow(_ artifact: LibraryArtifact, category: ArtifactCategory) -> some View {
        HStack(spacing: 8) {
            Button {
                let a = artifact.instantiate(id: document.nextArtifactID)
                document.artifacts.append(a)
                document.isDirty = true
                selectedArtifact = a
                selectedLibraryArtifact = nil
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: category.icon)
                        .font(.caption)
                        .foregroundStyle(category.color)
                        .frame(width: 16)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(artifact.name)
                            .font(.callout)
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        Text("\(artifact.value) GP · \(artifact.weight) lbs")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "plus.circle")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .buttonStyle(.plain)

            Button {
                selectedLibraryArtifact = artifact
                selectedArtifact = nil
            } label: {
                Image(systemName: "info.circle")
                    .font(.caption)
                    .foregroundStyle(selectedLibraryArtifact?.id == artifact.id
                        ? category.color : Color.secondary.opacity(0.4))
            }
            .buttonStyle(.plain)
        }
        .listRowBackground(selectedLibraryArtifact?.id == artifact.id
            ? category.color.opacity(0.08)
            : Color.clear)
    }

    @ViewBuilder
    private func categoryPill(_ category: ArtifactCategory?, label: String) -> some View {
        let isSelected = selectedCategory == category
        Button {
            selectedCategory = category
        } label: {
            Text(label)
                .font(.caption2)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(isSelected
                    ? (category?.color ?? Color.accentColor).opacity(0.2)
                    : Color.secondary.opacity(0.1))
                .clipShape(Capsule())
                .foregroundStyle(isSelected
                    ? (category?.color ?? Color.accentColor)
                    : .secondary)
        }
        .buttonStyle(.plain)
    }
}
