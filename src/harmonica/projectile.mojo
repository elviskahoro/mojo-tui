"""Projectile: 3D projectile/particle simulation with gravity."""


struct Vector:
    """3D velocity or acceleration vector."""

    var x: Float64
    var y: Float64
    var z: Float64

    def __init__(out self, x: Float64, y: Float64, z: Float64):
        self.x = x
        self.y = y
        self.z = z


struct Point:
    """3D position in space."""

    var x: Float64
    var y: Float64
    var z: Float64

    def __init__(out self, x: Float64, y: Float64, z: Float64):
        self.x = x
        self.y = y
        self.z = z


struct Projectile:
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

    var delta_time: Float64
    var pos: Point
    var vel: Vector
    var acc: Vector

    def __init__(
        out self,
        delta_time: Float64,
        position: Point,
        velocity: Vector,
        acceleration: Vector,
    ):
        """Initialize a projectile.

        Args:
            delta_time: Time step per update (use fps(60) for 60 FPS)
            position: Initial 3D position
            velocity: Initial 3D velocity
            acceleration: Constant acceleration (typically gravity)
        """
        self.delta_time = delta_time
        self.pos = Point(position.x, position.y, position.z)
        self.vel = Vector(velocity.x, velocity.y, velocity.z)
        self.acc = Vector(acceleration.x, acceleration.y, acceleration.z)

    def update(mut self) -> Point:
        """Update position and velocity under constant acceleration.

        Returns:
            Current position after update
        """
        # Update velocity: v = v + a * dt
        self.vel.x += self.acc.x * self.delta_time
        self.vel.y += self.acc.y * self.delta_time
        self.vel.z += self.acc.z * self.delta_time

        # Update position: p = p + v * dt
        self.pos.x += self.vel.x * self.delta_time
        self.pos.y += self.vel.y * self.delta_time
        self.pos.z += self.vel.z * self.delta_time

        return Point(self.pos.x, self.pos.y, self.pos.z)
