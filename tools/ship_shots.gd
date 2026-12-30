extends SceneTree
## Hosts a session aboard the Jerry-Rig, puts a camera at each of the design pages'
## viewpoints and saves an image of each, or measures how long a frame takes there.
## Run it with tools/ship_shots.sh, which sets the SHOTS_* variables. It doesn't use
## class names, because a -s script compiles before the autoloads exist.

## Name: [where the camera stands, what it looks at]. From ROOMS in
## docs/design/jerry-rig/view.js.
const ROOMS := {
	"bridge": [Vector3(0, 1.6, -7.9), Vector3(0, 1.35, -13)],
	# From the exterior page: "From the bridge".
	"seat": [Vector3(0, 1.86, -9.5), Vector3(0, 1.86, -13)],
	# Not on the design page: along the window, from beside it.
	"window": [Vector3(-3.9, 1.7, -12.9), Vector3(1.5, 1.8, -15.2)],
	# Not on the design page: the desk from the port seat, and each wing from where its user stands.
	"pilot": [Vector3(-0.94, 1.35, -11.2), Vector3(-0.1, 1.2, -13)],
	# Not on the design page: the desk's status screen from the ladder platform, and all three screens.
	"platform": [Vector3(0.6, 5.1, -7.7), Vector3(0, 1.35, -13)],
	"screens": [Vector3(-1.9, 1.75, -9.3), Vector3(1.0, 1.25, -12.6)],
	"wing-port": [Vector3(-1.67, 1.6, -11.56), Vector3(-2.35, 1.05, -12.35)],
	"wing-starboard": [Vector3(1.67, 1.6, -11.56), Vector3(2.35, 1.05, -12.35)],
	"ladder": [Vector3(0.35, 1.6, -11.75), Vector3(-0.35, 3.1, -7.2)],
	"corridor": [Vector3(0, 1.6, 2.35), Vector3(0, 1.42, -4)],
	"artport": [Vector3(-2.05, 1.6, -4.0), Vector3(-6.8, 1.35, -4.7)],
	"artstar": [Vector3(2.05, 1.6, -4.0), Vector3(6.8, 1.35, -4.7)],
	"utility": [Vector3(-2.0, 1.6, 1.35), Vector3(-6.7, 1.05, 0.9)],
	"cargo": [Vector3(5.0, 1.6, -1.45), Vector3(2.7, 1.75, 2.4)],
	"engine": [Vector3(-4.9, 1.7, 5.0), Vector3(-0.2, 2.75, 11.4)],
	"grav": [Vector3(1.0, 1.75, 6.5), Vector3(4.4, 1.55, 5.4)],
	"crewhall": [Vector3(0, 5.1, -6.2), Vector3(0.9, 4.75, 2.6)],
	"obs": [Vector3(-5.9, 5.1, 5.75), Vector3(2.4, 3.5, 8.6)],
	# Not on the design page: the electrical room, its door, and the view from its window.
	"electrical": [Vector3(4.35, 5.1, 6.1), Vector3(6.1, 4.75, 4.4)],
	"electrical-door": [Vector3(0.6, 5.1, 5.6), Vector3(5.0, 4.8, 5.4)],
	"electrical-window": [Vector3(5.1, 5.1, 5.75), Vector3(3.2, 2.9, 11.4)],
	"electrical-below": [Vector3(2.4, 1.7, 10.6), Vector3(5.2, 4.0, 6.4)],
	"crew1": [Vector3(-2.0, 5.1, -3.4), Vector3(-6.4, 4.35, -5.6)],
	"crew2": [Vector3(-2.0, 5.1, 1.7), Vector3(-6.4, 4.35, -0.6)],
	"crew3": [Vector3(2.0, 5.1, -3.4), Vector3(6.4, 4.35, -5.6)],
}
const ROOM_FOV := 68.0
## The same for the Jerry-Rig v2, with a field of view, and where a crewmate stands if
## --crew asks for one: their feet, and how far they're turned (degrees). "pass" and "term"
## are the concept pictures' viewpoints (docs/design/jerry-rig-v2/img/), and "term" is
## mirrored, because this passage has its terminal on the other side.
const V2 := {
	"pass": [Vector3(-4.04, 1.6, 4.4), Vector3(-5.38, 1.2, 0.75), 66.3, Vector3(-4.72, 0, -3.3), 180.0],
	"term": [Vector3(-3.97, 1.62, -5.05), Vector3(-5.4, 1.1, -6.72), 51.5, Vector3(-4.75, 0, -7.05), 62.0],
	"closet": [Vector3(-5.95, 1.6, 1.95), Vector3(-8.0, 1.15, 0.75), 68.0, Vector3(-7.6, 0, 1.0), 180.0],
	"passage-fore": [Vector3(-4.65, 1.6, 9.9), Vector3(-4.65, 1.4, -10), 68.0, Vector3(-4.8, 0, 5.4), 0.0],
	"passage-aft": [Vector3(-4.65, 1.6, -13.3), Vector3(-4.65, 1.4, 6), 68.0, Vector3(-4.5, 0, -6.8), 180.0],
	"ladder": [Vector3(-4.0, 1.6, -6.7), Vector3(-5.3, 2.0, -8.7), 68.0, Vector3(-4.6, 0, -10.0), 0.0],
	"passage-doors": [Vector3(-3.98, 1.6, 7.2), Vector3(-5.5, 1.35, 3.6), 68.0, Vector3(-4.7, 0, 1.0), 0.0],
	"passage-inner": [Vector3(-5.2, 1.6, 4.4), Vector3(-3.8, 1.75, 1.6), 68.0, Vector3(-4.7, 0, -0.5), 0.0],
	# The first is v2_hold.jpg, from up at the fore end. The others are a player's.
	"hold": [Vector3(0.5, 4.95, -6.5), Vector3(-0.05, 2.75, 2.8), 58.0, Vector3(0.6, 0, -1.4), 200.0],
	"hold-fore": [Vector3(0.3, 1.6, -6.2), Vector3(-0.2, 2.6, 6), 68.0, Vector3(1.2, 0, 4.4), 0.0],
	"hold-aft": [Vector3(-2.6, 1.6, 9.8), Vector3(0.8, 2.2, -3), 68.0, Vector3(0, 0, 2), 0.0],
	"gallery": [Vector3(-4.65, 5.1, -6.2), Vector3(-3.6, 4.2, 6), 68.0, Vector3(-4.7, 3.5, 1), 0.0],
	"gallery-starboard": [Vector3(4.5, 5.1, 9.9), Vector3(4.4, 4.7, -4), 68.0, Vector3(4.7, 3.5, 4.5), 180.0],
	"crew-aft": [Vector3(-3.2, 5.1, 11.2), Vector3(3.5, 4.6, 11.7), 68.0, Vector3(2.2, 3.5, 11.6), 270.0],
	"crane": [Vector3(-4.0, 5.1, 2.0), Vector3(0.2, 6.2, 7.4), 60.0, Vector3(4.6, 3.5, 1.9), 270.0],
	"ladder-hold": [Vector3(0.6, 1.6, 6.4), Vector3(2.6, 1.9, 10.4), 68.0, Vector3(1.2, 0, 9.4), 0.0],
	# The cargo lift (#233): up, and the bay and the shaft with it down or on its way.
	"lift": [Vector3(-2.7, 1.65, 3.6), Vector3(0.4, 0.3, 7.6), 68.0, Vector3(2.6, 0, 5.0), 320.0],
	"lift-down": [Vector3(-2.3, 1.75, 5.2), Vector3(0.5, -2.2, 7.9), 72.0, Vector3(2.4, 0, 9.4), 30.0],
	"lift-moving": [Vector3(-2.7, 1.65, 3.6), Vector3(0.4, 0.0, 7.6), 68.0, Vector3(2.6, 0, 5.0), 320.0],
	"bay": [Vector3(-4.9, -4.75, 12.3), Vector3(1.0, -4.9, 6.4), 75.0, Vector3(2.6, -6.35, 9.0), 40.0],
	"bay-up": [Vector3(3.6, -4.75, 2.6), Vector3(-0.3, -3.0, 7.6), 75.0, Vector3(-2.6, -6.35, 8.0), 250.0],
	# The suit room, which is the airlock too, and the comms radio booth.
	"suit": [Vector3(-0.2, 1.6, -16.6), Vector3(0.3, 1.3, -20.5), 80.0, Vector3(1.6, 0, -19.4), 180.0],
	"suit-door": [Vector3(2.6, 1.6, -18.3), Vector3(-3.4, 1.4, -18.6), 68.0, Vector3(-1.2, 0, -19.4), 110.0],
	"suit-aft": [Vector3(-2.6, 1.6, -19.0), Vector3(3.3, 1.3, -17.6), 75.0, Vector3(1.2, 0, -18.6), 90.0],
	"comms": [Vector3(2.95, 1.58, -17.1), Vector3(5.05, 1.35, -17.18), 72.0, Vector3(4.2, 0, -17.1), 180.0],
	# A door that closes by itself, and beyond the ladder the one to the parts store, which doesn't.
	"door-worn": [Vector3(-4.1, 1.6, -5.6), Vector3(-5.6, 1.15, -4.2), 68.0, Vector3(-4.7, 0, -2.0), 0.0],
	"door-plain": [Vector3(-1.1, 1.6, -15.7), Vector3(0.1, 1.15, -13.9), 68.0, Vector3(1.5, 0, -15), 90.0],
	"fore": [Vector3(-4.65, 1.6, -15.2), Vector3(3, 1.4, -15), 68.0, Vector3(0, 0, -15), 0.0],
	"engine": [Vector3(-5.2, 1.6, 13.6), Vector3(1.5, 2.6, 21), 68.0, Vector3(-3, 0, 17), 0.0],
	"engine-deck": [Vector3(0, 5.2, 13.3), Vector3(0, 4.4, 21), 90.0, Vector3(3.0, 3.5, 13.8), 0.0],
	"engine-walk": [Vector3(-2.6, 5.1, 19.2), Vector3(3.4, 4.2, 24), 80.0, Vector3(3.0, 3.5, 13.8), 0.0],
	"engine-station": [Vector3(2.7, 5.1, 17.6), Vector3(6.6, 4.4, 19.0), 75.0, Vector3(-3.0, 3.5, 13.8), 0.0],
	"engine-stern": [Vector3(-2.6, 5.15, 14.9), Vector3(1.0, 3.6, 21), 85.0, Vector3(2.0, 3.5, 13.8), 0.0],
	"observation-doors": [Vector3(0.5, 5.15, 16.2), Vector3(3.8, 5.3, 12.75), 80.0, Vector3(0, 0, 2), 0.0],
	"observation": [Vector3(-5.5, 5.15, 14.4), Vector3(2, 4, 14.5), 85.0, Vector3(1.5, 3.5, 14.0), 90.0],
	# Each ship system in its place.
	"bridge": [Vector3(0, 5.2, -16.7), Vector3(0, 4.7, -22.3), 75.0, Vector3(-2, 3.5, -19), 0.0],
	"bridge-desk": [Vector3(0, 4.5, -23.1), Vector3(0, 4.1, -24.3), 75.0, Vector3(2, 3.5, -19), 0.0],
	"bridge-aft": [Vector3(0, 4.6, -23.2), Vector3(0, 4.9, -16.1), 75.0, Vector3(2, 3.5, -19), 0.0],
	"bridge-pilot": [Vector3(0, 4.5, -22.4), Vector3(0, 4.75, -25.6), 85.0, Vector3(2, 3.5, -19), 0.0],
	"bridge-map": [Vector3(-0.9, 5.1, -18.4), Vector3(-2.95, 4.5, -20.3), 75.0, Vector3(2, 3.5, -19), 0.0],
	"wing-port": [Vector3(-1.67, 4.5, -22.96), Vector3(-2.35, 4.1, -23.75), 75.0, Vector3(2, 3.5, -19), 0.0],
	"book": [Vector3(-3.3, 5.1, -18.6), Vector3(-5.0, 4.9, -19.24), 60.0, Vector3(2, 3.5, -19), 0.0],
	"contracts": [Vector3(3.6, 5.1, -16.9), Vector3(5.8, 4.8, -17.3), 68.0, Vector3(2, 3.5, -19), 0.0],
	"workshop": [Vector3(2.6, 1.65, -7.6), Vector3(-1.2, 1.2, -13), 75.0, Vector3(-1.2, 0, -12.3), 200.0],
	"spares": [Vector3(0, 1.6, -11.4), Vector3(0, 1.2, -13.6), 80.0, Vector3(1.5, 0, -12.4), 0.0],
	"tools": [Vector3(1.0, 1.6, -9.5), Vector3(2.5, 1.4, -7.0), 72.0, Vector3(2.9, 0, -8.2), 180.0],
	"rinse": [Vector3(-1.9, 1.6, -9.3), Vector3(-2.6, 1.1, -7.1), 68.0, Vector3(0, 0, -8), 0.0],
	"engines": [Vector3(0, 2.2, 19.3), Vector3(0, 2.2, 24), 90.0, Vector3(1.6, 0, 22.4), 0.0],
	"tanks": [Vector3(-2.6, 1.6, 14.0), Vector3(0, 1.5, 17.6), 68.0, Vector3(2.4, 0, 16), 0.0],
	"recycler": [Vector3(3.2, 1.6, 15.6), Vector3(5.9, 1.2, 17.0), 68.0, Vector3(4, 0, 18.4), 0.0],
	"air": [Vector3(-6.1, 1.6, 6.0), Vector3(-8.7, 1.0, 4.3), 75.0, Vector3(-7, 0, 5), 0.0],
	"mess": [Vector3(0, 5.1, -9.7), Vector3(-0.6, 4.75, -15), 78.0, Vector3(-0.9, 3.5, -13.4), 180.0],
	"mess-port": [Vector3(-1.2, 5.1, -10.6), Vector3(-6.6, 4.6, -13.2), 75.0, Vector3(-6.0, 3.5, -11.4), 90.0],
	"mess-starboard": [Vector3(0.6, 5.1, -15.4), Vector3(5.8, 4.5, -11.6), 78.0, Vector3(3.0, 3.5, -12.0), 0.0],
	# The rest of the rooms. A crewmate has no place in these, so they stand in the hold.
	"gun": [Vector3(-6, 1.65, -4.1), Vector3(-9.1, 1.35, -3.8), 85.0, Vector3(0, 0, 2), 0.0],
	"shells": [Vector3(-6.3, 1.75, -8.55), Vector3(-7.7, 1.1, -9.9), 90.0, Vector3(0, 0, 2), 0.0],
	"gun-starboard": [Vector3(6, 1.65, -4.1), Vector3(9.1, 1.35, -3.8), 85.0, Vector3(0, 0, 2), 0.0],
	"shells-starboard": [Vector3(7, 1.65, -7.3), Vector3(6.9, 1.35, -10.4), 80.0, Vector3(0, 0, 2), 0.0],
	"cabin-1": [Vector3(-6.15, 5.15, -1.665), Vector3(-9, 4.4, -3.785), 92.0, Vector3(0, 0, 2), 0.0],
	"cabin-2": [Vector3(-6.15, 5.15, 1.025), Vector3(-9, 4.4, 3.145), 92.0, Vector3(0, 0, 2), 0.0],
	"cabin-3": [Vector3(-6.15, 5.15, 11.4), Vector3(-9, 4.4, 9.28), 92.0, Vector3(0, 0, 2), 0.0],
	"cabin-4": [Vector3(6.15, 5.15, -1.665), Vector3(9, 4.4, -3.785), 92.0, Vector3(0, 0, 2), 0.0],
	"cabin-5": [Vector3(6.15, 5.15, 1.025), Vector3(9, 4.4, 3.145), 92.0, Vector3(0, 0, 2), 0.0],
	"cabin-6": [Vector3(6.15, 5.15, 11.4), Vector3(9, 4.4, 9.28), 92.0, Vector3(0, 0, 2), 0.0],
	"wash": [Vector3(5.95, 5.2, -8.05), Vector3(9.45, 4.3, -8.05), 90.0, Vector3(0, 0, 2), 0.0],
	"shower": [Vector3(7.2, 5.1, -7.6), Vector3(8, 4.4, -9.1), 90.0, Vector3(0, 0, 2), 0.0],
	"starboard": [Vector3(4.55, 1.65, -8.2), Vector3(4.75, 1.45, 2), 72.0, Vector3(0, 0, 2), 0.0],
	"starboard-mending": [Vector3(4.1, 1.4, -3.05), Vector3(5.4, 1.15, -1.25), 70.0, Vector3(0, 0, 2), 0.0],
	"stabilizer": [Vector3(5.0, 1.65, 9.4), Vector3(7.9, 1.3, 8.2), 85.0, Vector3(0, 0, 2), 0.0],
	"stabilizer-fore": [Vector3(6.2, 1.65, 6.7), Vector3(7.9, 1.2, 9.0), 85.0, Vector3(0, 0, 2), 0.0],
	"cross-fore": [Vector3(-4.7, 1.65, -14.8), Vector3(1.2, 1.5, -15.2), 75.0, Vector3(0, 0, 2), 0.0],
	"cross-aft": [Vector3(-4.7, 1.65, 11.4), Vector3(1.8, 1.45, 12.1), 75.0, Vector3(0, 0, 2), 0.0],
	"landing": [Vector3(-4.6, 5.15, -7.4), Vector3(1.2, 4.85, -8.5), 75.0, Vector3(0, 0, 2), 0.0],
	"landing-wall": [Vector3(-0.1, 5.05, -7.15), Vector3(0.05, 4.95, -9.05), 76.0, Vector3(0, 0, 2), 0.0],
	"computer": [Vector3(6.1, 1.58, 1.45), Vector3(8.5, 1.32, 1.15), 78.0, Vector3(0, 0, 2), 0.0],
	"coolant": [Vector3(5.98, 1.58, 11.65), Vector3(8.55, 1.22, 11.75), 84.0, Vector3(0, 0, 2), 0.0],
	"store-parts": [Vector3(-6.15, 1.52, -11.3), Vector3(-6.55, 1.4, -13.65), 78.0, Vector3(0, 0, 2), 0.0],
	"store-tools": [Vector3(6.15, 1.52, -11.3), Vector3(6.48, 1.32, -13.6), 78.0, Vector3(0, 0, 2), 0.0],
	"store-air": [Vector3(-5.85, 1.6, 4.7), Vector3(-8.65, 1.4, 4.7), 82.0, Vector3(0, 0, 2), 0.0],
	"store-filters": [Vector3(-5.85, 1.6, 8.6), Vector3(-8.65, 1.4, 8.6), 82.0, Vector3(0, 0, 2), 0.0],
	"store-gas": [Vector3(6.15, 1.65, 3.7), Vector3(8.0, 1.1, 5.8), 85.0, Vector3(0, 0, 2), 0.0],
	"pantry-door": [Vector3(-7.3, 5.1, -7.2), Vector3(-7.2, 5.2, -9.25), 85.0, Vector3(0, 0, 2), 0.0],
	"store-pantry": [Vector3(-7.2, 5.1, -8.95), Vector3(-7.75, 4.9, -7.2), 82.0, Vector3(0, 0, 2), 0.0],
	"store-cables": [Vector3(-5.95, 1.65, 11.65), Vector3(-9, 0.9, 11.65), 90.0, Vector3(0, 0, 2), 0.0],
	"out-hero": [Vector3(-31, 11, -40), Vector3(0, 2.6, -3), 38.0, Vector3(0, 0, 2), 0.0],
	"out-side": [Vector3(-73, 3.6, -0.7), Vector3(0, 3.6, -0.7), 33.0, Vector3(0, 0, 2), 0.0],
	"out-stern": [Vector3(-25, 10, 48), Vector3(0, 3, 12), 36.0, Vector3(0, 0, 2), 0.0],
	"out-top": [Vector3(0, 76, -0.6), Vector3(0.01, 0, -0.6), 36.0, Vector3(0, 0, 2), 0.0],
	"out-nose": [Vector3(-13, 8, -37), Vector3(0, 3.5, -21), 45.0, Vector3(0, 0, 2), 0.0],
	"out-low": [Vector3(-30, -9, -24), Vector3(0, 2, 0), 45.0, Vector3(0, 0, 2), 0.0],
}
## Name: [degrees round the ship from the stern, degrees up, distance, what it looks at].
## From VIEWS in docs/design/jerry-rig-exterior/view.js, but for the starboard side.
const OUTSIDE := {
	"out-bow": [-138.7, 11.5, 41.0, Vector3(0, 3, -1.5)],
	"out-side": [-90.0, 2.9, 46.0, Vector3(0, 3.4, -1.5)],
	"out-starboard": [90.0, 2.9, 46.0, Vector3(0, 3.4, -1.5)],
	"out-front": [-180.0, 3.4, 33.0, Vector3(0, 2.6, -6)],
	"out-window": [-155.8, 6.9, 15.0, Vector3(0, 2, -14.4)],
	"out-stern": [-35.5, 12.6, 42.0, Vector3(0, 3, 1.5)],
	"out-above": [-126.1, 54.4, 46.0, Vector3(0, 3, -1.5)],
}
const OUTSIDE_FOV := 34.0
const SETTLE_FRAMES := 40
const PERF_VIEWS: Array[String] = ["engine", "corridor", "menu"]
const V2_PERF_VIEWS: Array[String] = ["pass", "term", "closet", "passage-fore", "passage-aft", "suit", "suit-door", "suit-aft", "comms",
	"hold", "hold-fore", "hold-aft", "gallery", "gallery-starboard", "crew-aft", "workshop", "spares", "rinse", "tools", "mess", "mess-port", "mess-starboard", "engine", "engine-stern", "observation",
	"gun", "shells", "gun-starboard", "shells-starboard", "cabin-1", "cabin-2", "cabin-3", "cabin-4", "cabin-5", "cabin-6", "wash", "shower", "starboard", "starboard-mending", "cross-fore", "cross-aft", "landing", "landing-wall", "computer", "coolant", "store-parts", "store-tools", "store-air", "store-filters", "store-gas", "stabilizer", "stabilizer-fore", "store-pantry", "store-cables", "lift", "lift-down", "lift-moving", "bay", "bay-up", "out-hero", "out-stern"]
## Doors that are open in these pictures. All others are closed.
const V2_OPEN: Array[Array] = [["port", "breakers_port"], ["suit", "comms"],
	["aft", "coolant"], ["aft", "cables"], ["gun_starboard", "shells_starboard"], ["mess", "pantry"], ["port", "air"], ["starboard", "stabilizer"], ["port", "filters"], ["port", "gun_port"], ["port", "parts"], ["starboard", "computer"], ["starboard", "gas"], ["starboard", "gun_starboard"], ["starboard", "tools"]]
const PERF_WARM_UP_MS := 700
const PERF_MS := 3000
## macOS won't show more than 120 frames a second, even without vsync. So the view is
## drawn this many more times each frame, and the time divided by all of them.
const PERF_COPIES := 24

var _views: Array[String] = []
var _next := -1
var _frame := 0
var _wait := 0
var _camera: Camera3D
var _alarm := OS.get_environment("SHOTS_LIGHT") == "alarm"
var _perf := OS.get_environment("SHOTS_PERF") == "1"
var _started_ms := 0
var _frames := 0
var _copies: Array[Camera3D] = []
var _v2 := OS.get_environment("SHOTS_WORLD") == "jerry_rig_v2"
var _crew: Node3D


func _initialize() -> void:
	var known: Array = V2.keys() if _v2 else ROOMS.keys() + OUTSIDE.keys() + ["menu"]
	var wanted := OS.get_environment("SHOTS_VIEWS")
	for view: String in wanted.split(",") if wanted else ((V2_PERF_VIEWS if _v2 else PERF_VIEWS) if _perf else known):
		if not known.has(view):
			printerr("Unknown view '%s'. Known: %s" % [view, ", ".join(known)])
			quit(1)
			return
		_views.append(view)
	change_scene_to_file("res://scenes/main.tscn")


func _process(delta: float) -> bool:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_frame += 1
	if _views.is_empty():
		return false
	if _frame == 10 and root.get_node("Network").host(OS.get_environment("PORT").to_int()) != OK:
		quit(1)
		return true
	if _frame < 60:
		return false
	if _camera == null:
		_camera = Camera3D.new()
		root.add_child(_camera)
		if _perf:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			Engine.max_fps = 0
			_add_copies()
		if _v2:
			_set_up_v2()
		if _alarm:
			get_first_node_in_group("ship_systems").host_fail()
			_wait = 90
	for layer: CanvasLayer in root.find_children("*", "CanvasLayer", true, false):
		layer.process_mode = Node.PROCESS_MODE_DISABLED  # The HUD shows itself each frame.
		layer.visible = false
	for label: Label3D in root.find_children("StateLabel", "Label3D", true, false):
		label.transparency = 1.0
	for player: Node3D in root.get_node("Main/Players").get_children():
		player.visible = false
	if _crew:
		_crew.tick(delta, "stand")
	if _v2:
		_open_doors()  # They close again by themselves.
	if _wait > 0:
		_wait -= 1
		return false
	if _next >= 0 and not (_measured() if _perf else _saved()):
		return false
	_next += 1
	if _next == _views.size():
		quit()
		return true
	_look(_views[_next])
	return false


func _open_doors() -> void:
	var doors := root.get_node("Main/World/Doors")
	for pair: Array in V2_OPEN:
		var number: int = doors.number_of(pair[0], pair[1])
		if not doors.is_open(number):
			doors.host_set(number, true)


func _set_up_v2() -> void:
	var paint := OS.get_environment("SHOTS_PAINT")  # The hull in a paint from assets/shop/.
	if paint:
		call_group("v2_hulls", "repaint", load("res://assets/shop/%s.tres" % paint).colors)
	_open_doors()
	_wait = 40
	var species := OS.get_environment("SHOTS_CREW")
	if species:
		_crew = load("res://scripts/player/crew_body.gd").new()
		_crew.set_look(load("res://scripts/player/crew_look.gd").sanitize({"number": 7, "name": "Moss", "suit_color": "olive", "trim_color": "white", "species": species}))
		_crew.pivot = Vector3(0, 1.6, 0)
		_crew.floats = false
		root.add_child(_crew)


func _look(view: String) -> void:
	if _v2:
		# Where the cargo lift is for this view: up, down, or partway on its way up.
		var lift := root.get_node("Main/World/CargoLift")
		if view == "lift-moving":
			lift._apply_state.rpc(3, 6.35, 0.0, 6.2)
		elif view in ["lift-down", "bay"]:
			lift._apply_state.rpc(1, 6.35, 6.35, 0.0)
		elif view == "bay-up":
			lift._apply_state.rpc(3, 6.35, 0.0, 2.5)
		else:
			lift._apply_state.rpc(0, 0.0, 0.0, 0.0)
		var from: Array = V2[view]
		_camera.fov = from[2]
		_camera.look_at_from_position(from[0], from[1])
		if _crew:
			_crew.position = from[3]
			_crew.rotation.y = deg_to_rad(from[4])
	elif ROOMS.has(view):
		_camera.fov = ROOM_FOV
		_camera.look_at_from_position(ROOMS[view][0], ROOMS[view][1])
	elif OUTSIDE.has(view):
		var from: Array = OUTSIDE[view]
		var out := Vector3.BACK.rotated(Vector3.LEFT, deg_to_rad(from[1])).rotated(Vector3.UP, deg_to_rad(from[0]))
		_camera.fov = OUTSIDE_FOV
		_camera.look_at_from_position(from[3] + out * from[2], from[3])
	else:
		_camera.fov = root.get_node("Main/MenuCamera").fov
		_camera.global_transform = root.get_node("Main/World/ExteriorView").global_transform
	_camera.current = true
	for copy in _copies:
		copy.fov = _camera.fov
		copy.global_transform = _camera.global_transform
	_wait = 0 if _perf else SETTLE_FRAMES
	_started_ms = Time.get_ticks_msec()
	_frames = 0


## In an alarm, wait for the red lights to be at their brightest (they pulse once
## a second), so every picture shows the same moment.
func _saved() -> bool:
	if _alarm and absf(fposmod(Time.get_ticks_msec() / 1000.0, 1.0) - 0.25) > 0.03:
		return false
	var path := "%s/%s.png" % [OS.get_environment("SHOTS_OUT"), _views[_next]]
	if root.get_texture().get_image().save_png(path) == OK:
		print("SHOT %s" % path)
	return true


func _measured() -> bool:
	var ms := Time.get_ticks_msec() - _started_ms
	if ms < PERF_WARM_UP_MS:
		return false
	_frames += 1
	if ms < PERF_WARM_UP_MS + PERF_MS:
		return false
	print("PERF %-14s %.2f ms a view, %d draw calls, %d triangles" % [_views[_next],
		float(ms - PERF_WARM_UP_MS) / _frames / (PERF_COPIES + 1),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME) / (PERF_COPIES + 1),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / (PERF_COPIES + 1)])
	return true


func _add_copies() -> void:
	for i in PERF_COPIES:
		var view := SubViewport.new()
		view.size = root.size
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		view.positional_shadow_atlas_size = root.positional_shadow_atlas_size
		# V2View's shadow slots too, or lamps take them from each other here and not in the game.
		for quarter in 4:
			view.set_positional_shadow_atlas_quadrant_subdiv(quarter, root.get_positional_shadow_atlas_quadrant_subdiv(quarter))
		view.msaa_3d = root.msaa_3d
		view.world_3d = root.world_3d
		root.add_child(view)
		_copies.append(Camera3D.new())
		view.add_child(_copies[i])
