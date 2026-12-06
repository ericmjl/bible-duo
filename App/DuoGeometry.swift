import BibleDuoCore
import SwiftUI

/// Reads reserved regions during this layout pass. The hinge angle is not consulted.
func division(in proxy: GeometryProxy) -> DivisionBox? {
  let regions = proxy.reservedRegions(kind: .division, options: .includeInactive)
  guard let region = regions.first else { return nil }
  let frame = region.frame
  let margins = region.margins
  return DivisionBox(
    frame: ViewBox(
      x: Double(frame.minX),
      y: Double(frame.minY),
      width: Double(frame.width),
      height: Double(frame.height)
    ),
    isActive: region.isActive,
    margins: BoxInsets(
      top: Double(margins.top),
      leading: Double(margins.leading),
      bottom: Double(margins.bottom),
      trailing: Double(margins.trailing)
    )
  )
}

func occlusionBoxes(in proxy: GeometryProxy) -> [ViewBox] {
  proxy.reservedRegions(kind: .occlusion).map { region in
    let frame = region.frame
    return ViewBox(
      x: Double(frame.minX),
      y: Double(frame.minY),
      width: Double(frame.width),
      height: Double(frame.height)
    )
  }
}

func boxInsets(_ insets: EdgeInsets) -> BoxInsets {
  BoxInsets(
    top: Double(insets.top),
    leading: Double(insets.leading),
    bottom: Double(insets.bottom),
    trailing: Double(insets.trailing)
  )
}
