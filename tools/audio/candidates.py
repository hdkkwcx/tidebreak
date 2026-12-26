"""Sounds the user has yet to choose between. Only listen.py imports this."""
import engines
from catalogue import sound
from dsp import *
from engines import _roar, loop

engines.SPECS["eight"] = dict(
    name="Large eight", rpms=[800, 1450, 2500, 3800, 5400, 7000], base=2400, idle=800, redline=7500,
    offsets=[0, .125, .25, .375, .5, .625, .75, .875], uneven=.24, width=.032, jitter=.04, knock=0.0, whistle=0.0,
    pipe=[(56, .08, 1.2), (112, .06, 1.1), (190, .05, 1.0), (310, .036, .85), (500, .026, .7), (800, .018, .5), (1300, .012, .32), (2150, .008, .18)],
    intake=(220, 760, .7), ticks=.14, push=2.5, dark=4000)
_spec = engines.SPECS["eight"]
engines.CHARACTERS["eight"] = dict(name=_spec["name"], idle=_spec["idle"], redline=_spec["redline"], base=_spec["base"], rpms=_spec["rpms"],
                                   layers=[dict(load=f"engine_eight_load_{k}", coast=f"engine_eight_coast_{k}") for k in range(6)])
for _k, _rpm in enumerate(_spec["rpms"]):
    for _name, _load in (("load", 1.0), ("coast", 0.12)):
        sound(f"engine_eight_{_name}_{_k}", "engine", loop=True, stretch=_rpm / _spec["base"])(loop("eight", _rpm, _load))


def ride(deep):
    def make(r, i):
        from catalogue import SOUNDS
        out = silence(6.5)
        add(out, SOUNDS["rocket_light"].render(0), 0, .8)
        burn = _roar(r, count(4.4))
        if deep:
            burn = shelf(lp(burn, 1500, 1), 130, 7, high=False)
        add(out, burn / np.std(burn) * .16 * curve(4.4, [(0, 0), (.15, 0), (.35, 1), (4.15, 1), (4.4, 0)]), .1)
        add(out, SOUNDS["rocket_stop"].render(0), 4.3, .5)
        return out
    return make


sound("rocket_ride", "impact")(ride(False))
sound("rocket_ride_deep", "impact")(ride(True))
