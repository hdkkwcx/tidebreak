extends Node
## Game-wide signals. Systems talk through these instead of holding references to each other.

@warning_ignore_start("unused_signal")
signal crime_committed(kind: StringName, position: Vector3, severity: float)
signal noise_made(position: Vector3, radius: float, source: Node)
signal character_died(victim: Node3D, attacker: Node3D)
signal car_on_fire(car: Node3D)
## Somebody came off a motorcycle that the computer rode. The model hangs nowhere; its transform is that in the bike's space.
signal rider_thrown(bike: Node3D, rider: Node3D, way: Vector3, blow: RefCounted)
signal heat_changed(level: int)
signal money_changed(amount: int)
signal district_entered(id: StringName)
signal time_changed(hour: float)
signal weather_changed(kind: StringName)
signal message(text: String, seconds: float)

## A gun went off. Traces come from Ballistics.fire.
@warning_ignore("unused_signal")
signal shot_fired(muzzle: Vector3, traces: Array[Dictionary], weapon: StringName)

## Something small flew off a weapon: a case, a shell or an empty magazine.
@warning_ignore("unused_signal")
signal case_thrown(kind: StringName, from: Transform3D, velocity: Vector3)
