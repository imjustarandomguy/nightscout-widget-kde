// Centralized timing/window constants for the Nightscout widget.

// Nightscout publishes a new SGV every 5 minutes.
var POLL_PERIOD_MS = 300000;

// Smart-poll steady-state lower bound once catch-up retries are exhausted.
var MIN_POLL_DELAY_MS = 30000;

// Stepped catch-up delays (ms) when a scheduled poll misses a new reading.
// Catches slightly slow BLE/upload cycles within seconds while still backing
// off to 30 s during genuine sensor dropouts or warmup.
var CATCHUP_DELAYS_MS = [3000, 3000, 5000, 10000, 15000, 30000];

// Treat a poll within this window before the nominal target as already due so
// minor timer jitter triggers catch-up rather than a sub-second re-poll.
var EARLY_POLL_TOLERANCE_MS = 1000;

// Fixed retry delay after an error (HTTP error, network error, parse error).
var RETRY_DELAY_MS = 30000;

// A reading is "stale" once it is older than POLL_PERIOD_MS + pollPadding.
function staleAfterMs(pollPaddingSeconds) {
    return POLL_PERIOD_MS + pollPaddingSeconds * 1000;
}

// Delay (ms) for a catch-up retry after `missCount` consecutive misses (0-based).
function catchUpDelayMs(missCount) {
    var idx = (typeof missCount === "number" && missCount > 0) ? Math.floor(missCount) : 0;
    if (idx >= CATCHUP_DELAYS_MS.length) {
        return CATCHUP_DELAYS_MS[CATCHUP_DELAYS_MS.length - 1];
    }
    return CATCHUP_DELAYS_MS[idx];
}

// Compute the next poll interval and updated consecutive-miss counter.
function computeNextPoll(lastTimestamp, nowMs, pollPaddingSeconds, missCount, fromError) {
    if (fromError || !(lastTimestamp > 0)) {
        return { delay: RETRY_DELAY_MS, missCount: 0 };
    }
    var next = lastTimestamp + POLL_PERIOD_MS + pollPaddingSeconds * 1000;
    var remaining = next - nowMs;
    if (remaining >= EARLY_POLL_TOLERANCE_MS) {
        return { delay: remaining, missCount: 0 };
    }
    var currentMisses = (typeof missCount === "number" && missCount > 0) ? Math.floor(missCount) : 0;
    return {
        delay: catchUpDelayMs(currentMisses),
        missCount: currentMisses + 1
    };
}
