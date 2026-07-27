import Foundation

struct PetRouteObstacle {
  var position: WorldPoint
  var size: WorldSize
}

struct PetRoutePlanner {
  private struct Cell: Hashable {
    var column: Int
    var row: Int
  }

  var display: DisplaySpace
  var movingSize: WorldSize
  var cellSize: Double = 8
  var clearance: Double = 2

  func route(
    from start: WorldPoint,
    through entry: WorldPoint,
    then tail: [WorldPoint],
    avoiding obstacles: [PetRouteObstacle]
  ) -> [WorldPoint]? {
    let halfWidth = movingSize.width / 2
    let halfHeight = movingSize.height / 2
    let minX = halfWidth
    let maxX = display.size.width - halfWidth
    let minY = halfHeight
    let maxY = display.size.height - halfHeight
    guard maxX >= minX, maxY >= minY else {
      return nil
    }

    let columnCount =
      max(1, Int(floor((maxX - minX) / cellSize)) + 1)
    let rowCount =
      max(1, Int(floor((maxY - minY) / cellSize)) + 1)

    func cell(for point: WorldPoint) -> Cell {
      Cell(
        column: min(
          columnCount - 1,
          max(0, Int(round((point.x - minX) / cellSize)))
        ),
        row: min(
          rowCount - 1,
          max(0, Int(round((point.y - minY) / cellSize)))
        )
      )
    }

    func point(for cell: Cell) -> WorldPoint {
      WorldPoint(
        x: min(maxX, minX + Double(cell.column) * cellSize),
        y: min(maxY, minY + Double(cell.row) * cellSize)
      )
    }

    func isBlocked(_ cell: Cell) -> Bool {
      let candidate = point(for: cell)
      return obstacles.contains { obstacle in
        abs(candidate.x - obstacle.position.x)
          < (movingSize.width + obstacle.size.width) / 2
          + clearance
          && abs(candidate.y - obstacle.position.y)
            < (movingSize.height + obstacle.size.height) / 2
            + clearance
      }
    }

    let startCell = cell(for: start)
    let goalCell = cell(for: entry)
    guard !isBlocked(goalCell) else {
      return nil
    }

    var queue = [startCell]
    var head = 0
    var visited: Set<Cell> = [startCell]
    var predecessor: [Cell: Cell] = [:]
    let offsets = [
      Cell(column: -1, row: 0),
      Cell(column: 1, row: 0),
      Cell(column: 0, row: -1),
      Cell(column: 0, row: 1),
    ]

    while head < queue.count, !visited.contains(goalCell) {
      let current = queue[head]
      head += 1
      for offset in offsets {
        let neighbor = Cell(
          column: current.column + offset.column,
          row: current.row + offset.row
        )
        guard
          neighbor.column >= 0,
          neighbor.column < columnCount,
          neighbor.row >= 0,
          neighbor.row < rowCount,
          !visited.contains(neighbor),
          !isBlocked(neighbor)
        else {
          continue
        }
        visited.insert(neighbor)
        predecessor[neighbor] = current
        queue.append(neighbor)
      }
    }

    guard visited.contains(goalCell) else {
      return nil
    }

    var cells = [goalCell]
    var cursor = goalCell
    while cursor != startCell, let previous = predecessor[cursor] {
      cells.append(previous)
      cursor = previous
    }
    cells.reverse()

    var points = [start]
    points.append(contentsOf: cells.dropFirst().map(point(for:)))
    points.append(entry)
    points.append(contentsOf: tail)
    return compressed(points).dropFirst().map { $0 }
  }

  private func compressed(_ points: [WorldPoint]) -> [WorldPoint] {
    var unique: [WorldPoint] = []
    for point in points {
      guard
        unique.last.map({
          abs($0.x - point.x) > 0.001
            || abs($0.y - point.y) > 0.001
        }) ?? true
      else {
        continue
      }
      unique.append(point)
    }
    guard unique.count > 2 else {
      return unique
    }

    var result = [unique[0]]
    for index in 1..<(unique.count - 1) {
      let previous = result[result.count - 1]
      let current = unique[index]
      let next = unique[index + 1]
      let horizontal =
        abs(previous.y - current.y) < 0.001
        && abs(current.y - next.y) < 0.001
      let vertical =
        abs(previous.x - current.x) < 0.001
        && abs(current.x - next.x) < 0.001
      if !horizontal, !vertical {
        result.append(current)
      }
    }
    result.append(unique[unique.count - 1])
    return result
  }
}
