import Foundation

/// 数独生成器：随机生成完整解，再逐格挖洞并保证唯一解。
enum SudokuGenerator {

    // MARK: - 对外接口

    static func generate(_ difficulty: SudokuDifficulty) -> SudokuPuzzle {
        let solution = makeSolution()
        let clues = digHoles(
            in: solution,
            targetClues: difficulty.clueCount,
            symmetric: difficulty.usesSymmetry
        )
        return SudokuPuzzle(clues: clues, solution: solution, difficulty: difficulty)
    }

    // MARK: - 完整解

    private static func makeSolution() -> [Int] {
        var grid = [Int](repeating: 0, count: SudokuPuzzle.cellCount)
        _ = fill(&grid)
        return grid
    }

    @discardableResult
    private static func fill(_ grid: inout [Int]) -> Bool {
        guard let index = grid.firstIndex(of: 0) else { return true }

        var candidates = Array(1...9).shuffled()
        // 优先尝试约束较少的数字，纯随机也能很快收敛。
        while !candidates.isEmpty {
            let value = candidates.removeFirst()
            guard isSafe(grid, index: index, value: value) else { continue }

            grid[index] = value
            if fill(&grid) { return true }
            grid[index] = 0
        }
        return false
    }

    private static func isSafe(_ grid: [Int], index: Int, value: Int) -> Bool {
        let row = index / 9
        let column = index % 9
        let boxRow = (row / 3) * 3
        let boxColumn = (column / 3) * 3

        for i in 0..<9 {
            if grid[row * 9 + i] == value { return false }
            if grid[i * 9 + column] == value { return false }
        }
        for r in boxRow..<(boxRow + 3) {
            for c in boxColumn..<(boxColumn + 3) where grid[r * 9 + c] == value {
                return false
            }
        }
        return true
    }

    // MARK: - 挖洞

    private static func digHoles(in solution: [Int], targetClues: Int, symmetric: Bool) -> [Int] {
        var puzzle = solution
        var clues = SudokuPuzzle.cellCount
        let order = Array(0..<SudokuPuzzle.cellCount).shuffled()
        var cursor = 0

        while cursor < order.count, clues > targetClues {
            let index = order[cursor]
            cursor += 1
            guard puzzle[index] != 0 else { continue }

            var group = [index]
            if symmetric {
                let mirror = SudokuPuzzle.cellCount - 1 - index
                if mirror != index, puzzle[mirror] != 0 {
                    group.append(mirror)
                }
            }

            let backup = group.map { puzzle[$0] }
            for i in group { puzzle[i] = 0 }

            if countSolutions(puzzle, limit: 2) == 1 {
                clues -= group.count
            } else {
                for (i, value) in zip(group, backup) {
                    puzzle[i] = value
                }
            }
        }
        return puzzle
    }

    // MARK: - 解的数量（最多数到 limit 个）

    static func countSolutions(_ grid: [Int], limit: Int = 2) -> Int {
        var g = grid
        var rowMasks = [Int](repeating: 0, count: 9)
        var columnMasks = [Int](repeating: 0, count: 9)
        var boxMasks = [Int](repeating: 0, count: 9)

        for index in 0..<SudokuPuzzle.cellCount {
            let value = g[index]
            guard value != 0 else { continue }
            let bit = 1 << (value - 1)
            let row = index / 9
            let column = index % 9
            rowMasks[row] |= bit
            columnMasks[column] |= bit
            boxMasks[(row / 3) * 3 + column / 3] |= bit
        }

        var solutions = 0

        func search() {
            if solutions >= limit { return }

            // 选择候选最少的空格（MRV），大幅减少搜索量。
            var bestIndex = -1
            var bestMask = 0
            var bestCount = 10
            for index in 0..<SudokuPuzzle.cellCount where g[index] == 0 {
                let row = index / 9
                let column = index % 9
                let used = rowMasks[row] | columnMasks[column] | boxMasks[(row / 3) * 3 + column / 3]
                let available = ~used & 0x1FF
                let count = available.nonzeroBitCount
                if count == 0 { return }
                if count < bestCount {
                    bestCount = count
                    bestIndex = index
                    bestMask = available
                    if count == 1 { break }
                }
            }

            if bestIndex == -1 {
                solutions += 1
                return
            }

            let row = bestIndex / 9
            let column = bestIndex % 9
            let box = (row / 3) * 3 + column / 3

            var mask = bestMask
            while mask != 0 {
                let bit = mask & -mask
                mask &= mask - 1
                let value = bit.trailingZeroBitCount + 1

                g[bestIndex] = value
                rowMasks[row] |= bit
                columnMasks[column] |= bit
                boxMasks[box] |= bit

                search()

                g[bestIndex] = 0
                rowMasks[row] &= ~bit
                columnMasks[column] &= ~bit
                boxMasks[box] &= ~bit

                if solutions >= limit { return }
            }
        }

        search()
        return solutions
    }
}
