//
//  CanvasView.swift
//  DungeonDesignerDiskette
//
//  The map editor canvas. Rooms are draggable nodes, passages are
//  directional arrows between them. Tap to select, drag to move,
//  passage tool to connect two rooms.

import SwiftUI

struct CanvasView: View {
    @Bindable var document: AdventureDocument
    @Binding var selectedTool: DesignerTool
    let selectedEnvironment: RoomEnvironment
    @Binding var selectedRoom: DesignerRoom?
    @Binding var selectedMonster: DesignerMonster?
    @Binding var selectedArtifact: DesignerArtifact?

    // Canvas pan offset
    @State private var canvasOffset: CGSize = .zero
    @State private var dragStartOffset: CGSize = .zero
    @State private var canvasSize: CGSize = .zero

    // Passage drawing state
    @State private var passageSourceRoom: DesignerRoom? = nil
    @State private var passageDragLocation: CGPoint? = nil

    // Room being dragged
    @State private var draggingRoom: DesignerRoom? = nil

    let roomSize = CGSize(width: 140, height: 64)
    let gridSize: CGFloat = 40

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Dot grid background
                Canvas { context, size in
                    let spacing: CGFloat = gridSize
                    let offsetX = canvasOffset.width.truncatingRemainder(dividingBy: spacing)
                    let offsetY = canvasOffset.height.truncatingRemainder(dividingBy: spacing)
                    var x = offsetX
                    while x < size.width {
                        var y = offsetY
                        while y < size.height {
                            context.fill(Path(ellipseIn: CGRect(x: x-1, y: y-1, width: 2, height: 2)),
                                        with: .color(.secondary.opacity(0.25)))
                            y += spacing
                        }
                        x += spacing
                    }
                }
                .ignoresSafeArea()

                // Passages layer (drawn below rooms)
                Canvas { context, size in
                    drawPassages(context: context)
                }
                .allowsHitTesting(false)

                // Passage being drawn (rubber-band line)
                if let source = passageSourceRoom,
                   let dragLoc = passageDragLocation {
                    let start = roomCenter(source)
                    Path { path in
                        path.move(to: start)
                        path.addLine(to: dragLoc)
                    }
                    .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                    .allowsHitTesting(false)
                }

                // Room nodes
                ForEach(document.rooms) { room in
                    RoomNodeView(
                        room: room,
                        document: document,
                        isSelected: selectedRoom?.id == room.id,
                        isStart: room.id == document.startRoomID,
                        isExit: room.id == document.exitRoomID,
                        roomSize: roomSize
                    )
                    .position(roomCenter(room))
                    .gesture(roomGesture(for: room, in: geo))
                }
            }
            .contentShape(Rectangle())
            .gesture(canvasGesture(in: geo))
            .onAppear { canvasSize = geo.size }
            .onChange(of: geo.size) { _, newSize in canvasSize = newSize }
        }
        .background(Color(UIColor.systemBackground))
        .navigationTitle("")
        .onChange(of: selectedRoom?.id) { _, _ in
            centerOnSelectedRoom()
        }
    }

    private func centerOnSelectedRoom() {
        guard let room = selectedRoom else { return }
        let targetOffset = CGSize(
            width:  canvasSize.width  / 2 - room.canvasPosition.x,
            height: canvasSize.height / 2 - room.canvasPosition.y
        )
        withAnimation(.easeInOut(duration: 0.4)) {
            canvasOffset = targetOffset
            dragStartOffset = targetOffset
        }
    }

    // MARK: - Room center in canvas coordinates

    func roomCenter(_ room: DesignerRoom) -> CGPoint {
        CGPoint(
            x: room.canvasPosition.x + canvasOffset.width,
            y: room.canvasPosition.y + canvasOffset.height
        )
    }

    // MARK: - Draw passages

    func drawPassages(context: GraphicsContext) {
        for room in document.rooms {
            let from = roomCenter(room)
            for (dir, destID) in room.exits.all where destID != 0 {
                guard let dest = document.findRoom(id: destID) else { continue }
                let to = roomCenter(dest)

                let dx = to.x - from.x
                let dy = to.y - from.y
                let len = sqrt(dx*dx + dy*dy)
                guard len > 4 else { continue }
                let nx = dx/len
                let ny = dy/len

                // Start and end at room edges
                let startX = from.x + nx * roomSize.width/2
                let startY = from.y + ny * roomSize.height/2
                let endX   = to.x - nx * roomSize.width/2
                let endY   = to.y - ny * roomSize.height/2

                let clippedLen = sqrt(pow(endX-startX,2) + pow(endY-startY,2))
                guard clippedLen > 16 else { continue }

                let isVertical = dir == "U" || dir == "D"
                let isSelected = selectedRoom?.id == room.id || selectedRoom?.id == dest.id
                let lineColor: Color = isSelected ? .accentColor
                    : isVertical ? Color(.systemOrange).opacity(0.7)
                    : .secondary.opacity(0.6)

                // Line — dashed for U/D passages
                var path = Path()
                path.move(to: CGPoint(x: startX, y: startY))
                path.addLine(to: CGPoint(x: endX, y: endY))
                context.stroke(path, with: .color(lineColor),
                               style: StrokeStyle(
                                lineWidth: isSelected ? 2 : 1.5,
                                dash: isVertical ? [6, 4] : []
                               ))

                // Arrowhead — scale to line length, min 8 max 12
                let arrowLen: CGFloat = min(12, max(8, clippedLen * 0.15))
                let arrowAngle: CGFloat = 0.45
                let ax1 = endX - arrowLen * (nx * cos(arrowAngle) - ny * sin(arrowAngle))
                let ay1 = endY - arrowLen * (ny * cos(arrowAngle) + nx * sin(arrowAngle))
                let ax2 = endX - arrowLen * (nx * cos(-arrowAngle) - ny * sin(-arrowAngle))
                let ay2 = endY - arrowLen * (ny * cos(-arrowAngle) + nx * sin(-arrowAngle))

                var arrow = Path()
                arrow.move(to: CGPoint(x: endX, y: endY))
                arrow.addLine(to: CGPoint(x: ax1, y: ay1))
                arrow.addLine(to: CGPoint(x: ax2, y: ay2))
                arrow.closeSubpath()
                context.fill(arrow, with: .color(lineColor))

                // Direction label on non-cardinal (U/D) passages
                if dir == "U" || dir == "D" {
                    let midX = (startX + endX) / 2
                    let midY = (startY + endY) / 2
                    let label = dir == "U" ? "↑" : "↓"
                    context.draw(
                        Text(label)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(lineColor),
                        at: CGPoint(x: midX + 8, y: midY)
                    )
                }
            }
        }
    }

    // MARK: - Room gesture

    func roomGesture(for room: DesignerRoom, in geo: GeometryProxy) -> some Gesture {
        SimultaneousGesture(
            TapGesture().onEnded {
                handleRoomTap(room)
            },
            DragGesture(minimumDistance: 4)
                .onChanged { value in
                    if selectedTool == .select {
                        draggingRoom = room
                        let snappedX = round((value.location.x - canvasOffset.width) / gridSize) * gridSize
                        let snappedY = round((value.location.y - canvasOffset.height) / gridSize) * gridSize
                        room.canvasPosition = CGPoint(x: snappedX, y: snappedY)
                        document.isDirty = true
                    }
                }
                .onEnded { _ in
                    draggingRoom = nil
                }
        )
    }

    // MARK: - Canvas gesture (pan + tap to place)

    func canvasGesture(in geo: GeometryProxy) -> some Gesture {
        SimultaneousGesture(
            TapGesture().onEnded { },
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    if selectedTool == .select && draggingRoom == nil {
                        canvasOffset = CGSize(
                            width: dragStartOffset.width + value.translation.width,
                            height: dragStartOffset.height + value.translation.height
                        )
                    }
                    if selectedTool == .passage && passageSourceRoom != nil {
                        passageDragLocation = value.location
                    }
                }
                .onEnded { value in
                    dragStartOffset = canvasOffset

                    if selectedTool == .room {
                        // Snap to grid
                        let rawX = value.location.x - canvasOffset.width
                        let rawY = value.location.y - canvasOffset.height
                        let snappedX = round(rawX / gridSize) * gridSize
                        let snappedY = round(rawY / gridSize) * gridSize
                        let room = document.addRoom(at: CGPoint(x: snappedX, y: snappedY))
                        room.environment = selectedEnvironment
                        selectedRoom = room
                        selectedMonster = nil
                        selectedArtifact = nil
                    }

                    // Cancel passage if tapped canvas (not a room)
                    if selectedTool == .passage {
                        passageSourceRoom = nil
                        passageDragLocation = nil
                    }
                }
        )
    }

    // MARK: - Room tap handler

    func handleRoomTap(_ room: DesignerRoom) {
        switch selectedTool {
        case .select:
            selectedRoom = room
            selectedMonster = nil
            selectedArtifact = nil

        case .room:
            // Tapping an existing room in room mode selects it
            selectedRoom = room
            selectedTool = .select

        case .passage:
            if let source = passageSourceRoom {
                if source.id != room.id {
                    // Connect: ask which direction via a simple heuristic
                    connectRooms(from: source, to: room)
                }
                passageSourceRoom = nil
                passageDragLocation = nil
            } else {
                passageSourceRoom = room
            }

        case .erase:
            document.deleteRoom(room)
            if selectedRoom?.id == room.id { selectedRoom = nil }
        }
    }

    // MARK: - Auto-connect rooms by cardinal direction

    func connectRooms(from source: DesignerRoom, to dest: DesignerRoom) {
        let dx = dest.canvasPosition.x - source.canvasPosition.x
        let dy = dest.canvasPosition.y - source.canvasPosition.y

        let dir: String
        if abs(dx) > abs(dy) {
            dir = dx > 0 ? "E" : "W"
        } else {
            dir = dy > 0 ? "S" : "N"
        }

        document.connectExit(from: source, direction: dir, to: dest.id)
    }
}

// MARK: - Room Node View

struct RoomNodeView: View {
    @Bindable var room: DesignerRoom
    let document: AdventureDocument
    let isSelected: Bool
    let isStart: Bool
    let isExit: Bool
    let roomSize: CGSize

    var monstersHere: [DesignerMonster] {
        document.monsters.filter { $0.room == room.id }
    }

    var artifactsHere: [DesignerArtifact] {
        document.artifacts.filter { $0.room == room.id }
    }

    var body: some View {
        ZStack(alignment: .topLeading) {

            // Node background
            RoundedRectangle(cornerRadius: 10)
                .fill(isExit
                    ? Color.secondary.opacity(0.12)
                    : Color(UIColor.systemBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(
                            isSelected ? Color.accentColor : room.environment.color.opacity(0.6),
                            lineWidth: isSelected ? 2 : 1,
                            antialiased: true
                        )
                )

            // Header band
            VStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 10)
                    .fill(room.environment.color.opacity(isExit ? 0.4 : 0.8))
                    .frame(height: 22)
                    .clipShape(
                        .rect(topLeadingRadius: 10, topTrailingRadius: 10)
                    )
                Spacer()
            }

            // Content
            VStack(alignment: .leading, spacing: 2) {
                // Room name in header
                HStack {
                    Text("\(room.id)")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.7))
                    Text(room.name)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Spacer()
                    // Badges
                    if isStart {
                        Image(systemName: "flag.fill")
                            .font(.system(size: 9))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    if isExit {
                        Image(systemName: "door.right.hand.open")
                            .font(.system(size: 9))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                }
                .padding(.horizontal, 8)
                .frame(height: 22)

                // Exit summary
                HStack(spacing: 4) {
                    ForEach(["N","S","E","W","U","D"], id: \.self) { dir in
                        let dest = room.exits.destination(for: dir)
                        Text(dir)
                            .font(.system(size: 8, design: .monospaced))
                            .foregroundStyle(dest != 0 ? .primary : .quaternary)
                    }
                    Spacer()

                    // Monster / artifact badges
                    if !monstersHere.isEmpty {
                        HStack(spacing: 2) {
                            Circle().fill(Color.red).frame(width: 6, height: 6)
                            Text("\(monstersHere.count)")
                                .font(.system(size: 8))
                                .foregroundStyle(.red)
                        }
                    }
                    if !artifactsHere.isEmpty {
                        HStack(spacing: 2) {
                            Circle().fill(Color.green).frame(width: 6, height: 6)
                            Text("\(artifactsHere.count)")
                                .font(.system(size: 8))
                                .foregroundStyle(.green)
                        }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.top, 4)

                // Environment label
                Text(room.environment.displayName)
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
            }
        }
        .frame(width: roomSize.width, height: roomSize.height)
        .shadow(color: isSelected ? Color.accentColor.opacity(0.3) : .clear, radius: 6)
    }
}
