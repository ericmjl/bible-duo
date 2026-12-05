# iPhone Duo APIs for Bible Duo

Research for Bible Duo. Done 2026-12-05.
Tags: [V] verified in a source, [K] from knowledge, [U] unverified, test on the iPhone Duo simulator.

This file is about iOS 27.1 and iPhone Duo, not macOS. The BAMA research skill was pointed at those APIs. No feature-comparison track: the product is a new, tiny reader, not a clone of study apps.

Sources:
- Apple: [Prepare](https://developer.apple.com/iphone-duo/prepare), [Preparing your app for iPhone Duo](https://developer.apple.com/documentation/technologyoverviews/preparing-your-app-for-iphone-duo), [DeviceHinge](https://developer.apple.com/documentation/swiftui/devicehinge), [onHingeChange(isEnabled:_:)](https://developer.apple.com/documentation/swiftui/view/onhingechange(isenabled:_:)), [DeviceHingeContext](https://developer.apple.com/documentation/swiftui/devicehingecontext), [reservedRegions(kind:options:layoutDirectionBehavior:)](https://developer.apple.com/documentation/swiftui/geometryproxy/reservedregions(kind:options:layoutdirectionbehavior:)), [ReservedRegion](https://developer.apple.com/documentation/swiftui/reservedregion), [ReservedRegion.QueryOptions](https://developer.apple.com/documentation/swiftui/reservedregion/queryoptions), Tech Talk [111463](https://developer.apple.com/videos/play/tech-talks/111463/) (layouts), Tech Talk [111464](https://developer.apple.com/videos/play/tech-talks/111464/) (hinge and scenes).
- Reference clone (MIT, not a fork): `/workspace/bible-duo/reference` from [artemnovichkov/iPhone-Duo-by-Examples](https://github.com/artemnovichkov/iPhone-Duo-by-Examples). “Avoid the Crease” is `AvoidDivisionExample.swift`.

## Confirmed API names and signatures

These are names and shapes I actually saw in Apple’s docs or in the example source. I have not invented any API.

### Hinge (interaction, not layout)

```swift
struct DeviceHinge { var angle: Angle; var status: DeviceHinge.Status }
struct DeviceHingeContext { var hinge: DeviceHinge? }

func onHingeChange(
    isEnabled: Bool = true,
    _ action: @escaping (DeviceHingeContext, DeviceHingeContext) -> Void
) -> some View
```

[V] Apple docs for `DeviceHinge`, `DeviceHingeContext`, and `onHingeChange(isEnabled:_:)`. The action receives the old context and the new context. SwiftUI calls it with the initial context, then again on every change. If `isEnabled` becomes `false` and the last context had a hinge, SwiftUI calls the action once more with no hinge.

`newContext.hinge` is `nil` when the view is not in a hierarchy that provides hinge updates, for example on a device without a hinge. [V] Apple sample and `HingeAngleExample.swift`.

`DeviceHinge.Status` is a struct with static members, not a closed enum. [V] comment and `default` case in `DeviceHinge+Display.swift`; Apple’s type URL is `.../status-swift.struct/closed`. Known values, used in that file and in Tech Talk 111464 sample code:

- `.closed`
- `.partiallyOpen`
- `.fullyOpen`

`angle` is a SwiftUI `Angle`. The examples treat 0° as closed and 180° as flat. [V] comments in `HingeAngleExample.swift` and the README cheat sheet. I did not see Apple document those exact degree values, so treat the numbers as [U] until we read them on the simulator.

**Do not lay out from the hinge.** Apple’s DeviceHinge page: use hinge updates for input and effects; for layout use `Arrangement` or `ReservedRegion`. Reserved region updates arrive during a layout pass, which might be animated. [V]

### Reserved regions (layout)

```swift
func reservedRegions(
    kind: ReservedRegion.Kind,
    options: ReservedRegion.QueryOptions = [],
    layoutDirectionBehavior: LayoutDirectionBehavior = .mirrors
) -> [ReservedRegion]
```

[V] Apple method page and `Example.swift` API index. Some search snippets title the options type `ReservedRegionQuery`; the type I fetched is `ReservedRegion.QueryOptions`, and that is also the name in the example source. Use the nested name.

- `ReservedRegion.Kind.division` — a split, such as the fold. Arrange content on both sides. [V]
- `ReservedRegion.Kind.occlusion` — something covers content, such as a camera. Place content outside it. [V]
- Default options return only active regions. Pass `.includeInactive` to also get inactive ones. [V] Apple `QueryOptions` page (“an option that includes inactive reserved regions”) and example code `ReservedRegion.QueryOptions` / `.includeInactive`.
- Default `layoutDirectionBehavior` is `.mirrors`. Pass `.fixed` for unmirrored frames. [V]
- Each region has `frame` (in the view’s coordinates, already including `margins`), `margins`, `isActive`, and an identifier. `ReservedRegion` is `Identifiable`. [V] Apple ReservedRegion page and `ReservedRegionsExample.swift`.
- The method returns only regions that overlap the view, including a partial overlap. Frames can start at negative coordinates. [V]
- On iPhone Duo, the fold’s division region is active only while the device is partially open. When the device is fully open, the division is inactive, so the default query returns no division regions. [V] Apple ReservedRegion page and Preparing your app for iPhone Duo.

Read reserved regions in the `GeometryReader` body (or from `onGeometryChange`). Do not cache them from an earlier pass. [V] comment in `ReservedRegionsExample.swift`. The examples README also says regions can arrive after the first layout pass; that timing is a simulator observation, so [U] until we see it ourselves.

### Size classes and resizing

- Build with the iOS 27.1 SDK or later so the app can use the full display. Earlier SDKs leave empty space or avoid the status bar. [V] [Prepare](https://developer.apple.com/iphone-duo/prepare).
- Size from the view or window, or from `GeometryReader` / `onGeometryChange`. Do not use `UIScreen.main`. Re-read size when it changes; a fold can resize the app mid-session. [V] Prepare.
- Do not make layout decisions from `UIDevice.current.orientation`, `statusBarOrientation`, or `interfaceOrientation`. Compare width and height of the space you have. [V] Prepare.
- Do not choose a layout by `userInterfaceIdiom` or treat “regular width” as “iPad”. An iPhone app can have any combination of size classes. [V] Prepare.
- Use `@Environment(\.horizontalSizeClass)` and `@Environment(\.verticalSizeClass)` for coarse decisions, and `onGeometryChange` for the exact size. [V] Prepare and `FoldedUnfoldedExample.swift`.

### Cover display versus a cover accessory

When the device closes, the system moves the app’s main scene to the outer display. When it opens, the scene returns to the inner display. [V] Prepare (“fold it and your app returns to the outer display”) and the footer in `CoverAccessoryExample.swift` (“the cover display is now the main display”).

`sceneAccessory` + `CameraCaptureAccessory` put a *second* scene on the cover while a camera session runs on the inner display. `onAvailabilityChange` reports when the system offers that accessory. Folded, the accessory is not available, because the cover is already the main display. [V] `CoverAccessoryExample.swift` and Preparing your app for iPhone Duo (“Registering a camera capture accessory”). Bible Duo should not use these APIs.

### Arrangements (available, probably not the reader’s core)

`ArrangementView` with `.split` or `.overlay` can place a primary and a secondary view and will move its divider to the fold in book pose. [V] Preparing your app for iPhone Duo and `DualPanePatternsExample.swift`. The closest pattern for a two-page reader that keeps text off the fold is the custom layout in “Avoid the Crease”, which reads `proxy.reservedRegions(kind: .division, options:)` and sizes pages from `division.frame`. [V] `AvoidDivisionExample.swift`.

## “Avoid the Crease” (the layout to copy)

`AvoidDivisionExample` / catalog title “Avoid the Crease”:

1. In a `GeometryReader`, ask for the first `.division` region (the demo also has a toggle to pass `.includeInactive`).
2. If the region is taller than it is wide, treat it as a vertical fold: one page left of `division.minX`, a gap of `division.width`, one page right of `division.maxX`.
3. If it is wider than it is tall, treat it as a horizontal fold: pages above and below.
4. If there is no division, show a single page.

The reader should follow this split. Use an active division (default query) for the partially-open inner layout, so a fully open device does not keep a two-page split around an inactive fold.

## Simulator observations, not documented guarantees

From the examples README “Good to Know”. Treat as [U] and re-check on the iPhone Duo simulator:

- Inactive and active fold frames were the same: 40 pt wide, 20 pt margins on each side of a zero-width fold line.
- When folded, the outer display reported no reserved regions at all, not even inactive ones. It was compact width and regular height, and it still had a vertical bar on the trailing edge.
- The status bar area of the vertical bar was an active occlusion region.
- With the vertical bar on the trailing edge, the trailing safe-area inset was 84 pt and the leading inset was 0, on both displays.
- Most framework containers already avoid the fold; custom text layout must do it itself.

## Decisions that follow from the research

1. Detect closed / partially open / fully open with `onHingeChange` and `DeviceHinge.status` only. Do layout with `GeometryProxy.reservedRegions` and the current size. [V]
2. On the cover, use the main scene (now on the outer display). Do not add a scene accessory. [V]
3. For the partially-open inner display, copy “Avoid the Crease”: page around the *active* division region. [V]
4. If a horizontal (tabletop) fold appears, the same example already stacks pages above and below the fold. Confirm with Eric whether Bible Duo should do that, or only handle the book-style vertical fold. [U] until product choice.
5. Do not key layout on device name, idiom, or orientation. [V]

## Open questions to test on the simulator

- Exact size classes for the inner display in portrait, landscape, book pose, and tabletop pose.
- Whether 0° / 180° for `DeviceHinge.angle` matches the device.
- Whether reserved regions really arrive after the first layout pass, and how that interacts with pagination.
- How well a `ScrollView` or paging view can restore a paragraph-level anchor after a resize.
- Safe-area and vertical-bar insets on the cover, so a notebook page does not sit under the bar.
