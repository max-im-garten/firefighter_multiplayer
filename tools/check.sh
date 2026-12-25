#!/bin/sh
# All tests, without a window. Prints only what matters. Exit code 1 if something fails.
cd "$(dirname "$0")/.." || exit 1
exec 9> /tmp/hold-the-hose-check.lock; flock 9 # two checks at once would take each other's network port
out=$(mktemp -d); godot --headless --path . --import > "$out/import" 2>&1
grep -E "SCRIPT ERROR|Parse Error" -A2 "$out/import" && exit 1
run() { name=$1; shift; timeout 100 godot --headless --path . "$@" > "$out/$name" 2>&1; echo $? > "$out/$name.code"; }
run smoke -- --script=smoke &
run snd -s tests/snd_test.gd &
run rules -- --script=rules --level=hose &
run train --fixed-fps 60 -- --script=train --level=hose --seed=1 &
run host -- --script=net_test --role=host --level=hose &
run a -- --script=net_test --role=a &
run b -- --script=net_test --role=b &
wait
run kit -- --script=kit &
run hose --fixed-fps 60 -- --script=hose_lab --level=hose &
run stage --fixed-fps 60 -- --script=stage --level=stage &
run stagehost -- --script=stage_net --role=stagehost --level=stage &
run guest -- --script=stage_net --role=guest &
wait
bad=0
for n in smoke snd rules train host a b kit hose stage stagehost guest; do
	if [ "$(cat "$out/$n.code")" != 0 ] || grep -qE "SCRIPT ERROR|FAIL|STUCK" "$out/$n"; then echo "FAILED: $n"; grep -E "SCRIPT ERROR|FAIL|STUCK|  at:|does not work" "$out/$n" | head -20; bad=1; else echo "ok: $n"; fi
done
[ -n "$VERBOSE" ] && cat "$out/train" "$out/host" "$out/a" "$out/b"
exit $bad
