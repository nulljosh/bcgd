#!/bin/zsh
# Takes fresh Doorstock iPhone screenshots on the simulator with demo data, into img/.
# Usage: ./shots.sh /path/to/BCGD.app   (a Debug simulator build)
set -e
cd "${0:A:h}"
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
APP=$1; BID=com.joshuatrommel.bcgd
# Uses the booted simulator if there is one (booting from a shell fails on this Mac with "launchd_sim ... bind to session").
DEV=${DEV:-$(xcrun simctl list devices booted | grep iPhone | grep -oE '[0-9A-F]{8}-([0-9A-F]{4}-){3}[0-9A-F]{12}' | head -1)}
[[ -n $DEV ]] || { echo "boot an iPhone simulator in Simulator.app first"; exit 1; }
( xcrun simctl status_bar $DEV override --time 9:41 --dataNetwork wifi --wifiBars 3 --cellularBars 4 --batteryState charged --batteryLevel 100 &) ; sleep 5; pkill -f "simctl status_bar" || true   # hangs on a just-booted sim
xcrun simctl install $DEV "$APP"
HEX=$(python3 demo/demo-store.py | xxd -p | tr -d '\n')
xcrun simctl terminate $DEV $BID 2>/dev/null || true
xcrun simctl spawn $DEV defaults write $BID bcgd.store -data $HEX
# OUT and WAIT let CI write elsewhere and give a cold simulator longer to draw.
OUT=${OUT:-img}; mkdir -p $OUT
for pair in 0:today 1:dashboard 1:dashboard-lower 2:inventory 3:jobs; do
  n=${pair%%:*}; name=${pair#*:}
  xcrun simctl terminate $DEV $BID 2>/dev/null || true
  # The dashboard is taller than the screen now: -qaBottom opens it scrolled to the end.
  xcrun simctl launch $DEV $BID -skipLock YES -inShop YES -qaTab $n -qaBottom $([[ $name == *lower ]] && echo YES || echo NO) >/dev/null
  sleep ${WAIT:-3}
  xcrun simctl io $DEV screenshot --type=png $OUT/4-$name.png >/dev/null 2>&1
  echo "$OUT/4-$name.png"
done
# The first screen a customer sees: booking a visit. -dryRun sends nothing.
xcrun simctl terminate $DEV $BID 2>/dev/null || true
xcrun simctl launch $DEV $BID -inShop NO -dryRun YES >/dev/null
sleep ${WAIT:-3}
xcrun simctl io $DEV screenshot --type=png $OUT/4-booking.png >/dev/null 2>&1
echo "$OUT/4-booking.png"
