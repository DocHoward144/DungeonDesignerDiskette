//
//  LibraryMonster.swift
//  DungeonDesignerDiskette
//
//  Created by Marv Howard on 4/3/26.
//
//
//  Persistent monster library — a bestiary of reusable creatures
//  that designers can instantiate into any adventure.
//  Inspired by the Monster Manual's categorization system.

import SwiftUI
import SwiftData

// MARK: - Monster Category

enum MonsterCategory: String, CaseIterable, Codable {
    case animal       = "Animal"
    case humanoid     = "Humanoid"
    case undead       = "Undead"
    case magicalBeast = "Magical Beast"
    case giant        = "Giant"
    case demon        = "Demon/Devil"
    case construct    = "Construct"
    case npc          = "NPC/Friendly"
    case other        = "Other"

    var icon: String {
        switch self {
        case .animal:       return "pawprint"
        case .humanoid:     return "person"
        case .undead:       return "moon.stars"
        case .magicalBeast: return "sparkles"
        case .giant:        return "arrow.up.circle"
        case .demon:        return "flame"
        case .construct:    return "gearshape"
        case .npc:          return "heart"
        case .other:        return "questionmark.circle"
        }
    }

    var color: Color {
        switch self {
        case .animal:       return .brown
        case .humanoid:     return .blue
        case .undead:       return .purple
        case .magicalBeast: return .teal
        case .giant:        return .orange
        case .demon:        return .red
        case .construct:    return .gray
        case .npc:          return .green
        case .other:        return .secondary
        }
    }
}

// MARK: - Library Monster

@Model
class LibraryMonster {
    var name: String
    var category: MonsterCategory
    var hardiness: Int
    var agility: Int
    var friendliness: Int
    var courage: Int
    var gold: Int
    var weaponArtifact: Int
    var armor: Int
    var groupSize: Int
    var attackPercent: Int
    var dice: Int
    var sides: Int
    var sourceAdventure: String   // Where it came from e.g. "The Beginners Cave"
    var notes: String

    init(
        name: String,
        category: MonsterCategory = .other,
        hardiness: Int = 8,
        agility: Int = 10,
        friendliness: Int = 0,
        courage: Int = 75,
        gold: Int = 0,
        weaponArtifact: Int = 0,
        armor: Int = 0,
        groupSize: Int = 1,
        attackPercent: Int = 40,
        dice: Int = 1,
        sides: Int = 4,
        sourceAdventure: String = "",
        notes: String = ""
    ) {
        self.name            = name
        self.category        = category
        self.hardiness       = hardiness
        self.agility         = agility
        self.friendliness    = friendliness
        self.courage         = courage
        self.gold            = gold
        self.weaponArtifact  = weaponArtifact
        self.armor           = armor
        self.groupSize       = groupSize
        self.attackPercent   = attackPercent
        self.dice            = dice
        self.sides           = sides
        self.sourceAdventure = sourceAdventure
        self.notes           = notes
    }

    /// Create a DesignerMonster copy for use in an adventure
    func instantiate(id: Int) -> DesignerMonster {
        let m = DesignerMonster(id: id)
        m.name          = name
        m.hardiness     = hardiness
        m.agility       = agility
        m.friendliness  = friendliness
        m.courage       = courage
        m.gold          = gold
        m.weaponArtifact = weaponArtifact
        m.armor         = armor
        m.groupSize     = groupSize
        m.attackPercent = attackPercent
        m.dice          = dice
        m.sides         = sides
        m.room          = 0   // Unplaced — designer assigns a room
        return m
    }

    /// Best-guess category from monster stats and name
    static func inferCategory(name: String, friendliness: Int) -> MonsterCategory {
        let lower = name.lowercased()

        if friendliness > 50 { return .npc }

        let animalKeywords = ["rat", "bat", "wolf", "bear", "snake", "spider",
                               "ape", "gorilla", "lion", "tiger", "dog", "cat",
                               "bird", "hawk", "eagle", "fish", "shark"]
        if animalKeywords.contains(where: { lower.contains($0) }) { return .animal }

        let undeadKeywords = ["skeleton", "zombie", "ghost", "wraith", "vampire",
                               "lich", "specter", "spectre", "ghoul", "undead"]
        if undeadKeywords.contains(where: { lower.contains($0) }) { return .undead }

        let giantKeywords = ["giant", "ogre", "troll", "titan", "cyclops"]
        if giantKeywords.contains(where: { lower.contains($0) }) { return .giant }

        let demonKeywords = ["demon", "devil", "daemon", "fiend", "imp",
                              "balrog", "succubus", "incubus"]
        if demonKeywords.contains(where: { lower.contains($0) }) { return .demon }

        let magicalKeywords = ["dragon", "mimic", "golem", "elemental", "fairy",
                                "wizard", "mage", "sorcerer", "witch", "troll",
                                "unicorn", "phoenix", "griffon", "hydra"]
        if magicalKeywords.contains(where: { lower.contains($0) }) { return .magicalBeast }

        let constructKeywords = ["golem", "construct", "automaton", "robot", "statue"]
        if constructKeywords.contains(where: { lower.contains($0) }) { return .construct }

        let humanoidKeywords = ["man", "woman", "person", "human", "elf", "dwarf",
                                 "hobbit", "halfling", "orc", "goblin", "gnome",
                                 "guard", "soldier", "warrior", "knight", "pirate",
                                 "thief", "bandit", "hermit", "priest", "monk"]
        if humanoidKeywords.contains(where: { lower.contains($0) }) { return .humanoid }

        return .other
    }
}
