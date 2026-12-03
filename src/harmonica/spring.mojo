"""Spring: damped harmonic oscillator for smooth animation.

Ported from Ryan Juckett's C++ implementation and Charm's Go port.
Reference: https://www.ryanjuckett.com/damped-springs/
"""

from std.math import max, exp, sqrt, cos, sin

# Machine epsilon constant (approximate): smallest positive number where x != x + epsilon
comptime EPSILON: Float64 = 0.0001


def fps(n: Int) -> Float64:
    """Return time delta (in seconds) for a given frame rate.

    Args:
        n: Frames per second (e.g., 60)

    Returns:
        Time delta in seconds (1.0 / n)
    """
    return 1.0 / Float64(n)


struct Spring:
    """A damped harmonic oscillator (spring) for physics-based animation.

    Spring is a value type that caches spring coefficients for efficient
    updating of multiple springs with the same parameters. Create once,
    call update() on each animation frame.

    Damping ratio categories:
    - > 1.0: over-damped (no oscillation, slower settling)
    - = 1.0: critically-damped (fastest settling, no oscillation)
    - < 1.0: under-damped (fastest initial response, oscillates)
    """

    var pos_pos_coef: Float64  # Position coefficient for position
    var pos_vel_coef: Float64  # Velocity coefficient for position
    var vel_pos_coef: Float64  # Position coefficient for velocity
    var vel_vel_coef: Float64  # Velocity coefficient for velocity

    def __init__(
        out self,
        delta_time: Float64,
        angular_frequency: Float64,
        damping_ratio: Float64,
    ):
        """Initialize a spring with the given parameters.

        Args:
            delta_time: Time step per update (use fps(60) for 60 FPS)
            angular_frequency: Oscillation speed (affects speed)
            damping_ratio: Oscillation damping (0=bouncy, 1=critical, >1=overdamped)
        """
        # Clamp parameters to legal ranges
        var omega = max(0.0, angular_frequency)
        var zeta = max(0.0, damping_ratio)

        # If no frequency, spring is static
        if omega < EPSILON:
            self.pos_pos_coef = 1.0
            self.pos_vel_coef = 0.0
            self.vel_pos_coef = 0.0
            self.vel_vel_coef = 1.0
            return

        if zeta > 1.0 + EPSILON:
            # Over-damped
            var za = -omega * zeta
            var zb = omega * sqrt(zeta * zeta - 1.0)
            var z1 = za - zb
            var z2 = za + zb

            var e1 = exp(z1 * delta_time)
            var e2 = exp(z2 * delta_time)

            var inv_two_zb = 1.0 / (2.0 * zb)

            var e1_over_two_zb = e1 * inv_two_zb
            var e2_over_two_zb = e2 * inv_two_zb

            var z1_e1 = z1 * e1_over_two_zb
            var z2_e2 = z2 * e2_over_two_zb

            self.pos_pos_coef = e1_over_two_zb * z2 - z2_e2 + e2
            self.pos_vel_coef = -e1_over_two_zb + e2_over_two_zb

            self.vel_pos_coef = (z1_e1 - z2_e2 + e2) * z2
            self.vel_vel_coef = -z1_e1 + z2_e2
        elif zeta < 1.0 - EPSILON:
            # Under-damped
            var omega_zeta = omega * zeta
            var alpha = omega * sqrt(1.0 - zeta * zeta)

            var exp_term = exp(-omega_zeta * delta_time)
            var cos_term = cos(alpha * delta_time)
            var sin_term = sin(alpha * delta_time)

            var inv_alpha = 1.0 / alpha

            var exp_sin = exp_term * sin_term
            var exp_cos = exp_term * cos_term
            var exp_omega_sin_over_alpha = exp_term * omega_zeta * sin_term * inv_alpha

            self.pos_pos_coef = exp_cos + exp_omega_sin_over_alpha
            self.pos_vel_coef = exp_sin * inv_alpha

            self.vel_pos_coef = -exp_sin * alpha - omega_zeta * exp_omega_sin_over_alpha
            self.vel_vel_coef = exp_cos - exp_omega_sin_over_alpha
        else:
            # Critically damped
            var exp_term = exp(-omega * delta_time)
            var time_exp = delta_time * exp_term
            var time_exp_freq = time_exp * omega

            self.pos_pos_coef = time_exp_freq + exp_term
            self.pos_vel_coef = time_exp

            self.vel_pos_coef = -omega * time_exp_freq
            self.vel_vel_coef = -time_exp_freq + exp_term

    def update(
        self, pos: Float64, vel: Float64, equilibrium_pos: Float64
    ) -> Tuple[Float64, Float64]:
        """Update position and velocity toward equilibrium.

        Args:
            pos: Current position
            vel: Current velocity
            equilibrium_pos: Target position

        Returns:
            Tuple of (new_position, new_velocity)
        """
        # Work in equilibrium-relative space
        var old_pos = pos - equilibrium_pos
        var old_vel = vel

        # Apply transformation
        var new_pos = (
            old_pos * self.pos_pos_coef + old_vel * self.pos_vel_coef + equilibrium_pos
        )
        var new_vel = old_pos * self.vel_pos_coef + old_vel * self.vel_vel_coef

        return (new_pos, new_vel)
