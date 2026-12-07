import Foundation

// MARK: - 难度

enum SudokuDifficulty: String, CaseIterable, Identifiable, Codable, Sendable {
    case easy
    case medium
    case hard
    case expert

    var id: String { rawValue }

    var title: String {
        switch self {
        case .easy: return "简单"
        case .medium: return "中等"
        case .hard: return "困难"
        case .expert: return "专家"
        }
    }

    /// 挖洞的目标线索数（最终可能略有出入，以唯一解为准）。
    var clueCount: Int {
        switch self {
        case .easy: return 44
        case .medium: return 34
        case .hard: return 28
        case .expert: return 24
        }
    }

    /// 简单/中等使用中心对称挖洞，盘面更好看。
    var usesSymmetry: Bool {
        self == .easy || self == .medium
    }

    var detail: String {
        switch self {
        case .easy: return "提示充足，适合热身"
        case .medium: return "经典难度，节奏舒适"
        case .hard: return "需要一些推理技巧"
        case .expert: return "线索稀少，挑战极限"
        }
    }
}

// MARK: - 单元格

struct SudokuCell: Codable, Sendable, Equatable {
    var value: Int?
    var notes: Set<Int> = []
    var given: Bool = false
    /// 由「提示」揭示的格子，用不同颜色区分。
    var revealed: Bool = false

    var isEmpty: Bool { value == nil && notes.isEmpty }
}

// MARK: - 题目

struct SudokuPuzzle: Codable, Sendable {
    /// 81 个初始线索，0 表示空格。
    var clues: [Int]
    /// 81 个答案数字。
    var solution: [Int]
    var difficulty: SudokuDifficulty

    static let side = 9
    static let cellCount = 81
}
