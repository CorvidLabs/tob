import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

// MARK: - Raw child reaping

/// What a raw reap learned about a finished child.
struct ChildReapOutcome: Sendable {
    /// The child's exit code: `(status >> 8) & 0xff` when it exited normally,
    /// `128 + signum` when a signal ended it (the shell convention). When
    /// Foundation's own spawn monitor reaped the child first (waitpid answers
    /// ECHILD), this is the `terminationStatus` Foundation recorded — read
    /// only after the exit state has published (see `settledOutcome`), or -1
    /// when the state stayed contradictory past the settle bound.
    let exitCode: Int32
    /// True when this call performed the reap; false when the child was
    /// already reaped elsewhere and `exitCode` comes from Foundation's record.
    let reapedByUs: Bool
}

/**
 Reap a launched child with raw `waitpid` instead of Foundation's
 `waitUntilExit`, and report its exit code.

 Foundation's `waitUntilExit` is a runloop-based WAIT FOR A NOTIFICATION, and
 the notification can be missed: the child dies just before the call, or
 Foundation's own spawn monitor reaps the child while the runloop waits for an
 event that will never come — either way the caller parks forever (sampled
 live twice: the PR #158 Linux CI exit wedge, and the PR #157 run-1 wedge with
 the drain thread in `NSConcreteTask waitUntilExit` and the child long dead
 and reaped). `isRunning` is no safer: it polls `waitpid(WNOHANG)` and can
 REAP the child out from under a later wait.

 `waitpid` has no events to miss: it asks the kernel for the child's state
 directly. With a `backstop`, a bounded `waitpid(WNOHANG)` poll (20 ms steps)
 waits for the child, fires one unconditional `SIGKILL` at the bound (ESRCH on
 a dead pid is harmless), and finishes with ONE blocking `waitpid(pid, &status,
 0)` as the single reaper — EINTR-retried, because a signal can land mid-wait.
 Without a backstop (the no-timeout contract), the blocking reap alone is the
 wait: it cannot miss, and it cannot return before the child is reaped.

 Either way the child ends reaped by SOMEONE before this returns — never a
 zombie holding the pipe write-ends — and the exit code is reported in the
 shell convention (or, in the ECHILD case, Foundation's own record — settled
 first, because on Linux the monitor races us for the waitpid and its exit
 state may not be published to the Process object when we look; reading
 `terminationStatus` too early traps there, seen on Linux CI).
*/
func reapChild(_ task: Process, backstop: TimeInterval? = nil) -> ChildReapOutcome {
    let pid = task.processIdentifier
    guard pid > 0 else {
        // Never launched (the call sites launch before reaping; this is the
        // defensive floor): nothing to reap, and Foundation has no record.
        return ChildReapOutcome(exitCode: -1, reapedByUs: false)
    }
    if let backstop {
        // Bounded poll: the child may legitimately run until the caller's own
        // watchdog kills it; this loop only waits, it never preempts the
        // watchdog's schedule.
        let killAt = Date().addingTimeInterval(backstop)
        while Date() < killAt {
            var status: Int32 = 0
            let result = waitpid(pid, &status, WNOHANG)
            if result == pid {
                return ChildReapOutcome(exitCode: shellStyleExitCode(status), reapedByUs: true)
            }
            if result == -1 && errno != EINTR {
                // ECHILD (or any other error): Foundation's monitor already
                // reaped the child; settle before reading its record.
                return settledOutcome(task)
            }
            usleep(20_000)
        }
        // The bound elapsed and the child is still here: unconditional
        // SIGKILL, then the blocking reap below finishes the job.
        _ = kill(pid, SIGKILL)
    }
    // ONE blocking raw waitpid as the single reaper. The kernel's child state
    // cannot deliver a missed event: this returns when the child is reaped —
    // by this call, or (ECHILD) by Foundation's monitor first.
    while true {
        var status: Int32 = 0
        let result = waitpid(pid, &status, 0)
        if result == pid {
            return ChildReapOutcome(exitCode: shellStyleExitCode(status), reapedByUs: true)
        }
        if result == -1 && errno == EINTR {
            continue // a signal landed mid-wait; the child is still out there
        }
        // ECHILD (or any other error): Foundation's monitor already reaped the
        // child; settle before reading its record.
        return settledOutcome(task)
    }
}

/// After ECHILD, Foundation's spawn monitor won the race to reap the child;
/// its record is only safe to read once the exit state has published. On
/// Linux the `terminationStatus` getter TRAPS (fatalError) on an
/// unfinished-state read (Linux CI, frame 0 in libFoundation.so, via
/// Shell.run), so settle briefly before looking: up to ~2 s in 20 ms steps,
/// read the record
/// as soon as `isRunning` reports false, and report -1 if the state stays
/// contradictory (reaped, yet "running") past the bound. Never read
/// `terminationStatus` while `isRunning` could be true. `isRunning` itself is
/// safe HERE — unlike in a live wait: the child is already reaped, so its
/// `waitpid(WNOHANG)` has nothing left to reap; it only queries the state
/// Foundation publishes.
private func settledOutcome(_ task: Process) -> ChildReapOutcome {
    for _ in 0..<100 {
        if !task.isRunning {
            return ChildReapOutcome(exitCode: task.terminationStatus, reapedByUs: false)
        }
        usleep(20_000)
    }
    return ChildReapOutcome(exitCode: -1, reapedByUs: false)
}

/// The wait-status bits, portably: the WIFEXITED/WEXITSTATUS/WTERMSIG macros
/// are not exposed to Swift on Darwin, but the bits are the same everywhere —
/// `(status & 0x7f) == 0` means a normal exit with `(status >> 8) & 0xff`;
/// otherwise the child was ended by signal `status & 0x7f`, reported
/// shell-style as `128 + signum` (non-zero, so callers see the failure).
private func shellStyleExitCode(_ status: Int32) -> Int32 {
    if (status & 0x7f) == 0 {
        return (status >> 8) & 0xff
    }
    return 128 + (status & 0x7f)
}
