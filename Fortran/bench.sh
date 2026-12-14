#!/usr/bin/env bash
# Build dftoy, time it, and append one CSV row per run.
#
#   ./bench.sh                      the three everyday configs
#   ./bench.sh matrix               the full wv x states matrix from TODO.md
#   ./bench.sh 31 4                 a single config: <wv> <states>
#
# Options (before the config):
#   -n REPS    runs per config (default 3)
#   -i ITERS   solver iterations (default 6; see TODO.md 0.5 before changing)
#   -l LABEL   short note stored with each row, e.g. -l fft-outer-loop
#
# Threads come from the environment, with OMP_NUM_THREADS defaulting to 1:
#   OMP_NUM_THREADS=12 OMP_PROC_BIND=close OMP_PLACES=cores ./bench.sh 31 32
#
# Results go to results/results.csv next to the worktrees, so every worktree
# shares one file. Set RESULTS=/some/file.csv to write elsewhere.

set -euo pipefail

usage() { sed -n '2,/^$/s/^# \{0,1\}//p' "$0"; }
die()   { echo "bench.sh: $*" >&2; exit 1; }
is_count() { [[ $1 =~ ^[1-9][0-9]*$ ]]; }

reps=3 iters=6 label=""
while getopts "n:i:l:h" opt; do
  case $opt in
    n) reps=$OPTARG ;;
    i) iters=$OPTARG ;;
    l) label=$OPTARG ;;
    h) usage; exit 0 ;;
    *) usage >&2; exit 1 ;;
  esac
done
shift $((OPTIND - 1))

is_count "$reps"  || die "-n needs a positive integer, got '$reps'"
is_count "$iters" || die "-i needs a positive integer, got '$iters'"
[[ $label != *[,\"]* && $label != *$'\n'* ]] || die "label can't contain commas, quotes or newlines"

# Each entry is "wv states"
configs=()
if (( $# == 0 )); then
  configs=("31 4" "13 64" "31 32")
elif (( $# == 1 )) && [[ $1 == matrix ]]; then
  for wv in 7 10 13 17 22 31; do
    for states in 2 4 8 16 32 64; do configs+=("$wv $states"); done
  done
elif (( $# == 2 )) && is_count "$1" && is_count "$2"; then
  configs=("$1 $2")
else
  usage >&2; exit 1
fi

cd "$(dirname "${BASH_SOURCE[0]}")"

# The shared git dir sits beside the worktrees, so its parent is the same
# directory whichever worktree this runs from.
git_common=$(git rev-parse --path-format=absolute --git-common-dir)
results=${RESULTS:-$(dirname "$git_common")/results/results.csv}

sha=$(git rev-parse --short HEAD)
branch=$(git rev-parse --abbrev-ref HEAD)
dirty=no
if [[ -n $(git status --porcelain --untracked-files=no) ]]; then
  dirty=yes
  echo "warning: uncommitted changes, so $sha doesn't fully describe this code (dirty=yes)" >&2
fi

export OMP_NUM_THREADS=${OMP_NUM_THREADS:-1}
bind=${OMP_PROC_BIND:-unset}
places=${OMP_PLACES:-unset}

build_log=$(make 2>&1) || { echo "$build_log" >&2; die "build failed"; }

header="date,git_sha,dirty,branch,label,wv,states,iters,threads,proc_bind,places,rep,time_s,energy"
mkdir -p "$(dirname "$results")"
if [[ ! -s $results ]]; then
  echo "$header" > "$results"
elif [[ $(head -n 1 "$results") != "$header" ]]; then
  die "$results has different columns; move it aside or set RESULTS"
fi

number='^-?[0-9]*\.[0-9]+(E[+-]?[0-9]+)?$'

echo "$branch@$sha  threads=$OMP_NUM_THREADS  iters=$iters  reps=$reps"
printf '%4s %7s %12s %12s  %s\n' wv states min_s max_s energy

for config in "${configs[@]}"; do
  read -r wv states <<< "$config"
  times=()
  for (( rep = 1; rep <= reps; rep++ )); do
    out=$(./dftoy "$wv" "$states" 1 "$iters" 2>&1) || { echo "$out" >&2; die "dftoy failed at wv=$wv states=$states"; }
    # LAPACK errors are printed but don't stop the program
    [[ $out != *fail:* ]] || { echo "$out" >&2; die "LAPACK error at wv=$wv states=$states"; }

    # The numbers are on the line after the "Time Elapsed" heading
    read -r time_s energy <<< "$(awk 'found {print $1, $2; exit} /Time Elapsed/ {found = 1}' <<< "$out")"
    [[ $time_s =~ $number && $energy =~ $number ]] || { echo "$out" >&2; die "couldn't read time and energy at wv=$wv states=$states"; }

    echo "$(date -Iseconds),$sha,$dirty,$branch,$label,$wv,$states,$iters,$OMP_NUM_THREADS,\"$bind\",\"$places\",$rep,$time_s,$energy" >> "$results"
    times+=("$time_s")
  done
  read -r min max <<< "$(printf '%s\n' "${times[@]}" | sort -g | awk 'NR == 1 {min = $1} {max = $1} END {printf "%.4f %.4f", min, max}')"
  printf '%4s %7s %12s %12s  %s\n' "$wv" "$states" "$min" "$max" "$energy"
done

echo "appended to $results"
