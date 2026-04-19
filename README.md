# Dungeon Designer Diskette

An iPadOS adventure-authoring tool for the **Eamon2K26** runtime — a modern SwiftUI reimagining of the spirit of the original Eamon adventure system that shipped on Apple II floppies back in 1980.

"Diskette" is a knowing wink. There is no diskette.

## What it does

Dungeon Designer Diskette (a.k.a. **3D**) is a three-column iPad app for laying out text adventures: rooms, monsters, artifacts, exits, and the connections between them. You draw the map on a canvas, edit entity properties in an inspector, validate the whole thing, and ship it to the companion **Eamon2K26** player app for play.

- **Canvas** — spatial room layout with visual exit connections, auto-wired return paths, and per-room environment styling (dungeon, forest, town, etc.).
- **Sidebar** — tool palette plus a flat list of every room, monster, and artifact in the adventure, alongside a reusable library of monsters and artifacts backed by SwiftData.
- **Inspector** — context-sensitive editing for whichever entity you've selected.
- **Validation** — a sweep that flags structural problems (unreachable rooms, dangling exits, missing start room, and the rest) before you ship.
- **Send to Eamon** — exports the adventure as JSON into a shared App Group container (`group.com.howardkeep.eamon`) that Eamon2K26 reads from directly. Also supports plain file import/export for sharing adventures between users.

The document format is JSON, versioned, and the designer's mutable `@Observable` model is deliberately kept separate from Eamon2K26's immutable runtime model. The designer needs edit history and canvas positions; the runtime doesn't.

## Requirements

- **iPadOS 26.2** or later (the app uses iPadOS 26 menu bar APIs via `.commands()`)
- Xcode 26 or later
- Swift 5
- iPad only (not built for iPhone)

To actually send adventures to Eamon, you'll also need the Eamon2K26 app installed and sharing the same App Group identifier.

## Building

```bash
git clone https://github.com/<your-username>/DungeonDesignerDiskette.git
cd DungeonDesignerDiskette
open DungeonDesignerDiskette.xcodeproj
```

Then build and run to an iPad simulator or device running iPadOS 26.2+.

If you're not the original author, you'll want to change the bundle identifier (`com.howardkeep.DungeonDesignerDiskette`) and the App Group (`group.com.howardkeep.eamon`) in the project settings to match your own team — and match whatever identifier Eamon2K26 is using on your side.

## Project layout

```
DungeonDesignerDiskette/
├── DungeonDesignerDisketteApp.swift   App entry point, menu bar, file import/export, Send to Eamon
├── ContentView.swift                  Three-column NavigationSplitView shell
├── SidebarView.swift                  Tool palette + entity list + library
├── CanvasView.swift                   Room layout canvas with drag, connect, select
├── InspectorView.swift                Property editor for selected entity
├── AdventureDocument.swift            Mutable @Observable adventure model + JSON import/export + validation
├── ArtifactCategory.swift             Artifact taxonomy (weapon, container, treasure, etc.)
├── LibraryMonster.swift               SwiftData-backed reusable monster/artifact library
├── ValidationSheet.swift              Sheet that surfaces validation errors
└── Assets.xcassets/                   App icon, accent color
```

## License

MIT — see [LICENSE](LICENSE).

## Credits

Built by Marv Howard. Owes everything to Donald Brown, who wrote the original Eamon on an Apple II in 1979 and then gave it away so anyone could write their own adventures. This is that, on an iPad, forty-something years later.
