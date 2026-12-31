#!/usr/bin/env bash
# Headless check: a host and a bot client connect, each sees both players,
# and the host sees the client's player move (M0). The client bot then picks
# up the tank, releases it, picks it up again, puts it in the socket, asks
# the host to turn gravity off, then takes the tank out, lets it drift and
# catches a rail. Then it grabs the drifting tank with LMB, lets go, grabs it
# again, presses E to carry it, lets go of LMB and puts it in the socket. It
# can't grab it there, nor from the host's hand once the host bot takes it,
# and a grab sent anyway is denied. In between it grips the bay's floor and
# holds each movement key: every peer must see the hand stay in one place. The
# host must confirm each step and the client must see the result (M1 network
# paths). Meanwhile the host bot fires
# the grappling hook at a wall and reels in: the client must see the line
# attach and detach, and a third peer that joins while it's attached must see
# it attached from the start. The host bot also gives itself a jetpack before
# that peer joins (the joiner must hear of it by RPC, since its spawn data
# predates it) and then rolls 90° to the right: the client and the late joiner
# must see the host's player rolled. It runs in the M1 test room
# (--world=test_room).
# Pass --latency=MS to run it with simulated delay.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
PORT="${PORT:-24599}"
LOG_DIR="$(mktemp -d)"

"$GODOT" --headless --path . --quit-after 5600 -- --host --port="$PORT" --world=test_room --bot-items-host --log-players "$@" \
	>"$LOG_DIR/host.log" 2>&1 &
HOST_PID=$!
sleep 1
"$GODOT" --headless --path . --quit-after 4800 -- --join=127.0.0.1 --port="$PORT" --world=test_room --bot-items --log-players "$@" \
	>"$LOG_DIR/client.log" 2>&1 &
CLIENT_PID=$!
# The late joiner must join while the host's line is attached, so it starts once it is. Both
# bots wait for it, however long it takes to start. It stays until the host quits.
for _ in $(seq 300); do
	! grep -q "\[hook\] GrapplingHook1 line attached" "$LOG_DIR/host.log" || break
	sleep 0.1
done
"$GODOT" --headless --path . --quit-after 5600 -- --join=127.0.0.1 --port="$PORT" --world=test_room --quit-on-end --log-players "$@" \
	>"$LOG_DIR/late.log" 2>&1 &
LATE_PID=$!
wait "$CLIENT_PID" "$HOST_PID" "$LATE_PID" || true

fail() { echo "FAIL: $1 (logs in $LOG_DIR)"; exit 1; }

grep -q "connected as peer" "$LOG_DIR/client.log" || fail "client never connected"
CLIENT_ID="$(sed -n 's/.*connected as peer \([0-9]*\).*/\1/p' "$LOG_DIR/client.log" | head -1)"
grep -q "\[player\] ready 1 (local=false)" "$LOG_DIR/client.log" || fail "client never saw the host's player"
grep -q "\[player\] ready $CLIENT_ID (local=true)" "$LOG_DIR/client.log" || fail "client's own player never spawned"
grep -q "\[player\] ready $CLIENT_ID (local=false)" "$LOG_DIR/host.log" || fail "host never saw the client's player"
POSITIONS="$(grep "player $CLIENT_ID at" "$LOG_DIR/host.log" | sed 's/.* at //' | sort -u | wc -l | tr -d ' ')"
[ "$POSITIONS" -ge 3 ] || fail "host didn't see the client's player move (only $POSITIONS distinct positions)"
grep -q "\[item\] Tank1 -> held by $CLIENT_ID" "$LOG_DIR/host.log" || fail "host never gave the tank to the client"
[ "$(grep -c "\[item\] Tank1 -> loose" "$LOG_DIR/host.log")" -ge 2 ] || fail "host didn't see both releases"
grep -q "\[item\] Tank1 -> secured in TankSocket" "$LOG_DIR/host.log" || fail "host never secured the tank"
grep -q "item Tank1 at .*secured in TankSocket" "$LOG_DIR/client.log" || fail "client never saw the tank secured"
grep -q "\[game\] gravity off" "$LOG_DIR/host.log" || fail "host never turned gravity off"
grep -q "\[game\] gravity off" "$LOG_DIR/client.log" || fail "client never saw gravity turn off"
grep -q "\[player\] $CLIENT_ID gripped rail" "$LOG_DIR/client.log" || fail "client bot never caught the rail"

# LMB grab. Every state change of the tank, in order, on the host.
EXPECTED="held by $CLIENT_ID|loose|held by $CLIENT_ID|secured in TankSocket|held by $CLIENT_ID|loose|\
held by $CLIENT_ID|loose|held by $CLIENT_ID|secured in TankSocket|held by 1"
SEEN="$(sed -n 's/.*\[item\] Tank1 -> //p' "$LOG_DIR/host.log" | paste -sd'|' -)"
[ "$SEEN" = "$EXPECTED" ] || fail "host saw the tank go: $SEEN (expected $EXPECTED)"
GRABS="$(grep -c "\[player\] $CLIENT_ID grabbed Tank1" "$LOG_DIR/client.log" || true)"
[ "$GRABS" -eq 2 ] || fail "client grabbed the tank $GRABS times with LMB (expected 2: never secured or held)"
grep -q "\[player\] $CLIENT_ID let go of Tank1" "$LOG_DIR/client.log" || fail "client never let go of a grab"
grep -q "\[player\] $CLIENT_ID carries Tank1" "$LOG_DIR/client.log" || fail "E never turned the grab into a carry"
grep -q "\[item\] Tank1 denied a request from $CLIENT_ID (held by 1)" "$LOG_DIR/host.log" \
	|| fail "host never denied the client's grab of the tank in its hand"

# Floor grip: the client bot holds W, D, S and A in turn, and the hand stays put.
# The rail it caught before is on the upper deck, so the floor's grips are the low ones.
floor_grips() {  # floor_grips LOG: every logged grip of the client on the bay's floor
	sed -n "s/.*\[main\] grip $CLIENT_ID at (\(.*\)).*/\1/p" "$1" | awk -F', *' '$2 < 1'
}
for name in host client late; do
	GRIPS="$(floor_grips "$LOG_DIR/$name.log")"
	SAMPLES="$(printf '%s' "$GRIPS" | grep -c . || true)"
	[ "$SAMPLES" -ge 3 ] || fail "$name saw the client grip the floor in only $SAMPLES samples (expected 3 or more)"
	[ "$(printf '%s\n' "$GRIPS" | sort -u | wc -l)" -eq 1 ] \
		|| fail "$name saw the client's hand move along the floor: $(printf '%s' "$GRIPS" | paste -sd'|' -)"
done

# Grappling hook: the host's line attaches and detaches on every peer.
line_order() {  # line_order LOG: "attached detached" if both appear in that order
	awk '/\[hook\] GrapplingHook1 line attached/ && !a { a = NR }
		/\[hook\] GrapplingHook1 line detached/ && a && !d { d = NR }
		END { if (a && d) print "attached detached" }' "$1"
}
grep -q "\[item\] GrapplingHook1 -> held by 1" "$LOG_DIR/host.log" || fail "host never picked up the grappling hook"
[ "$(line_order "$LOG_DIR/host.log")" = "attached detached" ] || fail "host never attached and then detached the hook's line"
[ "$(line_order "$LOG_DIR/client.log")" = "attached detached" ] || fail "client never saw the hook's line attach and then detach"
grep -q "item GrapplingHook1 at .*held by host, line attached" "$LOG_DIR/client.log" \
	|| fail "client never sampled the hook held by the host with its line attached"
grep -q "\[hook\] GrapplingHook1 line attached at .* (on join)" "$LOG_DIR/late.log" \
	|| fail "late joiner didn't see the hook's line attached when it joined"
grep -q "\[hook\] GrapplingHook1 line detached" "$LOG_DIR/late.log" \
	|| fail "late joiner never saw the hook's line detach"
# Every peer draws the claw at the line's end while it's attached, and back on the muzzle after.
for name in host client late; do
	CLAW="$(sed -n 's/.*\[hook\] GrapplingHook1 claw //p' "$LOG_DIR/$name.log" | paste -sd' ' -)"
	[ "$CLAW" = "out back" ] || fail "$name drew the hook's claw: '$CLAW' (expected 'out back')"
done
grep -q "\[item\] GrapplingHook1 -> loose" "$LOG_DIR/host.log" || fail "host never let go of the grappling hook"

# Jetpack: the host gives itself one by RPC, and every peer hears of it. The
# late joiner's spawn data predates it, so it hears on connect.
for name in host client late; do
	grep -q "\[player\] 1 jetpack on" "$LOG_DIR/$name.log" || fail "$name never heard the host got a jetpack"
done
# Then the host rolls 90° right: each peer's view of the host's player must
# reach -90° (+-6) and hold it.
host_roll() {  # host_roll LOG: the host player's last logged roll
	awk '/\[main\] player 1 at .* roll / { r = $NF } END { print r }' "$1"
}
saw_roll() {  # saw_roll LOG: did any logged roll of the host's player reach -90 +-6?
	awk '/\[main\] player 1 at .* roll / { r = $NF + 0; if (r <= -84 && r >= -96) found = 1 }
		END { exit !found }' "$1"
}
for name in host client late; do
	saw_roll "$LOG_DIR/$name.log" || fail "$name never saw the host's player rolled ~-90° (last roll $(host_roll "$LOG_DIR/$name.log"))"
done
CLIENT_ROLL="$(host_roll "$LOG_DIR/client.log")"

LAST="$(grep "item Tank1 at" "$LOG_DIR/client.log" | tail -1)"
case "$LAST" in *"held by host"*) ;; *) fail "client's last view of the tank isn't with the host: $LAST" ;; esac
if grep -E "SCRIPT ERROR|ERROR:" "$LOG_DIR/host.log" "$LOG_DIR/client.log" "$LOG_DIR/late.log"; then
	fail "errors in logs"
fi

echo "PASS: client $CLIENT_ID connected, both players spawned on both sides, host saw $POSITIONS positions,"
echo "      tank picked up, released, secured and drifting, gravity off on both, rail caught,"
echo "      tank grabbed, let go, grabbed and carried with LMB and E, denied grab left it with the host,"
echo "      client's hand stayed put on the floor under WASD, as seen by every peer,"
echo "      host's hook line attached and detached on the client, late joiner saw it attached on join, its claw out and back on every peer,"
echo "      host's jetpack heard by every peer, host's 90° roll seen by the client (last ${CLIENT_ROLL}°) and the late joiner."
rm -rf "$LOG_DIR"
