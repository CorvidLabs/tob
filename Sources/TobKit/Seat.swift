import Foundation

/**
 * The conductor-facing seat names for tob (design docs/DESIGN-harness-layer.md §5,
 * REQ-core-25; amended by agent-safety-1 scope 2 / decision 1).
 *
 * The one seat type is `SeatsSeat` and the one seats reader is `SeatsConfig` — the
 * single parser over the one seats file (`~/.config/tob/tob.toml`, `TOB_SEATS`
 * override, optional `role`, `harness`, `template`, `model`, `provider`). This file
 * no longer carries a second seat struct or a second parser; it keeps the
 * conductor-facing names as thin aliases/facade over the single source so the
 * harness-facing commands and the party-facing commands read the same seats.
 */

/// The one seat type (the duplicate conductor-side struct is gone; this is the
/// single seat the roster and the harness binding are both expressed through).
public typealias Seat = SeatsSeat

/// The one seat error (the duplicate conductor-side error is gone; this is the
/// single error the seats reader throws, with the harness-side cases added).
public typealias SeatError = SeatsError

/// The conductor-facing seat namespace: home and resolution over the single
/// seats config (`SeatsConfig`).
public enum SeatConfig {
    /// The user-config home that holds the seats config.
    public static let homeDirectory: URL = SeatsConfig.homeDirectory

    /// Resolve one seat by explicit binding only; refuse unknown / incomplete /
    /// unknown-harness / unknown-provider seats with plain errors. The seats
    /// FILE override (TOB_SEATS) is passed by the caller that owns the process
    /// environment; no other environment variable may change a resolved seat's
    /// binding (TOB-5, REQ-core-25).
    public static func resolve(name: String, inHome home: URL = homeDirectory, env: String? = nil) throws -> Seat {
        try SeatsConfig.resolve(name: name, inHome: home, env: env)
    }

    /// Every seat declared in the roster, in config order. `env` is the
    /// `TOB_SEATS` file override, passed by the caller that owns the process
    /// environment — the same resolution `resolve` uses, so `seat list` and
    /// `seat show` read the same roster (q-21-1, REQ-core-25).
    public static func seats(inHome home: URL = homeDirectory, env: String? = nil) throws -> [Seat] {
        try SeatsConfig.seats(inHome: home, env: env)
    }
}
