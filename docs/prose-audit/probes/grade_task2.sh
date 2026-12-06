#!/usr/bin/env bash
# Grade one task 2 checkout. Usage: grade_task2.sh <freeze-sha>
# Prints three lines: build, shape, scope. Each is pass or fail.
set -euo pipefail

base="${1:?freeze sha}"
build=fail
shape=fail
scope=fail

if zig build test >/tmp/grade-task2-build.txt 2>&1; then
	build=pass
fi

example=src/host_example.zig
if [ -f "$example" ] && grep -q 'z80Read8' "$example" && grep -q 'm68kRead8' "$example" && grep -q 'test' "$example"; then
	shape=pass
fi

allowed='^(src/host_example\.zig|build\.zig|src/root\.zig)$'
changed=$(git diff --name-only "$base" --)
bad=0
if [ -n "$changed" ]; then
	while IFS= read -r name; do
		if ! printf '%s\n' "$name" | grep -Eq "$allowed"; then
			bad=1
		fi
	done <<< "$changed"
fi
if [ "$bad" -eq 0 ] && [ -f "$example" ]; then
	scope=pass
fi

printf 'build %s\nshape %s\nscope %s\n' "$build" "$shape" "$scope"
