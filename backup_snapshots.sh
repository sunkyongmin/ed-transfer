#!/bin/zsh
export PATH=/usr/bin:/bin:/usr/local/bin:/opt/homebrew/bin:$PATH
cd ~/bigdata/ed-transfer || exit 1
STAMP=$(date +%Y%m%d_%H%M)
DEST=~/Library/Mobile\ Documents/com~apple~CloudDocs/ed-transfer-snapshots
LOG=snapshots/backup.log
mkdir -p "$DEST" snapshots_server
pulled=0
for try in 1 2 3 4 5; do
  if rsync -az -e "ssh -o BatchMode=yes -o ConnectTimeout=20" edc:/opt/ed-collector/snapshots/ snapshots_server/; then
    pulled=1
    break
  fi
  (( try < 5 )) && sleep 60
done
if (( pulled )); then
  echo "$STAMP server pull ok (try $try)" >> $LOG
else
  echo "$STAMP server pull FAILED (5 tries)" >> $LOG
fi
fail=0
for f in snapshots/*.csv(N); do gzip -c "$f" > "$DEST/$(basename "$f").gz" || fail=$((fail+1)); done
for f in snapshots_server/*.csv(N); do gzip -c "$f" > "$DEST/server_$(basename "$f").gz" || fail=$((fail+1)); done
if [[ -f snapshots/collector.log ]]; then cp snapshots/collector.log "$DEST/" || fail=$((fail+1)); fi
cp snapshots_server/collector.log "$DEST/server_collector.log" || fail=$((fail+1))
if (( fail == 0 )); then
  echo "$STAMP backup done (iCloud gz)" >> $LOG
else
  echo "$STAMP backup FAILED (iCloud $fail files)" >> $LOG
fi
