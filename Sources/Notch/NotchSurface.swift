import SwiftUI

/// **What one copy of the notch is made of** — the glass, or the solid black —
/// before anything is laid on it.
///
/// Not clipped here. The caller frames it to the copy and clips it by the
/// notch's outline, so the glass is a rectangle the outline cuts out rather
/// than glass shaped like the notch: neither its rim nor its refraction lands
/// on the notch's own edge.
///
/// The Mac's notch and the iPhone's both draw this, so the two are one object.
struct NotchSurface: View {
    let shape: SideNotchShape
    /// The style actually drawn — see `NotchViewModel.drawnSurfaceStyle`.
    let style: NotchSurfaceStyle
    /// The glass rectangle: the whole panel, past every edge the outline reaches.
    let glassSize: CGSize
    /// The dock style's copy keeps only the cells: the slab's glass is the
    /// sibling behind it, and nothing of ours is laid under it.
    var dock = false
    /// Joined, the black is the one merged span underneath instead.
    var drawsMergedNotch = false
    var isExpanded = true

    @Environment(\.codenotchReduceTransparency) private var reduceTransparency
    @Environment(\.codenotchHeadlessGlass) private var headlessGlass

    var body: some View {
        // Glass reaches the notch open and folded alike, so a glass style
        // never turns into a black pill at rest.
        //
        // The drawn style, so the dock style on the top edge is Dark glass
        // here too. Reduce transparency means "no see-through chrome", which
        // for the notch is the solid style — the same precedence the Settings
        // window applies to its own translucent chrome.
        let glassy = style.isGlass
            && !reduceTransparency

        ZStack {
            if glassy && !dock {
                if #available(macOS 26.0, iOS 26.0, *) {
                    // The same layer twice, once without the material: an
                    // offscreen `ImageRenderer` cannot draw the system glass
                    // faithfully, so the pixel tests ask for the glass path
                    // with the material left out and check the parts that are
                    // ours. See TASKS.md, "The hardware's band stays black".
                    if headlessGlass {
                        Color.clear
                            .frame(width: glassSize.width, height: glassSize.height)
                            .background {
                                if let dim = style.glassDim {
                                    Rectangle().fill(dim)
                                }
                            }
                            .id(isExpanded)
                    } else {
                        Color.clear
                            .frame(width: glassSize.width, height: glassSize.height)
                            .glassEffect(style.glass, in: Rectangle())
                            .background {
                                if let dim = style.glassDim {
                                    Rectangle().fill(dim)
                                }
                            }
                            .id(isExpanded)
                    }
                }
            }

            ZStack {
                // Nothing of ours underneath: a wash of our own would override the
                // Clear/Tinted choice in Appearance settings, which is the whole
                // point of handing this surface to the system. `darkGlass` is the
                // one deliberate exception, and its dim sits behind the glass
                // itself above, not here. The dock's slab has none at all: its
                // tint is part of the glass.
                //
                // No `else`: the solid fill below is mounted in every style anyway,
                // and below macOS 26 `glassy` is always false, so it is simply left
                // at full opacity.
                // Joined, the black is the one merged span underneath instead.
                shape.fill(Palette.notch).opacity(glassy || dock || drawsMergedNotch ? 0 : 1)

            }
        }
    }
}
