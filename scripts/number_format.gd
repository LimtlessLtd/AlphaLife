class_name NumberFormat

## Compacts large UI numbers past 999 into k/m/b/t suffixes (.todo.md
## "Window & Camera") so the Aura readout and shop costs stay readable once
## the idle economy climbs into the thousands/millions instead of the HUD
## just growing a longer and longer string of digits. Small, bounded
## counters (combo, tiers, distance-in-meters) don't need this and should
## keep using plain %d - only apply where the value is genuinely unbounded.
static func compact(value: float) -> String:
	var sign: String = "-" if value < 0.0 else ""
	var n: float = absf(value)
	if n < 1000.0:
		return "%s%d" % [sign, int(round(n))]
	var suffixes: Array[String] = ["k", "m", "b", "t"]
	var suffix_index: int = -1
	while n >= 1000.0 and suffix_index < suffixes.size() - 1:
		n /= 1000.0
		suffix_index += 1
	# One decimal under 100 of the current unit ("1.2k") so small multiples
	# stay precise; a bare integer above that ("999k") keeps the string short.
	if n < 100.0:
		return "%s%.1f%s" % [sign, n, suffixes[suffix_index]]
	return "%s%d%s" % [sign, int(round(n)), suffixes[suffix_index]]
