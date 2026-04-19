//
//  AdventureDocument.swift
//  DungeonDesignerDiskette
//
//  Mutable adventure data model for the designer.
//  Separate from Eamon2K26's immutable AdventureData — the designer
//  needs @Observable classes with canvas positions and edit history.
//
//  Export produces JSON that Eamon2K26 can load directly.

import SwiftUI

// MARK: - Adventure Document

@Observable
class AdventureDocument {
    var id: String
    var name: String
    var author: String
    var version: String
    var startRoomID: Int
    var exitRoomID: Int

    var rooms: [DesignerRoom] = []
    var monsters: [DesignerMonster] = []
    var artifacts: [DesignerArtifact] = []

    var isDirty: Bool = false           // Unsaved changes
    var fileURL: URL? = nil             // nil = unsaved new document
    var autoConnectExits: Bool = true   // Auto-wire return exit when connecting rooms

    init() {
        self.id = UUID().uuidString.lowercased().prefix(8).description
        self.name = "Untitled Adventure"
        self.author = ""
        self.version = "1.0"
        self.startRoomID = 1
        self.exitRoomID = 0

        // Start with one room so the canvas isn't empty
        let startRoom = DesignerRoom(id: 1, name: "Entrance", position: CGPoint(x: 200, y: 200))
        startRoom.description = "You stand at the entrance."
        rooms.append(startRoom)
    }

    // MARK: - Room management

    var nextRoomID: Int {
        (rooms.map(\.id).max() ?? 0) + 1
    }

    var nextMonsterID: Int {
        (monsters.map(\.id).max() ?? 0) + 1
    }

    var nextArtifactID: Int {
        (artifacts.map(\.id).max() ?? 0) + 1
    }

    func addRoom(at position: CGPoint) -> DesignerRoom {
        let room = DesignerRoom(id: nextRoomID, name: "Room \(nextRoomID)", position: position)
        rooms.append(room)
        isDirty = true
        return room
    }

    func deleteRoom(_ room: DesignerRoom) {
        // Remove all exit references to this room
        for r in rooms {
            if r.exits.north == room.id { r.exits.north = 0 }
            if r.exits.south == room.id { r.exits.south = 0 }
            if r.exits.east  == room.id { r.exits.east  = 0 }
            if r.exits.west  == room.id { r.exits.west  = 0 }
            if r.exits.up    == room.id { r.exits.up    = 0 }
            if r.exits.down  == room.id { r.exits.down  = 0 }
        }
        // Move monsters and artifacts to limbo (room 0)
        for m in monsters where m.room == room.id { m.room = 0 }
        for a in artifacts where a.room == room.id { a.room = 0 }
        rooms.removeAll { $0.id == room.id }
        isDirty = true
    }

    func deleteMonster(_ monster: DesignerMonster) {
        monsters.removeAll { $0.id == monster.id }
        isDirty = true
    }

    func deleteArtifact(_ artifact: DesignerArtifact) {
        artifacts.removeAll { $0.id == artifact.id }
        isDirty = true
    }

    func findRoom(id: Int) -> DesignerRoom? {
        rooms.first { $0.id == id }
    }

    /// Set an exit, optionally auto-wiring the return direction.
    /// Never overwrites an existing connection in the destination room.
    func connectExit(from room: DesignerRoom, direction: String, to destID: Int) {
        let opposites = ["N":"S","S":"N","E":"W","W":"E","U":"D","D":"U"]
        room.exits.set(direction, to: destID)
        isDirty = true

        guard autoConnectExits,
              destID != 0,
              let opposite = opposites[direction],
              let destRoom = findRoom(id: destID),
              destRoom.exits.destination(for: opposite) == 0
        else { return }

        destRoom.exits.set(opposite, to: room.id)
    }

    // MARK: - Validation

    struct ValidationError: Identifiable {
        let id = UUID()
        let severity: Severity
        let message: String

        enum Severity { case warning, error }
    }

    func validate() -> [ValidationError] {
        var errors: [ValidationError] = []

        if name.trimmingCharacters(in: .whitespaces).isEmpty {
            errors.append(.init(severity: .error, message: "Adventure has no name."))
        }
        if author.trimmingCharacters(in: .whitespaces).isEmpty {
            errors.append(.init(severity: .warning, message: "Adventure has no author."))
        }
        if rooms.isEmpty {
            errors.append(.init(severity: .error, message: "Adventure has no rooms."))
        }
        if findRoom(id: startRoomID) == nil {
            errors.append(.init(severity: .error, message: "Start room \(startRoomID) does not exist."))
        }

        for room in rooms {
            if room.name.trimmingCharacters(in: .whitespaces).isEmpty {
                errors.append(.init(severity: .warning, message: "Room \(room.id) has no name."))
            }
            if room.description.trimmingCharacters(in: .whitespaces).isEmpty {
                errors.append(.init(severity: .warning, message: "Room \(room.id) \(room.name) has no description."))
            }
            // Check all exits point to real rooms
            for (dir, dest) in room.exits.all where dest != 0 {
                if findRoom(id: dest) == nil {
                    errors.append(.init(severity: .error, message: "Room \(room.id) \(room.name) exit \(dir) points to missing room \(dest)."))
                }
            }
        }

        for monster in monsters where monster.room != 0 {
            if findRoom(id: monster.room) == nil {
                errors.append(.init(severity: .error, message: "Monster \(monster.name) is in missing room \(monster.room)."))
            }
        }

        for artifact in artifacts where artifact.room != 0 {
            if findRoom(id: artifact.room) == nil {
                errors.append(.init(severity: .error, message: "Artifact \(artifact.name) is in missing room \(artifact.room)."))
            }
        }

        return errors
    }

    // MARK: - JSON Export (Eamon 2K26 format)

    func exportJSON() throws -> Data {
        let exportable = ExportableAdventure(from: self)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(exportable)
    }

    // MARK: - JSON Import

    static func load(from url: URL) throws -> AdventureDocument {
        let data = try Data(contentsOf: url)
        let decoded = try JSONDecoder().decode(ExportableAdventure.self, from: data)
        let doc = AdventureDocument()
        decoded.apply(to: doc)
        doc.fileURL = url
        doc.isDirty = false
        return doc
    }
}

// MARK: - Designer Room

@Observable
class DesignerRoom: Identifiable {
    let id: Int
    var name: String
    var description: String
    var environment: RoomEnvironment
    var exits: DesignerExits
    var canvasPosition: CGPoint  // Only in the designer, not exported

    init(id: Int, name: String, position: CGPoint) {
        self.id = id
        self.name = name
        self.description = ""
        self.environment = .dungeon
        self.exits = DesignerExits()
        self.canvasPosition = position
    }
}

// MARK: - Designer Exits

@Observable
class DesignerExits {
    var north: Int = 0
    var south: Int = 0
    var east:  Int = 0
    var west:  Int = 0
    var up:    Int = 0
    var down:  Int = 0

    var all: [(String, Int)] {
        [("N", north), ("S", south), ("E", east), ("W", west), ("U", up), ("D", down)]
    }

    var hasAny: Bool {
        north != 0 || south != 0 || east != 0 || west != 0 || up != 0 || down != 0
    }

    func destination(for direction: String) -> Int {
        switch direction {
        case "N": return north
        case "S": return south
        case "E": return east
        case "W": return west
        case "U": return up
        case "D": return down
        default:  return 0
        }
    }

    func set(_ direction: String, to roomID: Int) {
        switch direction {
        case "N": north = roomID
        case "S": south = roomID
        case "E": east  = roomID
        case "W": west  = roomID
        case "U": up    = roomID
        case "D": down  = roomID
        default: break
        }
    }

    var opposite: [String: String] {
        ["N":"S", "S":"N", "E":"W", "W":"E", "U":"D", "D":"U"]
    }
}

// MARK: - Room Environment

enum RoomEnvironment: String, CaseIterable, Codable {
    case dungeon, cave, forest, castle, tavern, ruins, sea, other

    var displayName: String { rawValue.capitalized }

    var color: Color {
        switch self {
        case .dungeon: return Color(red: 0.35, green: 0.35, blue: 0.45)
        case .cave:    return Color(red: 0.45, green: 0.35, blue: 0.25)
        case .forest:  return Color(red: 0.25, green: 0.45, blue: 0.25)
        case .castle:  return Color(red: 0.45, green: 0.40, blue: 0.30)
        case .tavern:  return Color(red: 0.50, green: 0.35, blue: 0.20)
        case .ruins:   return Color(red: 0.40, green: 0.38, blue: 0.32)
        case .sea:     return Color(red: 0.20, green: 0.40, blue: 0.55)
        case .other:   return Color(red: 0.40, green: 0.40, blue: 0.40)
        }
    }
}

// MARK: - Designer Monster

@Observable
class DesignerMonster: Identifiable {
    let id: Int
    var name: String
    var hardiness: Int
    var agility: Int
    var friendliness: Int   // 0=hostile, 1-50=neutral, 51-100=friendly
    var courage: Int
    var room: Int
    var gold: Int
    var weaponArtifact: Int
    var armor: Int
    var groupSize: Int
    var attackPercent: Int
    var dice: Int
    var sides: Int

    init(id: Int) {
        self.id = id
        self.name = "Monster \(id)"
        self.hardiness = 8
        self.agility = 10
        self.friendliness = 0
        self.courage = 75
        self.room = 0
        self.gold = 0
        self.weaponArtifact = 0
        self.armor = 0
        self.groupSize = 1
        self.attackPercent = 40
        self.dice = 1
        self.sides = 4
    }

    var isHostile: Bool  { friendliness == 0 }
    var isFriendly: Bool { friendliness > 50 }
}

// MARK: - Designer Artifact

@Observable
class DesignerArtifact: Identifiable {
    let id: Int
    var name: String
    var value: Int
    var type: ArtifactType
    var weight: Int
    var room: Int
    var odds: Int
    var weaponType: Int
    var dice: Int
    var sides: Int

    init(id: Int) {
        self.id = id
        self.name = "Artifact \(id)"
        self.value = 10
        self.type = .treasure
        self.weight = 5
        self.room = 0
        self.odds = 0
        self.weaponType = 0
        self.dice = 0
        self.sides = 0
    }

    var isWeapon: Bool { type == .weapon || type == .magic }
}

enum ArtifactType: String, CaseIterable, Codable {
    case treasure, item, weapon, magic

    var displayName: String { rawValue.capitalized }
}

// MARK: - Export / Import bridge (matches Eamon2K26 JSON format exactly)

struct ExportableAdventure: Codable {
    let id: String
    let name: String
    let author: String
    let version: String
    let startRoom: Int
    let exitRoom: Int
    let rooms: [ExportableRoom]
    let monsters: [ExportableMonster]
    let artifacts: [ExportableArtifact]

    init(from doc: AdventureDocument) {
        id        = doc.id
        name      = doc.name
        author    = doc.author
        version   = doc.version
        startRoom = doc.startRoomID
        exitRoom  = doc.exitRoomID
        rooms     = doc.rooms.map { ExportableRoom(from: $0) }
        monsters  = doc.monsters.map { ExportableMonster(from: $0) }
        artifacts = doc.artifacts.map { ExportableArtifact(from: $0) }
    }

    func apply(to doc: AdventureDocument) {
        doc.id          = id
        doc.name        = name
        doc.author      = author
        doc.version     = version
        doc.startRoomID = startRoom
        doc.exitRoomID  = exitRoom

        // First pass: create all rooms
        doc.rooms = rooms.map { r in
            let room = DesignerRoom(id: r.id, name: r.name, position: .zero)
            room.description = r.description
            room.environment = RoomEnvironment(rawValue: r.environment ?? "dungeon") ?? .dungeon
            room.exits.north = r.exits.north
            room.exits.south = r.exits.south
            room.exits.east  = r.exits.east
            room.exits.west  = r.exits.west
            room.exits.up    = r.exits.up
            room.exits.down  = r.exits.down
            return room
        }

        // Second pass: auto-layout by walking the exit graph from start room
        // Each direction moves one grid cell (160×120 points)
        let cellW: Double = 180
        let cellH: Double = 140
        let origin = CGPoint(x: 300, y: 300)

        let directionOffset: [String: CGPoint] = [
            "N": CGPoint(x: 0,      y: -cellH),
            "S": CGPoint(x: 0,      y:  cellH),
            "E": CGPoint(x:  cellW, y: 0),
            "W": CGPoint(x: -cellW, y: 0),
            "U": CGPoint(x:  cellW, y: -cellH),
            "D": CGPoint(x: -cellW, y:  cellH),
        ]

        var placed: [Int: CGPoint] = [:]   // roomID → canvas position
        var queue: [Int] = []

        // Start from startRoom, fall back to first room
        let startID = startRoom != 0 ? startRoom : (rooms.first?.id ?? 1)
        placed[startID] = origin
        queue.append(startID)

        while !queue.isEmpty {
            let currentID = queue.removeFirst()
            guard let currentPos = placed[currentID],
                  let currentRoom = doc.rooms.first(where: { $0.id == currentID })
            else { continue }

            for (dir, offset) in directionOffset {
                let destID = currentRoom.exits.destination(for: dir)
                guard destID != 0 && placed[destID] == nil else { continue }

                var candidatePos = CGPoint(
                    x: currentPos.x + offset.x,
                    y: currentPos.y + offset.y
                )

                // Nudge if position is already occupied
                while placed.values.contains(where: {
                    abs($0.x - candidatePos.x) < cellW * 0.5 &&
                    abs($0.y - candidatePos.y) < cellH * 0.5
                }) {
                    candidatePos.x += cellW * 0.5
                }

                placed[destID] = candidatePos
                queue.append(destID)
            }
        }

        // Any rooms not reachable from start get placed in a row below
        var orphanX: Double = origin.x
        let orphanY: Double = origin.y + cellH * Double(
            (placed.values.map { $0.y }.max().map { Int(($0 - origin.y) / cellH) + 2 } ?? 2)
        )

        for room in doc.rooms where placed[room.id] == nil {
            placed[room.id] = CGPoint(x: orphanX, y: orphanY)
            orphanX += cellW
        }

        // Apply positions
        for room in doc.rooms {
            room.canvasPosition = placed[room.id] ?? origin
        }

        doc.monsters = monsters.map { m in
            let monster = DesignerMonster(id: m.id)
            monster.name          = m.name
            monster.hardiness     = m.hardiness
            monster.agility       = m.agility
            monster.friendliness  = m.friendliness
            monster.courage       = m.courage
            monster.room          = m.room
            monster.gold          = m.gold
            monster.weaponArtifact = m.weaponArtifact
            monster.armor         = m.armor
            monster.groupSize     = m.groupSize
            monster.attackPercent = m.attackPercent
            monster.dice          = m.dice
            monster.sides         = m.sides
            return monster
        }

        doc.artifacts = artifacts.map { a in
            let artifact = DesignerArtifact(id: a.id)
            artifact.name       = a.name
            artifact.value      = a.value
            artifact.type       = ArtifactType(rawValue: a.type) ?? .treasure
            artifact.weight     = a.weight
            artifact.room       = a.room
            artifact.odds       = a.odds
            artifact.weaponType = a.weaponType
            artifact.dice       = a.dice
            artifact.sides      = a.sides
            return artifact
        }
    }
}

struct ExportableRoom: Codable {
    let id: Int
    let name: String
    let description: String
    let environment: String?
    let exits: ExportableExits

    init(from room: DesignerRoom) {
        id          = room.id
        name        = room.name
        description = room.description
        environment = room.environment.rawValue
        exits       = ExportableExits(from: room.exits)
    }
}

struct ExportableExits: Codable {
    let north, south, east, west, up, down: Int

    init(from exits: DesignerExits) {
        north = exits.north
        south = exits.south
        east  = exits.east
        west  = exits.west
        up    = exits.up
        down  = exits.down
    }
}

struct ExportableMonster: Codable {
    let id: Int
    let name: String
    let hardiness, agility, friendliness, courage: Int
    let room, gold, weaponArtifact, armor: Int
    let groupSize, attackPercent, dice, sides: Int

    init(from m: DesignerMonster) {
        id            = m.id
        name          = m.name
        hardiness     = m.hardiness
        agility       = m.agility
        friendliness  = m.friendliness
        courage       = m.courage
        room          = m.room
        gold          = m.gold
        weaponArtifact = m.weaponArtifact
        armor         = m.armor
        groupSize     = m.groupSize
        attackPercent = m.attackPercent
        dice          = m.dice
        sides         = m.sides
    }
}

struct ExportableArtifact: Codable {
    let id: Int
    let name: String
    let value: Int
    let type: String
    let weight, room, odds, weaponType, dice, sides: Int

    init(from a: DesignerArtifact) {
        id         = a.id
        name       = a.name
        value      = a.value
        type       = a.type.rawValue
        weight     = a.weight
        room       = a.room
        odds       = a.odds
        weaponType = a.weaponType
        dice       = a.dice
        sides      = a.sides
    }
}
