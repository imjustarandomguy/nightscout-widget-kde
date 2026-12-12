import QtQuick
import QtTest

import "../constants.js" as Const

TestCase {
    name: "Constants"

    function test_staleAfterMs() {
        compare(Const.staleAfterMs(10), 310000);
        compare(Const.staleAfterMs(5), 305000);
        compare(Const.staleAfterMs(0), 300000);
    }

    function test_catchUpDelayStepsAndClamps() {
        compare(Const.catchUpDelayMs(0), 3000);
        compare(Const.catchUpDelayMs(1), 3000);
        compare(Const.catchUpDelayMs(2), 5000);
        compare(Const.catchUpDelayMs(3), 10000);
        compare(Const.catchUpDelayMs(4), 15000);
        compare(Const.catchUpDelayMs(5), 30000);
        compare(Const.catchUpDelayMs(6), 30000);
        compare(Const.catchUpDelayMs(99), 30000);
        compare(Const.catchUpDelayMs(-1), 3000);
    }

    function test_computeNextPoll_normalFreshReading() {
        var lastTs = 1000000;
        var now = lastTs + 5000;
        var plan = Const.computeNextPoll(lastTs, now, 5, 3, false);
        compare(plan.delay, 300000);
        compare(plan.missCount, 0);
    }

    function test_computeNextPoll_steppedCatchUpOnMiss() {
        var lastTs = 1000000;
        var padding = 5;
        var target = lastTs + 300000 + padding * 1000;

        // Miss 0 (right at target) -> 3 s
        var p0 = Const.computeNextPoll(lastTs, target, padding, 0, false);
        compare(p0.delay, 3000);
        compare(p0.missCount, 1);

        // Miss 1 (3 s later) -> 3 s
        var p1 = Const.computeNextPoll(lastTs, target + 3000, padding, p0.missCount, false);
        compare(p1.delay, 3000);
        compare(p1.missCount, 2);

        // Miss 2 -> 5 s
        var p2 = Const.computeNextPoll(lastTs, target + 6000, padding, p1.missCount, false);
        compare(p2.delay, 5000);
        compare(p2.missCount, 3);

        // Miss 3 -> 10 s
        var p3 = Const.computeNextPoll(lastTs, target + 11000, padding, p2.missCount, false);
        compare(p3.delay, 10000);
        compare(p3.missCount, 4);

        // Miss 4 -> 15 s
        var p4 = Const.computeNextPoll(lastTs, target + 21000, padding, p3.missCount, false);
        compare(p4.delay, 15000);
        compare(p4.missCount, 5);

        // Miss 5+ -> 30 s steady-state
        var p5 = Const.computeNextPoll(lastTs, target + 36000, padding, p4.missCount, false);
        compare(p5.delay, 30000);
        compare(p5.missCount, 6);
    }

    function test_computeNextPoll_earlyTimerJitterTreatsAsMiss() {
        var lastTs = 1000000;
        var target = lastTs + 300000 + 5000;
        // Timer woke 100 ms early: should catch up in 3 s, not spin in 100 ms.
        var plan = Const.computeNextPoll(lastTs, target - 100, 5, 0, false);
        compare(plan.delay, 3000);
        compare(plan.missCount, 1);
    }

    function test_computeNextPoll_errorOrMissingTimestampUsesRetryDelay() {
        var errPlan = Const.computeNextPoll(1000000, 1005000, 5, 2, true);
        compare(errPlan.delay, Const.RETRY_DELAY_MS);
        compare(errPlan.missCount, 0);

        var initPlan = Const.computeNextPoll(0, 1005000, 5, 0, false);
        compare(initPlan.delay, Const.RETRY_DELAY_MS);
        compare(initPlan.missCount, 0);
    }
}
