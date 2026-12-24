"""Registry of every sound: recipe, category and how the game plays it. build.py renders it and writes bank.json."""
import zlib
from dataclasses import dataclass, field
from typing import Callable

import numpy as np

# level: loudest-100-ms loudness for one-shots, integrated LUFS for loops.
# unit: distance in metres at which the sound has its full level. reach: beyond this it is not played.
# voices: how many copies of one id may sound at once. pitch: random variation, as a fraction.
CATEGORIES = {
    "step":      dict(level=-26, bus="Effects", volume=4, unit=3.0, reach=35, voices=6, pitch=0.05, priority=1),
    "foley":     dict(level=-22, bus="Effects", volume=-1, unit=4.0, reach=45, voices=4, pitch=0.04, priority=2),
    "melee":     dict(level=-16, bus="Effects", volume=-3, unit=5.0, reach=50, voices=4, pitch=0.06, priority=3),
    "impact":    dict(level=-14, bus="Effects", volume=-2, unit=8.0, reach=140, voices=5, pitch=0.07, priority=3),
    "gun":       dict(level=-11, bus="Effects", volume=0, unit=14.0, reach=260, voices=6, pitch=0.03, priority=5),
    "gun_far":   dict(level=-16, bus="Effects", volume=0, unit=90.0, reach=900, voices=5, pitch=0.04, priority=4),
    "signal":    dict(level=-16, bus="Effects", volume=-3, unit=12.0, reach=320, voices=4, pitch=0.01, priority=4),
    "engine":    dict(level=-18, bus="Effects", volume=0, unit=7.0, reach=130, voices=8, pitch=0.0, priority=3),
    "machine":   dict(level=-20, bus="Effects", volume=0, unit=6.0, reach=90, voices=4, pitch=0.02, priority=2),
    "spot":      dict(level=-20, bus="Ambience", volume=0, unit=20.0, reach=500, voices=3, pitch=0.05, priority=1),
    "ambience":  dict(level=-26, bus="Ambience", volume=-4, unit=1.0, reach=0, voices=1, pitch=0.0, priority=5),
    "interface": dict(level=-20, bus="Interface", volume=0, unit=1.0, reach=0, voices=3, pitch=0.0, priority=5),
    "music":     dict(level=-16, bus="Music", volume=0, unit=1.0, reach=0, voices=1, pitch=0.0, priority=5),
}


@dataclass
class Sound:
    id: str
    category: str
    make: Callable
    variations: int = 1
    loop: bool = False
    ogg: bool = False
    options: dict = field(default_factory=dict)

    def render(self, index):
        rng = np.random.default_rng([zlib.crc32(self.id.encode()), index])
        return np.asarray(self.make(rng, index), float)


SOUNDS: dict[str, Sound] = {}


def sound(id, category, variations=1, loop=False, ogg=False, **options):
    """Registers `make(rng, variation) -> samples`. Options override the category's playback values."""
    def register(make):
        assert id not in SOUNDS, id
        SOUNDS[id] = Sound(id, category, make, variations, loop, ogg or category in ("spot", "gun_far"), options)
        return make
    return register
