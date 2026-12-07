import SwiftUI

struct SudokuGameView: View {
    @State private var game: SudokuGame
    @State private var showNewGame = false
    @Environment(\.scenePhase) private var scenePhase

    init(game: SudokuGame = SudokuGame()) {
        _game = State(initialValue: game)
    }

    var body: some View {
        ZStack {
            GameBackground()

            VStack(spacing: 12) {
                GameHeader(game: game) {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        showNewGame = true
                    }
                }

                Spacer(minLength: 6)

                SudokuBoardView(game: game)
                    .aspectRatio(1, contentMode: .fit)

                Spacer(minLength: 6)

                ControlPanel(game: game)
            }
            .padding(.horizontal, 14)
            .padding(.top, 14)
            .padding(.bottom, 16)
            .frame(maxWidth: 540)

            if showNewGame {
                NewGameOverlay(
                    current: game.puzzle.difficulty,
                    onSelect: { difficulty in
                        withAnimation(.easeInOut(duration: 0.18)) { showNewGame = false }
                        game.newGame(difficulty: difficulty)
                    },
                    onRestart: {
                        withAnimation(.easeInOut(duration: 0.18)) { showNewGame = false }
                        game.restart()
                    },
                    onCancel: {
                        withAnimation(.easeInOut(duration: 0.18)) { showNewGame = false }
                    }
                )
                .transition(.opacity)
            }

            if game.isPaused {
                PausedOverlay(game: game)
                    .transition(.opacity)
            }
            if game.isCompleted {
                WinOverlay(game: game)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        #if os(macOS)
        .frame(minWidth: 400, minHeight: 620)
        #endif
        .tint(Palette.accent)
        .animation(.easeInOut(duration: 0.2), value: game.isPaused)
        .animation(.easeInOut(duration: 0.25), value: game.isCompleted)
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                game.pause()
            }
            if phase != .active {
                game.persistNow()
            }
        }
    }
}

// MARK: - 背景

private struct GameBackground: View {
    var body: some View {
        ZStack {
            Rectangle()
                .fill(.background)
            LinearGradient(
                colors: [
                    Palette.accent.opacity(0.16),
                    Color.clear,
                    Palette.accent.opacity(0.06),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .ignoresSafeArea()
    }
}

// MARK: - 暂停

private struct PausedOverlay: View {
    let game: SudokuGame

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                Image(systemName: "pause.circle.fill")
                    .font(.system(size: 46))
                    .foregroundStyle(Palette.accent)
                Text("已暂停")
                    .font(.title2.bold())
                Text("计时已停止，点击继续回到游戏")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Button {
                    game.togglePause()
                } label: {
                    Text("继续")
                        .font(.headline)
                        .frame(width: 150)
                        .padding(.vertical, 9)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
            }
            .padding(.horizontal, 34)
            .padding(.vertical, 30)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.18), radius: 28, y: 12)
        }
    }
}

// MARK: - 胜利

private struct WinOverlay: View {
    let game: SudokuGame

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)
                .ignoresSafeArea()
            Color.black.opacity(0.18)
                .ignoresSafeArea()

            VStack(spacing: 18) {
                Text("🎉")
                    .font(.system(size: 52))
                Text("完成！")
                    .font(.largeTitle.bold())

                HStack(spacing: 22) {
                    stat("用时", game.timeText)
                    stat("难度", game.puzzle.difficulty.title)
                    stat("错误", "\(game.mistakes)")
                }

                Button {
                    game.restart()
                } label: {
                    Text("再来一局")
                        .font(.headline)
                        .frame(width: 180)
                        .padding(.vertical, 9)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)

                VStack(spacing: 8) {
                    Text("换个难度")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 6) {
                        ForEach(SudokuDifficulty.allCases) { difficulty in
                            Button {
                                game.newGame(difficulty: difficulty)
                            } label: {
                                Text(difficulty.title)
                                    .font(.system(size: 12, weight: .semibold))
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .background(Capsule().fill(Color.primary.opacity(0.08)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(.horizontal, 30)
            .padding(.vertical, 28)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.22), radius: 34, y: 14)
            .padding(24)
        }
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .monospacedDigit()
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .frame(minWidth: 58)
    }
}
