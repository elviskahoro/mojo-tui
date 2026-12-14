"""tui-harmonica: Physics-based animation library.

A pure Python implementation of spring physics (damped harmonic oscillator)
and projectile motion simulation. Useful for smooth, natural animations.

Example spring usage:

    from tui_harmonica import Spring, fps

    spring = Spring(fps(60), 6.0, 0.2)  # 60 FPS, freq=6.0, damping=0.2

    pos = 0.0
    velocity = 0.0
    target_pos = 100.0

    # In an animation loop:
    pos, velocity = spring.update(pos, velocity, target_pos)
    print(f"Spring moved to {pos} with velocity {velocity}")

Example projectile usage:

    from tui_harmonica import Projectile, Point, Vector, fps

    proj = Projectile(
        fps(60),
        Point(0.0, 100.0, 0.0),      # initial position (height = 100)
        Vector(10.0, 10.0, 0.0),     # initial velocity
        Vector(0.0, -9.81, 0.0),     # acceleration (gravity)
    )

    # In an animation loop:
    pos = proj.update()
    print(f"Projectile at ({pos.x}, {pos.y}, {pos.z})")
"""

import math
from dataclasses import dataclass

__all__ = ["Point", "Projectile", "Spring", "Vector", "fps"]


# Constants
EPSILON = 0.0001


def fps(n: int) -> float:
    """Return time delta (in seconds) for a given frame rate.

    Args:
        n: Frames per second (e.g., 60 for 60 FPS)

    Returns:
        Time delta in seconds (1.0 / n)
    """
    return 1.0 / n


@dataclass(frozen=True)
class Vector:
    """3D velocity or acceleration vector."""

    x: float
    y: float
    z: float


@dataclass(frozen=True)
class Point:
    """3D position in space."""

    x: float
    y: float
    z: float


class Spring:
    """A damped harmonic oscillator (spring) for physics-based animation.

    Implements a simple damped spring physics model, useful for smooth
    animations and transitions. The spring will accelerate toward an
    equilibrium position with configurable oscillation behavior.

    Damping ratio categories:
    - > 1.0: over-damped (no oscillation, slower settling)
    - = 1.0: critically-damped (fastest settling, no oscillation)
    - < 1.0: under-damped (fastest initial response, will oscillate)
    """

    def __init__(
        self,
        delta_time: float,
        angular_frequency: float,
        damping_ratio: float,
    ) -> None:
        """Initialize a spring with the given parameters.

        Args:
            delta_time: Time step per update (use fps(60) for 60 FPS)
            angular_frequency: Oscillation speed (affects responsiveness, typical 4-8)
            damping_ratio: Oscillation damping (0=bouncy, 1=critical, >1=overdamped)
        """
        # Clamp parameters to legal ranges
        omega = max(0.0, angular_frequency)
        zeta = max(0.0, damping_ratio)

        # If no frequency, spring is static
        if omega < EPSILON:
            self.pos_pos_coef = 1.0
            self.pos_vel_coef = 0.0
            self.vel_pos_coef = 0.0
            self.vel_vel_coef = 1.0
            return

        if zeta > 1.0 + EPSILON:
            # Over-damped
            self._init_over_damped(delta_time, omega, zeta)
        elif zeta < 1.0 - EPSILON:
            # Under-damped
            self._init_under_damped(delta_time, omega, zeta)
        else:
            # Critically damped
            self._init_critically_damped(delta_time, omega)

    def _init_over_damped(self, dt: float, omega: float, zeta: float) -> None:
        """Initialize for over-damped response (zeta > 1)."""
        za = -omega * zeta
        zb = omega * math.sqrt(zeta * zeta - 1.0)
        z1 = za - zb
        z2 = za + zb

        e1 = math.exp(z1 * dt)
        e2 = math.exp(z2 * dt)

        inv_two_zb = 1.0 / (2.0 * zb)

        e1_over_two_zb = e1 * inv_two_zb
        e2_over_two_zb = e2 * inv_two_zb

        z1_e1 = z1 * e1_over_two_zb
        z2_e2 = z2 * e2_over_two_zb

        self.pos_pos_coef = e1_over_two_zb * z2 - z2_e2 + e2
        self.pos_vel_coef = -e1_over_two_zb + e2_over_two_zb

        self.vel_pos_coef = (z1_e1 - z2_e2 + e2) * z2
        self.vel_vel_coef = -z1_e1 + z2_e2

    def _init_under_damped(self, dt: float, omega: float, zeta: float) -> None:
        """Initialize for under-damped response (zeta < 1)."""
        omega_zeta = omega * zeta
        alpha = omega * math.sqrt(1.0 - zeta * zeta)

        exp_term = math.exp(-omega_zeta * dt)
        cos_term = math.cos(alpha * dt)
        sin_term = math.sin(alpha * dt)

        inv_alpha = 1.0 / alpha

        exp_sin = exp_term * sin_term
        exp_cos = exp_term * cos_term
        exp_omega_sin_over_alpha = exp_term * omega_zeta * sin_term * inv_alpha

        self.pos_pos_coef = exp_cos + exp_omega_sin_over_alpha
        self.pos_vel_coef = exp_sin * inv_alpha

        self.vel_pos_coef = -exp_sin * alpha - omega_zeta * exp_omega_sin_over_alpha
        self.vel_vel_coef = exp_cos - exp_omega_sin_over_alpha

    def _init_critically_damped(self, dt: float, omega: float) -> None:
        """Initialize for critically-damped response (zeta = 1)."""
        exp_term = math.exp(-omega * dt)
        time_exp = dt * exp_term
        time_exp_freq = time_exp * omega

        self.pos_pos_coef = time_exp_freq + exp_term
        self.pos_vel_coef = time_exp

        self.vel_pos_coef = -omega * time_exp_freq
        self.vel_vel_coef = -time_exp_freq + exp_term

    def update(
        self,
        pos: float,
        vel: float,
        equilibrium_pos: float,
    ) -> tuple[float, float]:
        """Update position and velocity toward equilibrium.

        Args:
            pos: Current position
            vel: Current velocity
            equilibrium_pos: Target/equilibrium position

        Returns:
            Tuple of (new_position, new_velocity)
        """
        # Work in equilibrium-relative space
        old_pos = pos - equilibrium_pos
        old_vel = vel

        # Apply transformation
        new_pos = (
            old_pos * self.pos_pos_coef + old_vel * self.pos_vel_coef + equilibrium_pos
        )
        new_vel = old_pos * self.vel_pos_coef + old_vel * self.vel_vel_coef

        return (new_pos, new_vel)


class Projectile:
    """3D projectile motion simulator with constant acceleration (gravity).

    Simulates a projectile or particle under constant acceleration
    (typically gravity). Update the position each frame by calling update().

    Example:
        proj = Projectile(
            fps(60),
            Point(0.0, 0.0, 0.0),     # initial position
            Vector(10.0, 10.0, 0.0),  # initial velocity
            Vector(0.0, -9.81, 0.0),  # acceleration (gravity)
        )
        # Then each frame:
        pos = proj.update()
    """

    def __init__(
        self,
        delta_time: float,
        position: Point,
        velocity: Vector,
        acceleration: Vector,
    ) -> None:
        """Initialize a projectile.

        Args:
            delta_time: Time step per update (use fps(60) for 60 FPS)
            position: Initial 3D position
            velocity: Initial 3D velocity
            acceleration: Constant acceleration (typically gravity = (0, -9.81, 0))
        """
        self.delta_time = delta_time
        self.pos = Point(position.x, position.y, position.z)
        self.vel = Vector(velocity.x, velocity.y, velocity.z)
        self.acc = Vector(acceleration.x, acceleration.y, acceleration.z)

    def update(self) -> Point:
        """Update position and velocity under constant acceleration.

        Returns:
            Current position after update
        """
        # Update velocity: v = v + a * dt
        new_vx = self.vel.x + self.acc.x * self.delta_time
        new_vy = self.vel.y + self.acc.y * self.delta_time
        new_vz = self.vel.z + self.acc.z * self.delta_time
        self.vel = Vector(new_vx, new_vy, new_vz)

        # Update position: p = p + v * dt
        new_px = self.pos.x + self.vel.x * self.delta_time
        new_py = self.pos.y + self.vel.y * self.delta_time
        new_pz = self.pos.z + self.vel.z * self.delta_time
        self.pos = Point(new_px, new_py, new_pz)

        return self.pos
