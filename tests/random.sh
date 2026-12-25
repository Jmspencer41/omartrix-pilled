#!/bin/bash
# Tests for `omartrix random`, in a throwaway HOME with a stub `omarchy`. Run: tests/random.sh
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
T=$(mktemp -d); export HOME="$T/home"; STUB="$T/stub"; mkdir -p "$HOME/.config/omartrix" "$HOME/.config/omarchy/themes/omartrix-pilled" "$STUB"
export STATE="$T/state"; mkdir -p "$STATE"; echo omartrix-pilled >"$STATE/theme"; : >"$STATE/theme-sets"
cat >"$STUB/omarchy" <<'S'
#!/bin/bash
case "$1 $2" in
  "theme current") cat "$STATE/theme" ;;
  "theme set") echo "$3" >>"$STATE/theme-sets" ;;
esac
S
cp "$STUB/omarchy" "$STUB/omarchy-notification-send"; printf '#!/bin/bash\nexit 0\n' >"$STUB/omarchy-notification-send"; chmod +x "$STUB"/*
export PATH="$STUB:$PATH"
O="$HERE/bin/omartrix"; pass=0; fail=0
t() { local n=$1; shift; if out=$("$@" 2>&1); then pass=$((pass+1)); printf '  ok   %s\n' "$n"; else fail=$((fail+1)); printf '  FAIL %s\n       %s\n' "$n" "$out"; fi; }

$O set reactCpu true >/dev/null; $O set cpuGain 3 >/dev/null; $O set fps 30 >/dev/null; $O set message "hello there" >/dev/null; $O set pauseLocked false >/dev/null
for _ in 1 2 3 4 5 6; do $O random --variance 1 --quiet >/dev/null 2>&1; done
t "reactions, performance and the message are kept" test "$($O get reactCpu)/$($O get cpuGain)/$($O get fps)/$($O get message)/$($O get pauseLocked)" = "true/3/30/hello there/false"
t "sliders stay in range" bash -c "$O show | jq -e '.density>=0.4 and .density<=1 and .glow>=0.2 and .glow<=1.6' >/dev/null"
$O set preset katakana >/dev/null; $O set density 0.7 >/dev/null; $O pill green >/dev/null
$O random --variance 1 --lock colors,characters,rain,crt --quiet >/dev/null 2>&1
t "locked groups stay put" test "$($O get preset)/$($O get pill)/$($O get density)" = "katakana/green/0.7"
$O set randomLock colors,characters >/dev/null; for _ in 1 2 3 4 5; do $O random --variance 1 --quiet >/dev/null 2>&1; done
t "locks come from the settings too" test "$($O get preset)/$($O get pill)" = "katakana/green"
$O unset randomLock >/dev/null
$O set glow 0.9 >/dev/null; $O random --variance 1 --quiet >/dev/null 2>&1; $O random --undo >/dev/null 2>&1
t "undo restores the last look" test "$($O get glow)" = 0.9
t "a bad group is refused" bash -c "! $O random --lock nonsense >/dev/null 2>&1"
echo some-other-theme >"$STATE/theme"; : >"$STATE/theme-sets"; for _ in 1 2 3 4; do $O random --variance 1 --quiet >/dev/null 2>&1; done
t "never switches the desktop theme from another theme" test ! -s "$STATE/theme-sets"
echo omartrix-pilled >"$STATE/theme"
$O set randomEvery daily >/dev/null; $O set randomVariance 1 >/dev/null; rm -f "$HOME/.config/omartrix/random-last"; $O set density 0.7 >/dev/null
for _ in 1 2 3; do $O random --scheduled >/dev/null 2>&1; [[ $($O get density) != 0.7 ]] && break; rm -f "$HOME/.config/omartrix/random-last"; done
t "a due schedule changes the look" test "$($O get density)" != 0.7
d1=$($O get density); $O random --scheduled >/dev/null 2>&1; t "and only once a day" test "$($O get density)" = "$d1"
$O set randomEvery off >/dev/null; rm -f "$HOME/.config/omartrix/random-last"; $O random --scheduled >/dev/null 2>&1; t "schedule off changes nothing" test "$($O get density)" = "$d1"

echo; echo "$pass passed, $fail failed"; rm -rf "$T"; exit $((fail > 0))
