import Foundation

/// A cell of a roughly square grid laid over the globe.
///
/// Rows are bands of equal latitude height. Within a band, columns are sized
/// by the band's central latitude so cells stay close to `sizeKm` wide
/// everywhere except right at the poles.
public struct GridCell: Sendable, Hashable, Comparable {
    public var row: Int
    public var column: Int

    static let kmPerDegreeLatitude = 111.32

    public init(containing point: GeoPoint, sizeKm: Double) {
        let latStep = sizeKm / Self.kmPerDegreeLatitude
        let row = Int((point.latitude / latStep).rounded(.down))
        let bandCenter = (Double(row) + 0.5) * latStep
        let shrink = max(0.01, cos(bandCenter * .pi / 180))
        let lonStep = latStep / shrink
        self.row = row
        self.column = Int((point.longitude / lonStep).rounded(.down))
    }

    public static func < (lhs: GridCell, rhs: GridCell) -> Bool {
        (lhs.row, lhs.column) < (rhs.row, rhs.column)
    }
}
