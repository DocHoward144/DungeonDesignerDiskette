//
//  ArtifactCategory.swift
//  DungeonDesignerDiskette
//
//  Created by Marv Howard on 4/5/26.
//


//
//  LibraryArtifact.swift
//  DungeonDesignerDiskette
//
//  Persistent artifact library — a catalog of reusable items
//  that designers can instantiate into any adventure.

import SwiftUI
import SwiftData

// MARK: - Artifact Category

enum ArtifactCategory: String, CaseIterable, Codable {
    case weapon      = "Weapon"
    case magicWeapon = "Magic Weapon"
    case treasure    = "Treasure"
    case potion      = "Potion"
    case edible      = "Edible"
    case container   = "Container"
    case light       = "Light Source"
    case keyTool     = "Key/Tool"
    case readable    = "Readable"
    case item        = "Item"

    var icon: String {
        switch self {
        case .weapon:      return "shield"
        case .magicWeapon: return "sparkles"
        case .treasure:    return "crown"
        case .potion:      return "drop"
        case .edible:      return "fork.knife"
        case .container:   return "archivebox"
        case .light:       return "flame"
        case .keyTool:     return "key"
        case .readable:    return "book"
        case .item:        return "cube"
        }
    }

    var color: Color {
        switch self {
        case .weapon:      return .red
        case .magicWeapon: return .purple
        case .treasure:    return .yellow
        case .potion:      return .teal
        case .edible:      return .green
        case .container:   return .brown
        case .light:       return .orange
        case .keyTool:     return .gray
        case .readable:    return .blue
        case .item:        return .secondary
        }
    }
}

// MARK: - Library Artifact

@Model
class LibraryArtifact {
    var name: String
    var category: ArtifactCategory
    var value: Int
    var weight: Int
    var artifactType: String      // Maps to ArtifactType enum in DesignerArtifact
    var odds: Int
    var weaponType: Int
    var dice: Int
    var sides: Int
    var sourceAdventure: String
    var notes: String

    init(
        name: String,
        category: ArtifactCategory = .item,
        value: Int = 10,
        weight: Int = 5,
        artifactType: String = "item",
        odds: Int = 0,
        weaponType: Int = 0,
        dice: Int = 0,
        sides: Int = 0,
        sourceAdventure: String = "",
        notes: String = ""
    ) {
        self.name           = name
        self.category       = category
        self.value          = value
        self.weight         = weight
        self.artifactType   = artifactType
        self.odds           = odds
        self.weaponType     = weaponType
        self.dice           = dice
        self.sides          = sides
        self.sourceAdventure = sourceAdventure
        self.notes          = notes
    }

    /// Create a DesignerArtifact copy for use in an adventure
    func instantiate(id: Int) -> DesignerArtifact {
        let a = DesignerArtifact(id: id)
        a.name       = name
        a.value      = value
        a.weight     = weight
        a.type       = ArtifactType(rawValue: artifactType) ?? .item
        a.odds       = odds
        a.weaponType = weaponType
        a.dice       = dice
        a.sides      = sides
        a.room       = 0
        return a
    }

    /// Best-guess category from artifact name and type
    static func inferCategory(name: String, type: String) -> ArtifactCategory {
        let lower = name.lowercased()

        if type == "magic"   { return .magicWeapon }
        if type == "weapon"  { return .weapon }
        if type == "treasure" {
            let treasureKeywords = ["gold", "silver", "gem", "jewel", "diamond",
                                    "ruby", "emerald", "sapphire", "coin", "ring",
                                    "necklace", "bracelet", "crown", "goblet", "chalice"]
            if treasureKeywords.contains(where: { lower.contains($0) }) { return .treasure }
        }

        let potionKeywords = ["potion", "elixir", "draught", "draft", "vial",
                               "flask", "tonic", "brew", "philter"]
        if potionKeywords.contains(where: { lower.contains($0) }) { return .potion }

        let edibleKeywords = ["apple", "bread", "food", "fruit", "meat", "fish",
                               "mushroom", "berry", "cake", "pie", "drink", "wine",
                               "ale", "beer", "mead", "water", "cheese", "herb",
                               "ration", "meal", "feast", "candy", "sweet", "biscuit",
                               "bottle"]
        if edibleKeywords.contains(where: { lower.contains($0) }) { return .edible }

        let containerKeywords = ["chest", "box", "bag", "sack", "pouch", "crate",
                                  "barrel", "jar", "pot", "urn", "coffer", "trunk"]
        if containerKeywords.contains(where: { lower.contains($0) }) { return .container }

        let lightKeywords = ["torch", "lantern", "candle", "lamp", "light", "fire",
                              "flame", "brazier", "glow"]
        if lightKeywords.contains(where: { lower.contains($0) }) { return .light }

        let keyKeywords = ["key", "lockpick", "pick", "rope", "hook", "grapple",
                            "tool", "lever", "crowbar", "chisel", "hammer"]
        if keyKeywords.contains(where: { lower.contains($0) }) { return .keyTool }

        let readableKeywords = ["book", "scroll", "map", "letter", "note", "tome",
                                 "journal", "diary", "manuscript", "parchment", "tablet",
                                 "inscription", "rune", "sign"]
        if readableKeywords.contains(where: { lower.contains($0) }) { return .readable }

        let weaponKeywords = ["sword", "axe", "mace", "bow", "dagger", "knife",
                               "spear", "lance", "staff", "wand", "club", "flail",
                               "halberd", "blade", "arrow", "bolt", "hammer", "shield"]
        if weaponKeywords.contains(where: { lower.contains($0) }) { return .weapon }

        let treasureKeywords = ["gold", "silver", "gem", "jewel", "diamond",
                                 "ruby", "emerald", "sapphire", "coin", "ring",
                                 "necklace", "bracelet", "crown", "goblet", "chalice",
                                 "treasure", "hoard", "loot", "riches", "pearl",
                                 "spice", "silk", "ivory", "idol"]
        if treasureKeywords.contains(where: { lower.contains($0) }) { return .treasure }

        return .item
    }
}