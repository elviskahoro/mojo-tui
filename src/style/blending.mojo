"""tui.style.blending: colour blending (01 §4.3, task W2.2).

Port of lipgloss/blending.go @ a79c946: `Blend1D` (multi-stop CIELAB
gradients in one dimension) and `Blend2D` (rotated gradients over a
width x height grid, sampled from the diagonal gradient). Blending is
`BlendLab` from go-colorful @ 315b482 (linear interpolation in CIE L*a*b*
with D65, then clamped back to sRGB).

Stops mirror Go's `color.Color` slice semantics: `Optional[Color]` where
`None` is Go's nil (dropped before blending; `steps <= len(stops)` returns
the prefix unchanged, nils included). `Blend2D` returns an empty list for
Go's nil result.

Requirement IDs: STY-025..STY-030. Tone keys work as stops (TONE-053)
through the `ColorLike` generic parameter.
"""

from std.collections import List, Optional
from std.math import cos as _cos, floor as _floor, sin as _sin, sqrt as _sqrt

from tui.style.color import (
    Color,
    ColorLike,
    RGBAColor,
    _clamped,
    _lab_to_xyz,
    _linearize,
    _xyz_to_lab,
    _delinearize,
    _xyz_to_linear_rgb,
    _linear_rgb_to_xyz,
    _make_color_floats,
    ensure_not_transparent,
)


def _blend_lab(
    r1: Float64,
    g1: Float64,
    b1: Float64,
    r2: Float64,
    g2: Float64,
    b2: Float64,
    t: Float64,
) -> RGBAColor:
    """colorful BlendLab(c1, c2, t).Clamped() as 8-bit RGBA."""
    var lin1 = _linear_rgb_to_xyz(_linearize(r1), _linearize(g1), _linearize(b1))
    var lab1 = _xyz_to_lab(lin1[0], lin1[1], lin1[2])
    var lin2 = _linear_rgb_to_xyz(_linearize(r2), _linearize(g2), _linearize(b2))
    var lab2 = _xyz_to_lab(lin2[0], lin2[1], lin2[2])
    var l = lab1[0] + t * (lab2[0] - lab1[0])
    var a = lab1[1] + t * (lab2[1] - lab1[1])
    var b = lab1[2] + t * (lab2[2] - lab1[2])
    var xyz = _lab_to_xyz(l, a, b)
    var lin = _xyz_to_linear_rgb(xyz[0], xyz[1], xyz[2])
    var clamped = _clamped(
        _delinearize(lin[0]), _delinearize(lin[1]), _delinearize(lin[2])
    )
    # go-colorful's RGBA() (v*65535+0.5) then the golden generator's >>8;
    # this is the byte-exact rounding the committed goldens pin.
    return RGBAColor(
        UInt8((Int(clamped[0] * 65535.0 + 0.5)) >> 8),
        UInt8((Int(clamped[1] * 65535.0 + 0.5)) >> 8),
        UInt8((Int(clamped[2] * 65535.0 + 0.5)) >> 8),
        0xFF,
    )


def _blend_1d_colors(
    mut steps: Int, stops: List[Optional[Color]]
) raises -> List[Optional[Color]]:
    """Blend1D over already-converted colour stops."""
    if steps < 0:
        steps = 0
    if steps <= len(stops):
        # STY-025: prefix unchanged, before nil filtering.
        var prefix = List[Optional[Color]](capacity=steps)
        var i = 0
        while i < steps:
            prefix.append(stops[i])
            i += 1
        return prefix^

    # STY-026: drop nil stops.
    var valid = List[Color]()
    for s in stops:
        if s != None:
            valid.append(s.value())
    if len(valid) == 0:
        return List[Optional[Color]]()
    if len(valid) == 1:
        var single = List[Optional[Color]](capacity=steps)
        var i = 0
        while i < steps:
            single.append(Optional[Color](valid[0]))
            i += 1
        return single^

    # STY-027: segment split with the remainder spread over the first
    # segments; factor j/(n-1) (0 when n == 1); BlendLab + clamp.
    var floats = List[Tuple[Float64, Float64, Float64]]()
    for c in valid:
        var f = _make_color_floats(ensure_not_transparent(c))
        if f != None:
            floats.append(f.value())
        else:
            floats.append((0.0, 0.0, 0.0))

    var num_segments = len(floats) - 1
    var default_size = steps // num_segments
    var remaining_steps = steps % num_segments

    var blended = List[Optional[Color]](capacity=steps)
    var i = 0
    while i < num_segments:
        var from_ = floats[i]
        var to = floats[i + 1]
        var segment_size = default_size
        if i < remaining_steps:
            segment_size += 1
        var divisor = Float64(segment_size - 1)
        var j = 0
        while j < segment_size:
            var factor = 0.0
            if segment_size > 1:
                factor = Float64(j) / divisor
            blended.append(
                Optional[Color](
                    Color(
                        _blend_lab(
                            from_[0],
                            from_[1],
                            from_[2],
                            to[0],
                            to[1],
                            to[2],
                            factor,
                        )
                    )
                )
            )
            j += 1
        i += 1
    return blended^


def blend_1d[C: ColorLike](
    steps: Int, stops: List[Optional[C]]
) raises -> List[Optional[Color]]:
    """STY-025..STY-028: Blend1D(steps, stops...).

    Accepts any `ColorLike` stop (tone keys included, TONE-053); `None`
    entries mirror Go's nil stops.
    """
    var color_stops = List[Optional[Color]](capacity=len(stops))
    for s in stops:
        if s != None:
            color_stops.append(Optional[Color](s.value().to_color()))
        else:
            color_stops.append(Optional[Color](None))
    var mut_steps = steps
    return _blend_1d_colors(mut_steps, color_stops)


def _fmod(a: Float64, b: Float64) -> Float64:
    var q = a / b
    if q >= 0.0:
        return a - _floor(q) * b
    return a + _floor(-q) * b


def blend_2d[C: ColorLike](
    mut width: Int, mut height: Int, mut angle: Float64, stops: List[Optional[C]]
) raises -> List[Color]:
    """STY-029/STY-030: Blend2D(w, h, angle, stops...), row-major.

    Returns an empty list where Go returns nil (no valid stops).
    """
    if width < 1:
        width = 1
    if height < 1:
        height = 1
    var normalized = _fmod(angle, 360.0)
    if normalized < 0.0:
        normalized += 360.0

    var valid = List[Color]()
    for s in stops:
        if s != None:
            valid.append(s.value().to_color())
    if len(valid) == 0:
        return List[Color]()
    if len(valid) == 1:
        var single = List[Color](capacity=width * height)
        var i = 0
        while i < width * height:
            single.append(valid[0])
            i += 1
        return single^

    var max_dim = width
    if height > max_dim:
        max_dim = height
    # The diagonal gradient is built from the already-filtered stops.
    var wrapped = List[Optional[Color]]()
    for c in valid:
        wrapped.append(Optional[Color](c))
    var diagonal = _blend_1d_colors(max_dim, wrapped)

    var result = List[Color](capacity=width * height)
    var center_x = Float64(width - 1) / 2.0
    var center_y = Float64(height - 1) / 2.0
    comptime PI = 3.141592653589793
    var angle_rad = normalized * PI / 180.0
    var cos_angle = _cos(angle_rad)
    var sin_angle = _sin(angle_rad)
    var diagonal_length = _sqrt(Float64(width * width + height * height))
    var gradient_len = Float64(len(diagonal) - 1)

    var y = 0
    while y < height:
        var dy = Float64(y) - center_y
        var x = 0
        while x < width:
            var dx = Float64(x) - center_x
            var rot_x = dx * cos_angle - dy * sin_angle
            var pos = (rot_x + diagonal_length / 2.0) / diagonal_length
            if pos < 0.0:
                pos = 0.0
            if pos > 1.0:
                pos = 1.0
            var gradient_index = Int(pos * gradient_len)
            if gradient_index >= len(diagonal):
                gradient_index = len(diagonal) - 1
            result.append(diagonal[gradient_index].value())
            x += 1
        y += 1
    return result^
