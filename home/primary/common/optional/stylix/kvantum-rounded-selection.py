"""Replaces a Kvantum theme SVG's item-view selection pieces with rounded ones.

Usage: kvantum-rounded-selection.py SOURCE.svg TARGET.svg ACCENT HOVER
Kvantum draws each selection as nine pieces (corners, edges, centre) found by element id,
scaling the corners to the theme's frame widths, so quarter circles here round the selection's corners.
"""

import sys
import xml.etree.ElementTree as ET

SVG = "http://www.w3.org/2000/svg"
ET.register_namespace("", SVG)
ET.register_namespace("xlink", "http://www.w3.org/1999/xlink")

# Units per piece; the theme's frame widths set the drawn size, so only proportions matter.
UNIT = 10


def selection_pieces(left, top):
    """The nine pieces of one selection state, keyed by Kvantum's id suffix."""
    r = UNIT  # radius, in units
    return {
        "": ("rect", {"x": left + r, "y": top + r, "width": r, "height": r}),
        "-top": ("rect", {"x": left + r, "y": top, "width": r, "height": r}),
        "-bottom": ("rect", {"x": left + r, "y": top + 2 * r, "width": r, "height": r}),
        "-left": ("rect", {"x": left, "y": top + r, "width": r, "height": r}),
        "-right": ("rect", {"x": left + 2 * r, "y": top + r, "width": r, "height": r}),
        "-topleft": ("path", {"d": f"M {left + r} {top} A {r} {r} 0 0 0 {left} {top + r} L {left + r} {top + r} Z"}),
        "-topright": ("path", {"d": f"M {left + 2 * r} {top} A {r} {r} 0 0 1 {left + 3 * r} {top + r} L {left + 2 * r} {top + r} Z"}),
        "-bottomleft": ("path", {"d": f"M {left} {top + 2 * r} A {r} {r} 0 0 0 {left + r} {top + 3 * r} L {left + r} {top + 2 * r} Z"}),
        "-bottomright": ("path", {"d": f"M {left + 3 * r} {top + 2 * r} A {r} {r} 0 0 1 {left + 2 * r} {top + 3 * r} L {left + 2 * r} {top + 2 * r} Z"}),
    }


def main(source, target, accent, hover):
    tree = ET.parse(source)
    root = tree.getroot()

    parents = {child: parent for parent in root.iter() for child in parent}
    selection = [element for element in root.iter() if element.get("id", "").startswith("itemview-")]
    if not selection:
        sys.exit(f"kvantum-rounded-selection: {source} has no itemview-* elements to replace")
    for element in selection:
        parents[element].remove(element)

    # Kvantum's item-view states: pressed is selected in the focused view, toggled selected elsewhere, focused is hover.
    states = {"toggled": (accent, 0.22), "pressed": (accent, 0.32), "focused": (hover, 0.06)}
    for index, (state, (color, opacity)) in enumerate(states.items()):
        style = f"fill:{color};fill-opacity:{opacity}"
        for suffix, (tag, attributes) in selection_pieces(2000 + index * 4 * UNIT, 2000).items():
            ET.SubElement(
                root,
                f"{{{SVG}}}{tag}",
                {"id": f"itemview-{state}{suffix}", "style": style, **{key: str(value) for key, value in attributes.items()}},
            )

    tree.write(target)


if __name__ == "__main__":
    if len(sys.argv) != 5:
        sys.exit(__doc__)
    main(*sys.argv[1:])
