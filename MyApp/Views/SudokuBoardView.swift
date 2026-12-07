import SwiftUI

struct SudokuBoardView: View {
    let game: SudokuGame

    var body: some View {
        GeometryReader { proxy in
            let side = max(0, min(proxy.size.width, proxy.size.height))
            BoardSurface(game: game, side: side)
                .frame(width: side, height: side)
                .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
    }
}

// MARK: - 盘面

private struct BoardSurface: View {
    let game: SudokuGame
    let side: CGFloat

    private var cellSize: CGFloat { side / 9 }
    private var selected: Int? { game.selectedIndex }
    private var peerIndices: Set<Int> {
        guard let selected else { return [] }
        return game.peers(of: selected)
    }
    private var selectedValue: Int? { game.selectedValue }
    private var wrongIndices: Set<Int> { game.wrongIndices }

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: Metrics.boardCornerRadius, style: .continuous)
                .fill(Color.primary.opacity(0.035))

            ForEach(0..<81, id: \.self) { index in
                SudokuCellView(
                    cell: game.cells[index],
                    size: cellSize,
                    isSelected: selected == index,
                    isPeer: peerIndices.contains(index),
                    isSameValue: isSameValue(as: index),
                    isWrong: wrongIndices.contains(index)
                )
                .frame(width: cellSize, height: cellSize)
                .offset(
                    x: CGFloat(index % 9) * cellSize,
                    y: CGFloat(index / 9) * cellSize
                )
            }

            gridLines
        }
        .frame(width: side, height: side)
        .clipShape(RoundedRectangle(cornerRadius: Metrics.boardCornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Metrics.boardCornerRadius, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.5), lineWidth: 2)
        }
        .contentShape(RoundedRectangle(cornerRadius: Metrics.boardCornerRadius, style: .continuous))
        .gesture(
            SpatialTapGesture()
                .onEnded { tap in
                    select(at: tap.location)
                }
        )
    }

    private var gridLines: some View {
        ZStack {
            GridLineShape(step: 1)
                .stroke(Color.primary.opacity(0.10), lineWidth: 0.7)
            GridLineShape(step: 3)
                .stroke(Color.primary.opacity(0.42), lineWidth: 1.6)
        }
        .frame(width: side, height: side)
        .allowsHitTesting(false)
    }

    private func isSameValue(as index: Int) -> Bool {
        guard let selectedValue, selected != index else { return false }
        return game.cells[index].value == selectedValue
    }

    private func select(at point: CGPoint) {
        guard side > 0 else { return }
        guard point.x >= 0, point.y >= 0, point.x < side, point.y < side else { return }
        let column = Int(point.x / cellSize)
        let row = Int(point.y / cellSize)
        guard (0..<9).contains(column), (0..<9).contains(row) else { return }
        game.select(row * 9 + column)
    }
}

// MARK: - 网格线

private struct GridLineShape: Shape {
    let step: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let cell = rect.width / 9
        for i in stride(from: 0, through: 9, by: step) {
            let position = CGFloat(i) * cell
            path.move(to: CGPoint(x: position, y: 0))
            path.addLine(to: CGPoint(x: position, y: rect.height))
            path.move(to: CGPoint(x: 0, y: position))
            path.addLine(to: CGPoint(x: rect.width, y: position))
        }
        return path
    }
}

// MARK: - 单元格

private struct SudokuCellView: View {
    let cell: SudokuCell
    let size: CGFloat
    let isSelected: Bool
    let isPeer: Bool
    let isSameValue: Bool
    let isWrong: Bool

    var body: some View {
        ZStack {
            Rectangle()
                .fill(backgroundColor)

            if let value = cell.value {
                Text("\(value)")
                    .font(.system(size: size * 0.56, weight: cell.given ? .bold : .medium, design: .rounded))
                    .foregroundStyle(valueColor)
                    .minimumScaleFactor(0.5)
            } else if !cell.notes.isEmpty {
                notesGrid
            }
        }
        .overlay {
            if isSelected {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(Palette.accent, lineWidth: 2)
                    .padding(1.5)
            }
        }
    }

    private var backgroundColor: Color {
        if isWrong { return Palette.danger.opacity(0.16) }
        if isSelected { return Palette.accent.opacity(0.28) }
        if isSameValue { return Palette.accent.opacity(0.15) }
        if isPeer { return Color.primary.opacity(0.05) }
        return .clear
    }

    private var valueColor: Color {
        if isWrong { return Palette.danger }
        if cell.given { return .primary }
        if cell.revealed { return Palette.correct }
        return Palette.accent
    }

    private var notesGrid: some View {
        VStack(spacing: 0) {
            ForEach(0..<3, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(0..<3, id: \.self) { column in
                        let note = row * 3 + column + 1
                        Text(cell.notes.contains(note) ? "\(note)" : " ")
                            .font(.system(size: size * 0.25, weight: .medium, design: .rounded))
                            .foregroundStyle(Color.primary.opacity(0.55))
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
        }
        .padding(size * 0.06)
    }
}
