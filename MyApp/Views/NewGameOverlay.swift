import SwiftUI

struct NewGameOverlay: View {
    let current: SudokuDifficulty
    let onSelect: (SudokuDifficulty) -> Void
    let onRestart: () -> Void
    let onCancel: () -> Void

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)
                .ignoresSafeArea()
            Color.black.opacity(0.12)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                VStack(spacing: 5) {
                    Text("新游戏")
                        .font(.title2.bold())
                    Text("选择难度开始，本局进度将被清除")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.bottom, 2)

                VStack(spacing: 8) {
                    ForEach(SudokuDifficulty.allCases) { difficulty in
                        DifficultyRow(
                            difficulty: difficulty,
                            isCurrent: difficulty == current
                        ) {
                            onSelect(difficulty)
                        }
                    }
                }

                Button(action: onRestart) {
                    Text("重开本局（\(current.title)）")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .padding(.top, 2)

                Button(action: onCancel) {
                    Text("取消")
                        .font(.system(size: 15, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .background(Capsule().fill(Color.primary.opacity(0.07)))
                }
                .buttonStyle(.plain)
            }
            .padding(22)
            .frame(maxWidth: 330)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.20), radius: 30, y: 14)
            .padding(24)
        }
    }
}

private struct DifficultyRow: View {
    let difficulty: SudokuDifficulty
    let isCurrent: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(difficulty.title)
                        .font(.system(size: 15, weight: .semibold))
                    Text(difficulty.detail)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                if isCurrent {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Palette.accent)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isCurrent ? Palette.accent.opacity(0.10) : Color.primary.opacity(0.05))
            )
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
