"""tui.harmonica: physics-based animation (Charm harmonica).

Implemented from scratch in Mojo; upstream is read for behaviour only.
Ported from Ryan Juckett's damped harmonic oscillator (C++ → Go → Mojo).

A simple library for spring and projectile physics simulations:
- Spring: damped harmonic oscillator for smooth, realistic motion
- Projectile: 3D projectile/particle simulation with gravity

Example spring usage:

    from tui.harmonica import Spring, fps

    spring = Spring(fps(60), 6.0, 0.2)  # 60 FPS, freq=6.0, damping=0.2

    pos = 0.0
    velocity = 0.0
    target_pos = 100.0

    # In an animation loop:
    pos, velocity = spring.update(pos, velocity, target_pos)
"""

from tui.harmonica.spring import Spring, fps
from tui.harmonica.projectile import Projectile, Point, Vector
