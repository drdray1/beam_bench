#!/bin/sh
set -eu

cd /app
/app/bin/beam_bench eval "BenchCore.Release.migrate"
exec /app/bin/beam_bench start
