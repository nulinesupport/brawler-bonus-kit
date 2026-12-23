extends RefCounted
## Where the body wants to be. Local measure: x toward the tub, y UP, 0 at the floor under the fighter.
## hip, chest (line of the shoulders), head (middle), fh / nh = far and near hand (the far one is in front on the rope),
## nf / ff = ankles of the near and far foot, tilt = head, na / fa = feet (positive: toes down). The piece follows these points with springs.

const HOLD := {"hip": Vector2(-20, 68), "chest": Vector2(-43, 113), "head": Vector2(-50, 145), "tilt": -0.12, "fh": Vector2(32, 106), "nh": Vector2(3, 104),
	"nf": Vector2(29, 9), "ff": Vector2(-7, 9), "na": -0.12, "fa": 0.0, "arch": 2.0}
const REACH := {"hip": Vector2(-10, 72), "chest": Vector2(-26, 118), "head": Vector2(-26, 150), "tilt": 0.05, "fh": Vector2(42, 107), "nh": Vector2(14, 105),
	"nf": Vector2(29, 9), "ff": Vector2(-7, 9), "na": 0.0, "fa": 0.0, "arch": -2.0}
const HEAVE := {"hip": Vector2(-46, 46), "chest": Vector2(-83, 76), "head": Vector2(-99, 101), "tilt": -0.5, "fh": Vector2(-14, 88), "nh": Vector2(-44, 82),
	"nf": Vector2(31, 10), "ff": Vector2(2, 9), "na": -0.45, "fa": -0.1, "arch": 5.0}
const SLIP := {"hip": Vector2(-6, 48), "chest": Vector2(-10, 97), "head": Vector2(4, 127), "tilt": 0.3, "fh": Vector2(56, 100), "nh": Vector2(30, 99),
	"nf": Vector2(44, 9), "ff": Vector2(-34, 12), "na": -0.3, "fa": 0.5, "arch": -6.0}
const TELL := {"hip": Vector2(-10, 77), "chest": Vector2(-20, 126), "head": Vector2(-18, 159), "tilt": 0.1, "fh": Vector2(38, 110), "nh": Vector2(12, 108),
	"nf": Vector2(24, 9), "ff": Vector2(-10, 9), "na": 0.0, "fa": 0.0, "arch": 3.0}
const RELEASE := {"hip": Vector2(6, 76), "chest": Vector2(17, 124), "head": Vector2(27, 155), "tilt": 0.18, "fh": Vector2(77, 112), "nh": Vector2(54, 112),
	"nf": Vector2(30, 9), "ff": Vector2(-18, 15), "na": 0.0, "fa": 0.6, "arch": 2.0}
const TUMBLE := {"hip": Vector2(-46, 17), "chest": Vector2(-88, 42), "head": Vector2(-107, 66), "tilt": -0.6, "fh": Vector2(-34, 96), "nh": Vector2(-62, 100),
	"nf": Vector2(14, 66), "ff": Vector2(-4, 48), "na": -0.7, "fa": -0.5, "arch": -5.0}
const SIT := {"hip": Vector2(-44, 17), "chest": Vector2(-66, 62), "head": Vector2(-66, 94), "tilt": 0.1, "fh": Vector2(-10, 60), "nh": Vector2(-86, 12),
	"nf": Vector2(28, 11), "ff": Vector2(12, 11), "na": -0.7, "fa": -0.5, "arch": -5.0}
const BRINK := {"hip": Vector2(-36, 56), "chest": Vector2(-72, 90), "head": Vector2(-84, 119), "tilt": -0.3, "fh": Vector2(2, 100), "nh": Vector2(-28, 96),
	"nf": Vector2(30, 38), "ff": Vector2(2, 9), "na": -1.0, "fa": -0.1, "arch": 4.0}
const CHEER := {"hip": Vector2(-2, 84), "chest": Vector2(0, 133), "head": Vector2(3, 166), "tilt": -0.2, "fh": Vector2(34, 184), "nh": Vector2(-28, 188),
	"nf": Vector2(14, 9), "ff": Vector2(-14, 9), "na": 0.0, "fa": 0.0, "arch": 4.0}
const TEETER := {"hip": Vector2(-8, 72), "chest": Vector2(2, 120), "head": Vector2(10, 151), "tilt": 0.2, "fh": Vector2(54, 150), "nh": Vector2(-46, 160),
	"nf": Vector2(4, 9), "ff": Vector2(-4, 9), "na": 0.35, "fa": 0.35, "arch": 6.0}
## In the air, measured from the hip.
const FLOP := {"hip": Vector2(0, 0), "chest": Vector2(4, 50), "head": Vector2(12, 82), "tilt": -0.35, "fh": Vector2(60, 66), "nh": Vector2(-50, 78),
	"nf": Vector2(34, -70), "ff": Vector2(-32, -72), "na": 0.6, "fa": 0.6, "arch": 5.0}
