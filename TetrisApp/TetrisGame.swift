// TetrisGame.swift — game engine + view model.
// Faithful port of the Muse Space "tetris-game": solo Tetris, 20 rows,
// wider board (12–14 columns on a phone, adapting to screen width),
// square tiles, ghost piece, Next preview, scoring 100/300/500/800 x level,
// level up every 10 lines. No Hold mechanic. No swipe on the board.

import SwiftUI
import Combine

// MARK: - Pieces

enum Tetromino: CaseIterable {
    case i, o, t, s, z, j, l

    /// Cells in a 4x4 grid, row-major.
    var cells: [[Int]] {
        switch self {
        case .i: return [[0,0,0,0],[1,1,1,1],[0,0,0,0],[0,0,0,0]]
        case .o: return [[0,1,1,0],[0,1,1,0],[0,0,0,0],[0,0,0,0]]
        case .t: return [[0,1,0,0],[1,1,1,0],[0,0,0,0],[0,0,0,0]]
        case .s: return [[0,1,1,0],[1,1,0,0],[0,0,0,0],[0,0,0,0]]
        case .z: return [[1,1,0,0],[0,1,1,0],[0,0,0,0],[0,0,0,0]]
        case .j: return [[1,0,0,0],[1,1,1,0],[0,0,0,0],[0,0,0,0]]
        case .l: return [[0,0,1,0],[1,1,1,0],[0,0,0,0],[0,0,0,0]]
        }
    }

    var color: Color {
        switch self {
        case .i: return Color(red: 0.15, green: 0.80, blue: 0.90)   // cyan
        case .o: return Color(red: 1.00, green: 0.85, blue: 0.20)   // yellow
        case .t: return Color(red: 0.70, green: 0.45, blue: 0.95)   // purple
        case .s: return Color(red: 0.30, green: 0.85, blue: 0.40)   // green
        case .z: return Color(red: 0.95, green: 0.30, blue: 0.30)   // red
        case .j: return Color(red: 0.25, green: 0.45, blue: 0.95)   // blue
        case .l: return Color(red: 1.00, green: 0.55, blue: 0.15)   // orange
        }
    }
}

func rotated(_ cells: [[Int]]) -> [[Int]] {
    var out = Array(repeating: Array(repeating: 0, count: 4), count: 4)
    for r in 0..<4 { for c in 0..<4 { out[c][3 - r] = cells[r][c] } }
    return out
}

// MARK: - Past game record (session only, like the Space version)

struct PastGame: Identifiable {
    let id = UUID()
    let score: Int
    let lines: Int
    let level: Int
    let durationSeconds: Int
    let date = Date()
}

// MARK: - Game state

enum GameState { case ready, playing, paused, over }

final class TetrisGame: ObservableObject {
    static let rows = 20

    @Published var columns: Int = 12
    @Published var grid: [[Tetromino?]] = []
    @Published var current: Tetromino = .t
    @Published var currentCells: [[Int]] = Tetromino.t.cells
    @Published var currentRow: Int = 0
    @Published var currentCol: Int = 0
    @Published var next: Tetromino = .i
    @Published var score: Int = 0
    @Published var lines: Int = 0
    @Published var level: Int = 1
    @Published var state: GameState = .ready
    @Published var pastGames: [PastGame] = []
    @Published var isSoundOn: Bool = true

    private var bag: [Tetromino] = []
    private var timer: AnyCancellable?
    private var startedAt: Date?

    var bestScore: Int { pastGames.map(\.score).max() ?? score }

    init() { resetGrid() }

    // MARK: Board sizing — same logic as the Space: tile size is set by
    // height (20 rows), columns fill the width, min 10, max 24.
    func adaptColumns(boardWidth: CGFloat, boardHeight: CGFloat) {
        guard boardWidth > 0, boardHeight > 0 else { return }
        let cell = boardHeight / CGFloat(Self.rows)
        let cols = max(10, min(24, Int(boardWidth / cell)))
        if cols != columns && state != .playing && state != .paused {
            columns = cols
            resetGrid()
        } else if cols != columns {
            // Defer a width change mid-game until the next game, like the Space.
            pendingColumns = cols
        }
    }
    private var pendingColumns: Int?

    private func resetGrid() {
        grid = Array(repeating: Array(repeating: nil, count: columns), count: Self.rows)
    }

    // MARK: Lifecycle

    func startGame() {
        if let pending = pendingColumns { columns = pending; pendingColumns = nil }
        resetGrid()
        bag = []
        score = 0; lines = 0; level = 1
        startedAt = Date()
        next = drawFromBag()
        spawn()
        state = .playing
        startTimer()
    }

    func togglePause() {
        guard state == .playing || state == .paused else { return }
        if state == .playing { state = .paused; timer?.cancel() }
        else { state = .playing; startTimer() }
    }

    func pause() { if state == .playing { togglePause() } }
    func resume() { if state == .paused { togglePause() } }

    private func startTimer() {
        timer?.cancel()
        // Level speeds up: base 800ms, -60ms per level, floor 100ms.
        let interval = max(0.10, 0.80 - Double(level - 1) * 0.06)
        timer = Timer.publish(every: interval, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.tick() }
    }

    // MARK: Pieces

    private func drawFromBag() -> Tetromino {
        if bag.isEmpty { bag = Tetromino.allCases.shuffled() }
        return bag.removeFirst()
    }

    private func spawn() {
        current = next
        next = drawFromBag()
        currentCells = current.cells
        currentRow = 0
        currentCol = max(0, (columns - 4) / 2)
        if collides(cells: currentCells, row: currentRow, col: currentCol) {
            gameOver()
        }
    }

    private func collides(cells: [[Int]], row: Int, col: Int) -> Bool {
        for r in 0..<4 { for c in 0..<4 where cells[r][c] == 1 {
            let gr = row + r, gc = col + c
            if gc < 0 || gc >= columns || gr >= Self.rows { return true }
            if gr >= 0 && grid[gr][gc] != nil { return true }
        }}
        return false
    }

    private func tick() {
        guard state == .playing else { return }
        if !collides(cells: currentCells, row: currentRow + 1, col: currentCol) {
            currentRow += 1
        } else {
            lockPiece()
        }
    }

    private func lockPiece() {
        for r in 0..<4 { for c in 0..<4 where currentCells[r][c] == 1 {
            let gr = currentRow + r, gc = currentCol + c
            if gr >= 0 && gr < Self.rows && gc >= 0 && gc < columns {
                grid[gr][gc] = current
            }
        }}
        SoundManager.shared.playLock(enabled: isSoundOn)
        clearLines()
        spawn()
    }

    private func clearLines() {
        var cleared = 0
        var kept: [[Tetromino?]] = []
        for row in grid {
            if row.allSatisfy({ $0 != nil }) { cleared += 1 }
            else { kept.append(row) }
        }
        guard cleared > 0 else { return }
        while kept.count < Self.rows {
            kept.insert(Array(repeating: nil, count: columns), at: 0)
        }
        grid = kept
        lines += cleared
        let points = [0, 100, 300, 500, 800][min(cleared, 4)] * level
        score += points
        let newLevel = lines / 10 + 1
        if newLevel != level { level = newLevel; startTimer() }
        SoundManager.shared.playClear(enabled: isSoundOn, lines: cleared)
    }

    private func gameOver() {
        state = .over
        timer?.cancel()
        let duration = startedAt.map { Int(Date().timeIntervalSince($0)) } ?? 0
        pastGames.append(PastGame(score: score, lines: lines, level: level, durationSeconds: duration))
        pastGames.sort { $0.score > $1.score }
        SoundManager.shared.playGameOver(enabled: isSoundOn)
    }

    // MARK: Moves (bottom buttons only — no swipe, like the Space)

    func moveLeft()  { move(dx: -1) }
    func moveRight() { move(dx: 1) }
    func moveDown()  {
        guard state == .playing else { return }
        if !collides(cells: currentCells, row: currentRow + 1, col: currentCol) {
            currentRow += 1; score += 1
        } else { lockPiece() }
    }
    func hardDrop() {
        guard state == .playing else { return }
        while !collides(cells: currentCells, row: currentRow + 1, col: currentCol) {
            currentRow += 1; score += 2
        }
        lockPiece()
    }
    func rotate() {
        guard state == .playing else { return }
        let rotatedCells = rotated(currentCells)
        if !collides(cells: rotatedCells, row: currentRow, col: currentCol) {
            currentCells = rotatedCells
            SoundManager.shared.playMove(enabled: isSoundOn)
        }
    }

    private func move(dx: Int) {
        guard state == .playing else { return }
        if !collides(cells: currentCells, row: currentRow, col: currentCol + dx) {
            currentCol += dx
            SoundManager.shared.playMove(enabled: isSoundOn)
        }
    }

    // MARK: Ghost piece

    var ghostRow: Int {
        var row = currentRow
        while !collides(cells: currentCells, row: row + 1, col: currentCol) { row += 1 }
        return row
    }
}
