#!/usr/bin/env bash
set -euo pipefail
benchmark=${1:?benchmark directory is required}
logs=${2:?worker log directory is required}
name=$(tr -d '\r\n' < "$benchmark/worker-job-name.txt")
start=$(sed -n 's/^driver_start_time=//p' "$benchmark/run-context.log" | tail -n 1)
tmp=$(mktemp -d "$benchmark/.worker-ids.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
sacct --allocations --noheader --parsable2 --starttime="$start" --name="$name" \
  --format=JobIDRaw,JobName%128 > "$tmp/sacct.tsv" || :
awk -F'|' -v name="$name" '$1 ~ /^[0-9]+$/ && $2 == name {print $1}' "$tmp/sacct.tsv" > "$tmp/accounting"
if [ -d "$logs" ]; then
  find "$logs" -type f -name 'slurm-*.out' -printf '%f\n' | sed -n 's/^slurm-\([0-9][0-9]*\)\.out$/\1/p' > "$tmp/logs"
else
  : > "$tmp/logs"
fi
sort -n -u "$tmp/accounting" "$tmp/logs" > "$benchmark/worker-job-ids.txt"
test -s "$benchmark/worker-job-ids.txt" || { echo "No worker job IDs found" >&2; exit 1; }
