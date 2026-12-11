## Modified

### REQUIREMENT REQ-core-27

The seats config SHALL be `~/.config/tob/tob.toml` (`TOB_SEATS` override): the
change removes `seats.toml`, SeatsConfig's second parser and the duplicate seat
type; seats SHALL accept an optional `role` field; `tob seat`, `tob harness run`,
`tob agent` and `tob party` SHALL read the same seats. A leftover `seats.toml`
SHALL be refused with a plain migration hint, never silently ignored. All tob path
resolution SHALL honour `$HOME`. The empty-roster status pointer SHALL name the
seats path actually resolved — the `TOB_SEATS` override, else `tob.toml` under
the `TOB_CONFIG_HOME` config home, else the conventional default — the same
resolution the roster load itself uses, never a hardcoded default while an
override is in effect (dogfood Finding 1, 2026-12-11). The roster SHALL contain
no built-in names: `seatFillsRole`, `preferredCharacter`, `isValidWorker`, the
glyph table, the panel party line and `Character.seated` SHALL be removed; a
subquest worker SHALL be any configured seat; a role SHALL come from the config
and SHALL NOT be guessed from a name; cast SHALL respect the shape and SHALL
refuse duplicate and unknown roles.

Acceptance Criteria:

- The seats config is `~/.config/tob/tob.toml` (`TOB_SEATS` override); `seats.toml`
  is removed with SeatsConfig's second parser and the duplicate seat type; seats gain
  an optional `role` field; `tob seat`, `tob harness run`, `tob agent` and `tob party`
  read the same seats.
- A leftover `seats.toml` is refused with a plain migration hint, never silently
  ignored; all path resolution honours `$HOME` (empty-HOME run renders an empty
  roster, prints the pointer, exits 0).
- The empty-roster pointer names the seats path actually resolved: with `TOB_SEATS`
  set to an empty or missing roster file, `tob agent status` exits 0 and its message
  names the override path, not the default; `TOB_CONFIG_HOME` moves the named
  directory the same way; with no override the message names the conventional
  default as before (real-path test through the command handler).
- The roster has zero built-in names: `seatFillsRole`, `preferredCharacter`,
  `isValidWorker`, the glyph table, the panel party line and `Character.seated` are
  removed; a subquest worker is any configured seat; a role comes from the config and
  is never guessed from a name; cast respects the shape and refuses duplicate and
  unknown roles.
