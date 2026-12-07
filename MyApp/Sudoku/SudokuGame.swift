import Foundation
import Observation

/// 一局数独的全部状态：盘面、计时、撤销、提示与存档。
@Observable
final class SudokuGame {

    // MARK: - 公开状态

    private(set) var puzzle: SudokuPuzzle
    private(set) var cells: [SudokuCell]
    private(set) var selectedIndex: Int?

    var notesMode: Bool = false

    private(set) var elapsedSeconds: Int = 0
    private(set) var mistakes: Int = 0
    private(set) var hintsLeft: Int = 3
    private(set) var isPaused: Bool = false
    private(set) var isCompleted: Bool = false

    // MARK: - 私有状态

    private var undoStack: [[SudokuCell]] = []
    private var ticker: Task<Void, Never>?
    private static let storageKey = "sudoku.game.snapshot.v1"
    private let maxUndoSteps = 100

    // MARK: - 初始化

    init() {
        if let stored = SudokuGame.loadSnapshot() {
            puzzle = stored.puzzle
            cells = stored.cells
            elapsedSeconds = stored.elapsedSeconds
            mistakes = stored.mistakes
            hintsLeft = stored.hintsLeft
        } else {
            let fresh = SudokuGenerator.generate(.easy)
            puzzle = fresh
            cells = SudokuGame.makeCells(from: fresh)
        }
        selectFirstEmpty()
        startTicker()
    }

    // MARK: - 派生信息

    var timeText: String {
        let hours = elapsedSeconds / 3600
        let minutes = (elapsedSeconds % 3600) / 60
        let seconds = elapsedSeconds % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }

    var canUndo: Bool { !undoStack.isEmpty && !isPaused && !isCompleted }

    var canErase: Bool {
        guard let index = selectedIndex, index < cells.count else { return false }
        let cell = cells[index]
        return !cell.given && !cell.isEmpty && !isPaused && !isCompleted
    }

    var selectedValue: Int? {
        guard let index = selectedIndex, index < cells.count else { return nil }
        return cells[index].value
    }

    /// 所有填错（与答案不符）的格子。
    var wrongIndices: Set<Int> {
        var result = Set<Int>()
        for index in 0..<cells.count where cells[index].value != nil {
            if cells[index].value != puzzle.solution[index] {
                result.insert(index)
            }
        }
        return result
    }

    func remainingCount(for value: Int) -> Int {
        var placed = 0
        for index in 0..<cells.count where cells[index].value == value && puzzle.solution[index] == value {
            placed += 1
        }
        return max(0, 9 - placed)
    }

    func peers(of index: Int) -> Set<Int> {
        let row = index / 9
        let column = index % 9
        var result = Set<Int>()
        for i in 0..<9 {
            result.insert(row * 9 + i)
            result.insert(i * 9 + column)
        }
        let boxRow = (row / 3) * 3
        let boxColumn = (column / 3) * 3
        for r in boxRow..<(boxRow + 3) {
            for c in boxColumn..<(boxColumn + 3) {
                result.insert(r * 9 + c)
            }
        }
        result.remove(index)
        return result
    }

    // MARK: - 交互

    func select(_ index: Int?) {
        guard !isPaused, !isCompleted else { return }
        guard let index, index >= 0, index < cells.count else {
            selectedIndex = nil
            return
        }
        selectedIndex = index
    }

    func enter(_ value: Int) {
        guard let index = selectedIndex, !isPaused, !isCompleted else { return }
        guard index < cells.count else { return }
        let cell = cells[index]
        guard !cell.given else { return }

        if notesMode {
            guard cell.value == nil else { return }
            pushUndo()
            if cells[index].notes.contains(value) {
                cells[index].notes.remove(value)
            } else {
                cells[index].notes.insert(value)
            }
            persist()
            return
        }

        if cell.value == value {
            // 再次点击同一个数字 = 擦除。
            pushUndo()
            cells[index].value = nil
            cells[index].revealed = false
            persist()
            return
        }

        pushUndo()
        cells[index].value = value
        cells[index].notes.removeAll()
        cells[index].revealed = false

        if value == puzzle.solution[index] {
            clearNotes(value, around: index)
        } else {
            mistakes += 1
        }

        refreshCompletion()
        persist()
    }

    func erase() {
        guard let index = selectedIndex, !isPaused, !isCompleted else { return }
        guard index < cells.count else { return }
        let cell = cells[index]
        guard !cell.given, !cell.isEmpty else { return }

        pushUndo()
        cells[index].value = nil
        cells[index].notes.removeAll()
        cells[index].revealed = false
        refreshCompletion()
        persist()
    }

    func toggleNotes() {
        notesMode.toggle()
    }

    func undo() {
        guard !isPaused, !isCompleted, let previous = undoStack.popLast() else { return }
        cells = previous
        isCompleted = false
        persist()
    }

    func revealHint() {
        guard !isPaused, !isCompleted, hintsLeft > 0 else { return }

        let target: Int?
        if let index = selectedIndex, index < cells.count,
           cells[index].value != puzzle.solution[index] {
            target = index
        } else {
            let candidates = (0..<cells.count).filter {
                cells[$0].value != puzzle.solution[$0] && !cells[$0].given
            }
            target = candidates.randomElement()
        }
        guard let index = target else { return }

        pushUndo()
        cells[index].value = puzzle.solution[index]
        cells[index].notes.removeAll()
        cells[index].revealed = true
        hintsLeft -= 1
        clearNotes(puzzle.solution[index], around: index)
        selectedIndex = index
        refreshCompletion()
        persist()
    }

    func pause() {
        guard !isPaused, !isCompleted else { return }
        isPaused = true
        persist()
    }

    func togglePause() {
        guard !isCompleted else { return }
        isPaused.toggle()
        if isPaused {
            persist()
        }
    }

    func newGame(difficulty: SudokuDifficulty) {
        let fresh = SudokuGenerator.generate(difficulty)
        puzzle = fresh
        cells = SudokuGame.makeCells(from: fresh)
        elapsedSeconds = 0
        mistakes = 0
        hintsLeft = 3
        isPaused = false
        isCompleted = false
        notesMode = false
        undoStack.removeAll()
        selectFirstEmpty()
        persist()
    }

    func restart() {
        newGame(difficulty: puzzle.difficulty)
    }

    // MARK: - 内部逻辑

    private func selectFirstEmpty() {
        selectedIndex = cells.firstIndex { $0.value == nil }
    }

    private func clearNotes(_ value: Int, around index: Int) {
        for peer in peers(of: index) where cells[peer].value == nil {
            cells[peer].notes.remove(value)
        }
    }

    private func refreshCompletion() {
        for index in 0..<cells.count where cells[index].value != puzzle.solution[index] {
            return
        }
        isCompleted = true
        selectedIndex = nil
        undoStack.removeAll()
    }

    private func pushUndo() {
        undoStack.append(cells)
        if undoStack.count > maxUndoSteps {
            undoStack.removeFirst(undoStack.count - maxUndoSteps)
        }
    }

    private func startTicker() {
        ticker?.cancel()
        ticker = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard let self, !Task.isCancelled else { return }
                if !self.isPaused && !self.isCompleted {
                    self.elapsedSeconds += 1
                    if self.elapsedSeconds % 10 == 0 {
                        self.persist()
                    }
                }
            }
        }
    }

    // MARK: - 存档

    private struct Snapshot: Codable {
        var puzzle: SudokuPuzzle
        var cells: [SudokuCell]
        var elapsedSeconds: Int
        var mistakes: Int
        var hintsLeft: Int
    }

    func persistNow() {
        persist()
    }

    private func persist() {
        guard !isCompleted else {
            UserDefaults.standard.removeObject(forKey: SudokuGame.storageKey)
            return
        }
        let snapshot = Snapshot(
            puzzle: puzzle,
            cells: cells,
            elapsedSeconds: elapsedSeconds,
            mistakes: mistakes,
            hintsLeft: hintsLeft
        )
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        UserDefaults.standard.set(data, forKey: SudokuGame.storageKey)
    }

    private static func loadSnapshot() -> Snapshot? {
        guard let data = UserDefaults.standard.data(forKey: SudokuGame.storageKey),
              let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data),
              snapshot.cells.count == SudokuPuzzle.cellCount,
              snapshot.puzzle.clues.count == SudokuPuzzle.cellCount,
              snapshot.puzzle.solution.count == SudokuPuzzle.cellCount
        else { return nil }
        return snapshot
    }

    private static func makeCells(from puzzle: SudokuPuzzle) -> [SudokuCell] {
        puzzle.clues.map { clue in
            SudokuCell(value: clue == 0 ? nil : clue, given: clue != 0)
        }
    }
}
