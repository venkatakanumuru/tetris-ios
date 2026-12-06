// EdgeCaseTests.swift — standalone edge-case tests for TetrisGame.
// Compiled together with the app sources in CI:
//   swiftc -parse-as-library TetrisApp/TetrisGame.swift TetrisApp/SoundManager.swift Tests/EdgeCaseTests.swift -o /tmp/edge-tests
import Foundation

@main
struct EdgeCaseTests {
    static var failures = 0
    static var checks = 0

    static func check(_ condition: Bool, _ name: String) {
        checks += 1
        if condition {
            print("PASS: \(name)")
        } else {
            failures += 1
            print("FAIL: \(name)")
        }
    }

    static func cellCount(_ cells: [[Int]]) -> Int {
        cells.flatMap { $0 }.reduce(0, +)
    }

    static func main() {
        // 1. Every tetromino has exactly 4 cells in a 4x4 grid.
        for piece in Tetromino.allCases {
            check(piece.cells.count == 4 && piece.cells.allSatisfy { $0.count == 4 },
                  "\(piece) is 4x4")
            check(cellCount(piece.cells) == 4, "\(piece) has exactly 4 cells")
        }
        check(Tetromino.allCases.count == 7, "exactly 7 tetrominoes")

        // 2. Rotation: 4 rotations return to original, cell count preserved.
        for piece in Tetromino.allCases {
            var cells = piece.cells
            for _ in 0..<4 { cells = rotated(cells) }
            check(cells == piece.cells, "\(piece) rotated 4x returns to original")
            check(cellCount(rotated(piece.cells)) == 4, "\(piece) rotation keeps 4 cells")
        }

        // 3. Board sizing edge cases: min 10, max 24, zero/negative ignored.
        let sizing = TetrisGame()
        sizing.isSoundOn = false
        sizing.adaptColumns(boardWidth: 1, boardHeight: 2000)
        check(sizing.columns == 10, "tiny width clamps to min 10 columns (got \(sizing.columns))")
        sizing.adaptColumns(boardWidth: 100000, boardHeight: 200)
        check(sizing.columns == 24, "huge width clamps to max 24 columns (got \(sizing.columns))")
        let beforeZero = sizing.columns
        sizing.adaptColumns(boardWidth: 0, boardHeight: 0)
        check(sizing.columns == beforeZero, "zero size is ignored, no crash")
        sizing.adaptColumns(boardWidth: -100, boardHeight: -100)
        check(sizing.columns == beforeZero, "negative size is ignored, no crash")
        check(sizing.grid.count == 20, "grid always 20 rows")
        check(sizing.grid.allSatisfy { $0.count == sizing.columns }, "every row matches column count")

        // 4. Lifecycle: ready -> playing -> paused -> playing.
        let game = TetrisGame()
        game.isSoundOn = false
        check(game.state == .ready, "starts in ready state")
        game.pause()
        check(game.state == .ready, "pause in ready state is a no-op")
        game.resume()
        check(game.state == .ready, "resume in ready state is a no-op")
        game.startGame()
        check(game.state == .playing, "startGame enters playing state")
        check(game.score == 0 && game.lines == 0 && game.level == 1, "startGame resets score/lines/level")
        check(game.grid.count == 20, "playing grid is 20 rows")
        game.pause()
        check(game.state == .paused, "pause enters paused state")
        let pausedCol = game.currentCol
        game.moveLeft()
        check(game.currentCol == pausedCol, "moveLeft while paused does nothing")
        game.hardDrop()
        check(game.state == .paused, "hardDrop while paused does nothing")
        game.resume()
        check(game.state == .playing, "resume returns to playing")

        // 5. Wall collisions: hammering left/right never leaves the board.
        for _ in 0..<50 { game.moveLeft() }
        var minCellCol = Int.max
        for r in 0..<4 { for c in 0..<4 where game.currentCells[r][c] == 1 {
            minCellCol = min(minCellCol, game.currentCol + c)
        }}
        check(minCellCol >= 0, "piece never crosses left wall (min cell col \(minCellCol))")
        for _ in 0..<50 { game.moveRight() }
        var maxCellCol = Int.min
        for r in 0..<4 { for c in 0..<4 where game.currentCells[r][c] == 1 {
            maxCellCol = max(maxCellCol, game.currentCol + c)
        }}
        check(maxCellCol < game.columns, "piece never crosses right wall (max cell col \(maxCellCol), columns \(game.columns))")

        // 6. Rotate at the wall / repeatedly: no crash, still 4 cells, in bounds.
        for _ in 0..<20 { game.rotate() }
        check(cellCount(game.currentCells) == 4, "repeated rotate keeps 4 cells")

        // 7. Ghost piece is at or below current piece, inside board.
        check(game.ghostRow >= game.currentRow, "ghostRow >= currentRow")
        check(game.ghostRow < 20, "ghostRow inside board")

        // 8. Hard drop locks cells into grid and scores.
        let scoreBefore = game.score
        game.hardDrop()
        let filled = game.grid.flatMap { $0 }.filter { $0 != nil }.count
        check(filled >= 4 || game.lines > 0, "hardDrop locks piece into grid (filled \(filled))")
        check(game.score > scoreBefore, "hardDrop increases score")

        // 9. Stress: many hard drops eventually end the game cleanly,
        //    grid dimensions always preserved, past game recorded.
        var drops = 0
        while game.state == .playing && drops < 500 {
            // Spread pieces a bit so the stack is not a single column.
            if drops % 3 == 0 { for _ in 0..<5 { game.moveLeft() } }
            if drops % 3 == 1 { for _ in 0..<5 { game.moveRight() } }
            game.hardDrop()
            drops += 1
            if game.grid.count != 20 || !game.grid.allSatisfy({ $0.count == game.columns }) {
                check(false, "grid dimensions preserved during stress (drop \(drops))")
                break
            }
        }
        check(drops > 0, "stress drops executed (\(drops))")
        if game.state == .over {
            check(!game.pastGames.isEmpty, "game over records a past game")
            check(game.bestScore >= game.score, "bestScore >= final score")
            let overScore = game.score
            game.hardDrop()
            game.moveLeft()
            check(game.score == overScore, "moves after game over do nothing")
        } else {
            print("NOTE: game still playing after \(drops) drops (lines cleared: \(game.lines))")
        }

        // 10. Restart after game over / mid-game resets cleanly.
        game.startGame()
        check(game.state == .playing && game.score == 0 && game.lines == 0 && game.level == 1,
              "restart resets score/lines/level and plays")
        check(game.grid.flatMap { $0 }.allSatisfy { $0 == nil }, "restart clears grid")

        print("Edge case tests: \(checks - failures)/\(checks) passed")
        if failures > 0 {
            print("EDGE TESTS FAILED: \(failures)")
            exit(1)
        }
        print("ALL EDGE TESTS PASSED")
    }
}
