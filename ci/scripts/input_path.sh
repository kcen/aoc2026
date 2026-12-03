#!/bin/sh
set -eu

case "${AOC_DAY:-}" in
    [1-9]) day=0$AOC_DAY ;;
    0[1-9]|1[0-9]|2[0-5]) day=$AOC_DAY ;;
    *) exit 1 ;;
esac

path="inputs/day_$day.txt"
if [ ! -f "$path" ] || [ ! -s "$path" ]; then
    exit 1
fi
printf '%s\n' "$path"
