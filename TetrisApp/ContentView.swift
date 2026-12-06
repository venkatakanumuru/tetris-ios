// ContentView.swift — full-screen Tetris UI, ported from the Space "tetris-game".
// Layout: board fills the width with orange side borders, bottom control bar
// fills the remaining bottom space. Top row: Left / Down / Right.
// Bottom row: Menu (dark) / Pause (text only, no icon) / Rotate / Drop.
// Orange buttons on black. No scrolling, no swipe on the board.

import SwiftUI

struct ContentView: View {
    @StateObject private var game = TetrisGame()
    @State private var showMenu = false
    @State private var wasPlayingWhenMenuOpened = false
    @Environment(\.colorScheme) private var colorScheme

    private let accent = Color(red: 0.89, green: 0.34, blue: 0.18) // #e4572e
    private let accentLight = Color(red: 1.00, green: 0.42, blue: 0.24) // #ff6a3d

    var body: some View {
        GeometryReader { geo in
            let boardArea = CGSize(width: geo.size.width,
                                   height: geo.size.height - bottomBarHeight(geo: geo))
            let cell = boardArea.height / CGFloat(TetrisGame.rows)
            let cols = max(10, min(24, Int(boardArea.width / cell)))
            let boardWidth = CGFloat(cols) * cell
            let boardHeight = CGFloat(TetrisGame.rows) * cell

            VStack(spacing: 0) {
                // MARK: Board — orange frame fills the full width; the board
                // itself is centred inside it, square tiles, all 20 rows visible.
                ZStack {
                    accent // orange side borders (and any leftover strip)
                    BoardView(game: game, cell: cell, cols: cols)
                        .frame(width: boardWidth, height: boardHeight)
                }
                .frame(width: geo.size.width, height: boardArea.height)
                .onAppear { game.adaptColumns(boardWidth: boardArea.width, boardHeight: boardArea.height) }
                .onChange(of: geo.size) { _ in
                    game.adaptColumns(boardWidth: boardArea.width, boardHeight: boardArea.height)
                }

                // MARK: Bottom controls — fills the remaining bottom space.
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        controlButton("←", label: "LEFT", repeatable: true) { game.moveLeft() }
                        controlButton("↓", label: "DOWN", repeatable: true) { game.moveDown() }
                        controlButton("→", label: "RIGHT", repeatable: true) { game.moveRight() }
                    }
                    HStack(spacing: 8) {
                        Button { openMenu() } label: {
                            VStack(spacing: 2) {
                                Text("☰").font(.headline)
                                Text("MENU").font(.caption2).fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(Color(white: 0.16))
                            .foregroundColor(.white)
                            .cornerRadius(12)
                        }
                        Button { game.togglePause() } label: {
                            Text(game.state == .paused ? "RESUME" : "PAUSE")
                                .font(.caption).fontWeight(.semibold)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background(accent)
                                .foregroundColor(.white)
                                .cornerRadius(12)
                        }
                        controlButton("⟳", label: "ROTATE") { game.rotate() }
                        controlButton("↓", label: "DROP", wide: true) { game.hardDrop() }
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black)
            }
            .background(Color.black)
            .ignoresSafeArea()
            .overlay { stateOverlay }
            .sheet(isPresented: $showMenu, onDismiss: dismissMenu) {
                MenuView(game: game)
            }
        }
    }

    private func bottomBarHeight(geo: GeometryProxy) -> CGFloat {
        // Two control rows + padding; the bar stretches to fill the rest.
        max(170, geo.size.height * 0.22)
    }

    private func openMenu() {
        wasPlayingWhenMenuOpened = (game.state == .playing)
        if wasPlayingWhenMenuOpened { game.pause() }
        showMenu = true
    }

    private func dismissMenu() {
        // Dismiss resumes the game — no Pause button inside the Menu.
        if wasPlayingWhenMenuOpened { game.resume() }
        wasPlayingWhenMenuOpened = false
    }

    private func controlButton(_ symbol: String, label: String, wide: Bool = false,
                               repeatable: Bool = false,
                               action: @escaping () -> Void) -> some View {
        Group {
            if repeatable {
                Button(action: action) {
                    controlLabel(symbol, label: label, wide: wide)
                }
                .buttonStyle(HoldRepeatButtonStyle(action: action))
            } else {
                Button(action: action) {
                    controlLabel(symbol, label: label, wide: wide)
                }
            }
        }
    }

    private func controlLabel(_ symbol: String, label: String, wide: Bool) -> some View {
        VStack(spacing: 2) {
            Text(symbol).font(.title3)
            Text(label).font(.caption2).fontWeight(.semibold)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(wide ? accentLight : accent)
        .foregroundColor(.white)
        .cornerRadius(12)
    }

    @ViewBuilder
    private var stateOverlay: some View {
        switch game.state {
        case .ready:
            VStack(spacing: 16) {
                Text("Ready?")
                    .font(.largeTitle).fontWeight(.bold).foregroundColor(.white)
                Text("Stack the falling blocks and clear full lines. Clear 10 lines to level up — and speed up.")
                    .multilineTextAlignment(.center)
                    .foregroundColor(.white.opacity(0.75))
                    .padding(.horizontal, 32)
                Button("▶  Start game") { game.startGame() }
                    .font(.headline)
                    .padding(.horizontal, 32).padding(.vertical, 16)
                    .background(accent)
                    .foregroundColor(.white)
                    .cornerRadius(28)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.black.opacity(0.55))
        case .over:
            VStack(spacing: 16) {
                Text("Game Over")
                    .font(.largeTitle).fontWeight(.bold).foregroundColor(.white)
                Text("Score \(game.score)  •  Lines \(game.lines)  •  Level \(game.level)")
                    .foregroundColor(.white.opacity(0.8))
                Text("Best: \(game.bestScore)")
                    .foregroundColor(.white.opacity(0.8))
                Button("↻  Play again") { game.startGame() }
                    .font(.headline)
                    .padding(.horizontal, 32).padding(.vertical, 16)
                    .background(accent)
                    .foregroundColor(.white)
                    .cornerRadius(28)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.black.opacity(0.55))
        case .paused:
            VStack(spacing: 8) {
                Text("Paused").font(.title).fontWeight(.bold).foregroundColor(.white)
                Text("Tap Resume to continue").foregroundColor(.white.opacity(0.7))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.black.opacity(0.45))
        case .playing:
            EmptyView()
        }
    }
}

// MARK: - Hold-to-repeat for Left / Down / Right (like the Space's touch buttons)

final class RepeatTimer: ObservableObject {
    private var timer: Timer?
    func start(action: @escaping () -> Void) {
        stop()
        action()
        timer = Timer.scheduledTimer(withTimeInterval: 0.12, repeats: true) { _ in action() }
    }
    func stop() { timer?.invalidate(); timer = nil }
}

struct HoldRepeatButtonStyle: ButtonStyle {
    let action: () -> Void
    @StateObject private var repeater = RepeatTimer()

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.75 : 1.0)
            .onChange(of: configuration.isPressed) { pressed in
                if pressed { repeater.start(action: action) }
                else { repeater.stop() }
            }
    }
}

// MARK: - Board

struct BoardView: View {
    @ObservedObject var game: TetrisGame
    let cell: CGFloat
    let cols: Int

    var body: some View {
        Canvas { context, size in
            // Grid lines
            let gridColor = Color.white.opacity(0.08)
            for r in 0...TetrisGame.rows {
                var path = Path()
                path.move(to: CGPoint(x: 0, y: CGFloat(r) * cell))
                path.addLine(to: CGPoint(x: size.width, y: CGFloat(r) * cell))
                context.stroke(path, with: .color(gridColor), lineWidth: 0.5)
            }
            for c in 0...cols {
                var path = Path()
                path.move(to: CGPoint(x: CGFloat(c) * cell, y: 0))
                path.addLine(to: CGPoint(x: CGFloat(c) * cell, y: size.height))
                context.stroke(path, with: .color(gridColor), lineWidth: 0.5)
            }
            // Locked cells
            for r in 0..<TetrisGame.rows {
                for c in 0..<cols where c < game.grid[r].count {
                    if let piece = game.grid[r][c] {
                        drawTile(&context, piece: piece, row: r, col: c, filled: true)
                    }
                }
            }
            // Ghost piece (outline only)
            if game.state == .playing || game.state == .paused {
                for r in 0..<4 { for c in 0..<4 where game.currentCells[r][c] == 1 {
                    drawTile(&context, piece: game.current, row: game.ghostRow + r, col: game.currentCol + c, filled: false)
                }}
                // Current piece
                for r in 0..<4 { for c in 0..<4 where game.currentCells[r][c] == 1 {
                    drawTile(&context, piece: game.current, row: game.currentRow + r, col: game.currentCol + c, filled: true)
                }}
            }
        }
        .background(Color(red: 0.05, green: 0.05, blue: 0.08))
    }

    private func drawTile(_ context: inout GraphicsContext, piece: Tetromino, row: Int, col: Int, filled: Bool) {
        guard row >= 0, row < TetrisGame.rows, col >= 0, col < cols else { return }
        let rect = CGRect(x: CGFloat(col) * cell + 1, y: CGFloat(row) * cell + 1,
                          width: cell - 2, height: cell - 2)
        if filled {
            context.fill(Path(roundedRect: rect, cornerRadius: cell * 0.12), with: .color(piece.color))
            // Top highlight, like the Space tiles
            let hi = CGRect(x: rect.minX + 2, y: rect.minY + 2, width: rect.width - 4, height: rect.height * 0.28)
            context.fill(Path(roundedRect: hi, cornerRadius: cell * 0.08), with: .color(.white.opacity(0.35)))
        } else {
            context.stroke(Path(roundedRect: rect, cornerRadius: cell * 0.12),
                           with: .color(piece.color.opacity(0.7)), lineWidth: 2)
        }
    }
}

// MARK: - Menu sheet (auto-pauses on open, dismiss resumes; no Pause button inside)

struct MenuView: View {
    @ObservedObject var game: TetrisGame
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            List {
                Section("Game paused — dismiss to resume") {
                    HStack {
                        Text("Score"); Spacer()
                        Text("\(game.score)").fontWeight(.semibold)
                    }
                    HStack {
                        Text("Lines"); Spacer(); Text("\(game.lines)")
                    }
                    HStack {
                        Text("Level"); Spacer(); Text("\(game.level)")
                    }
                    HStack {
                        Text("Best"); Spacer(); Text("\(game.bestScore)")
                    }
                    HStack {
                        Text("Next piece")
                        Spacer()
                        NextPieceView(piece: game.next)
                            .frame(width: 64, height: 48)
                    }
                }
                Section("Past games") {
                    if game.pastGames.isEmpty {
                        Text("No finished games yet this session.")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(game.pastGames) { past in
                            HStack {
                                Text("#\(game.pastGames.firstIndex(where: { $0.id == past.id })! + 1)")
                                    .fontWeight(.bold)
                                VStack(alignment: .leading) {
                                    Text("Score \(past.score)")
                                    Text("Lines \(past.lines) • Level \(past.level) • \(past.durationSeconds)s")
                                        .font(.caption).foregroundColor(.secondary)
                                }
                                Spacer()
                                if past.score == game.bestScore && past.score > 0 {
                                    Text("BEST").font(.caption2).fontWeight(.bold)
                                        .padding(4).background(Color.orange.opacity(0.2)).cornerRadius(6)
                                }
                            }
                        }
                    }
                }
                Section {
                    Toggle("Sound", isOn: $game.isSoundOn)
                    Button("Restart game") { game.startGame(); dismiss() }
                        .foregroundColor(.red)
                }
            }
            .navigationTitle("Menu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Next piece preview

struct NextPieceView: View {
    let piece: Tetromino

    var body: some View {
        GeometryReader { geo in
            let cell = min(geo.size.width / 4, geo.size.height / 4)
            Canvas { context, _ in
                for r in 0..<4 { for c in 0..<4 where piece.cells[r][c] == 1 {
                    let rect = CGRect(x: CGFloat(c) * cell + 1, y: CGFloat(r) * cell + 1,
                                      width: cell - 2, height: cell - 2)
                    context.fill(Path(roundedRect: rect, cornerRadius: 3), with: .color(piece.color))
                }}
            }
        }
    }
}

#Preview { ContentView() }
