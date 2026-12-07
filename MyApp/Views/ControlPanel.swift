import SwiftUI

struct ControlPanel: View {
    let game: SudokuGame

    private var canInput: Bool {
        guard !game.isPaused, !game.isCompleted, let index = game.selectedIndex,
              index < game.cells.count else { return false }
        return !game.cells[index].given
    }

    var body: some View {
        VStack(spacing: 10) {
            numberPad
            toolBar
        }
    }

    private var numberPad: some View {
        HStack(spacing: 6) {
            ForEach(1...9, id: \.self) { number in
                let remaining = game.remainingCount(for: number)
                NumberKey(
                    number: number,
                    remaining: remaining,
                    isEnabled: canInput && remaining > 0
                ) {
                    game.enter(number)
                }
            }
        }
    }

    private var toolBar: some View {
        HStack(spacing: 8) {
            ToolButton(
                systemImage: "arrow.uturn.backward",
                title: "撤销",
                isEnabled: game.canUndo
            ) {
                game.undo()
            }

            ToolButton(
                systemImage: "eraser",
                title: "擦除",
                isEnabled: game.canErase
            ) {
                game.erase()
            }

            ToolButton(
                systemImage: "pencil",
                title: "笔记",
                isActive: game.notesMode,
                isEnabled: !game.isPaused && !game.isCompleted
            ) {
                game.toggleNotes()
            }

            ToolButton(
                systemImage: "lightbulb",
                title: "提示 \(game.hintsLeft)",
                isEnabled: game.hintsLeft > 0 && !game.isPaused && !game.isCompleted
            ) {
                game.revealHint()
            }
        }
    }
}

// MARK: - 数字键

private struct NumberKey: View {
    let number: Int
    let remaining: Int
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 0) {
                Text("\(number)")
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                Text("\(remaining)")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                    .opacity(isEnabled ? 1 : 0.4)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(Color.primary.opacity(isEnabled ? 0.06 : 0.025))
            )
            .foregroundStyle(isEnabled ? Color.primary : Color.primary.opacity(0.28))
            .contentShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }
}

// MARK: - 工具按钮

private struct ToolButton: View {
    let systemImage: String
    let title: String
    var isActive: Bool = false
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 14, weight: .semibold))
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(isActive ? Palette.accent.opacity(0.18) : Color.primary.opacity(isEnabled ? 0.05 : 0.02))
            )
            .foregroundStyle(isActive ? Palette.accent : (isEnabled ? Color.primary : Color.primary.opacity(0.3)))
            .contentShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }
}
