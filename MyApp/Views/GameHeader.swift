import SwiftUI

struct GameHeader: View {
    let game: SudokuGame
    let onNewGame: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            difficultyButton
            Spacer(minLength: 0)
            statusPill
            Spacer(minLength: 0)
            IconCircleButton(systemImage: game.isPaused ? "play.fill" : "pause.fill") {
                game.togglePause()
            }
            .accessibilityLabel(game.isPaused ? "继续" : "暂停")
        }
    }

    // MARK: - 难度入口

    private var difficultyButton: some View {
        Button(action: onNewGame) {
            HStack(spacing: 5) {
                Text(game.puzzle.difficulty.title)
                    .font(.system(size: 14, weight: .semibold))
                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Capsule().fill(Color.primary.opacity(0.06)))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("难度：\(game.puzzle.difficulty.title)，点按开始新游戏")
    }

    // MARK: - 计时 / 错误

    private var statusPill: some View {
        HStack(spacing: 8) {
            Image(systemName: "clock")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
            Text(game.timeText)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .monospacedDigit()

            Capsule()
                .fill(Color.primary.opacity(0.18))
                .frame(width: 1, height: 14)

            HStack(spacing: 3) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                Text("\(game.mistakes)")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .monospacedDigit()
            }
            .foregroundStyle(game.mistakes > 0 ? Palette.danger : Color.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Capsule().fill(Color.primary.opacity(0.06)))
    }
}

// MARK: - 圆形图标按钮

struct IconCircleButton: View {
    let systemImage: String
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 13, weight: .bold))
                .frame(width: 36, height: 36)
                .background(Circle().fill(Color.primary.opacity(0.06)))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(isEnabled ? Color.primary : Color.primary.opacity(0.3))
        .disabled(!isEnabled)
    }
}
