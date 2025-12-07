#!/usr/bin/env bash
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

for day_num in {1..12}; do
	day_name="day${day_num}"
	day_wrapper="${SCRIPT_DIR}/${day_name}"

	if [ -x "$day_wrapper" ]; then
		echo -e "Day ${day_num}:"

		output=$("$day_wrapper" 2>&1) || true
		exit_code=$?

		if [ $exit_code -eq 0 ]; then
			part1=$(echo "$output" | grep -E "^Part 1:" | sed 's/^Part 1: //' || echo "N/A")
			part2=$(echo "$output" | grep -E "^Part 2:" | sed 's/^Part 2: //' || echo "N/A")

			if [ "$part1" != "N/A" ] || [ "$part2" != "N/A" ]; then
				echo -e "Part 1: ${part1}"
				echo -e "Part 2: ${part2}"
			else
				# Show raw output if parsing failed
				if [ -n "$output" ]; then
					echo -e "Raw output:"
					echo "$output" | sed 's/^/    /'
				else
					echo -e "No output produced"
				fi
			fi
		else
			echo -e "Error ${day_name} (exit code: ${exit_code})"
			if [ -n "$output" ]; then
				echo -e "Output:"
				echo "$output" | sed 's/^/    /'
			fi
		fi
		echo ""
	fi
done
