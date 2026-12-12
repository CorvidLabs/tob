# Security Policy

## Supported versions

tob is a young project — only the latest release is supported with security
fixes. The release history lives on the
[Releases page](https://github.com/CorvidLabs/tob/releases).

## Reporting a vulnerability

**Do not open a public issue for a security report.**

Use GitHub's private vulnerability reporting:
[Security → Report a vulnerability](https://github.com/CorvidLabs/tob/security/advisories/new).
That form is available once this repository is public. It is the only report
channel — a GitHub account is all you need, and the report stays private
between you and the maintainers. Do not email maintainers directly; reports
arrive through GitHub or not at all.

Include: what you found, how to reproduce it, what you believe the impact is,
and (optionally) a suggested fix. You will get an acknowledgement within a few
days and a follow-up as the assessment progresses.

## What matters in tob

tob is a local-first agent toolkit that reads and writes real credentials:

- **Provider API keys** (`tob providers`) — resolved from environment
  variables and the macOS Keychain; tob never prints a resolved key and never
  sends one anywhere but the provider's base URL. Listing a profile shows the
  key's *reference* (the Keychain item name), not the key. Error paths may
  surface a server's response body — for a local oMLX/ComfyUI server that is
  your own machine's output; for a remote provider it is that provider's
  error text, never your key.
- **PTY sessions** (`tob agent`, `tob harness`, `tob council`) — tob drives
  local CLI agents through real terminals. The rune and herdr backends spawn
  processes on your machine; template and seat configuration is trusted input
  in the same way a shell profile is.
- **PTY capture** — captured screens and replays live under your control
  directory and never leave the machine unless you send them somewhere.

If a stranger-authored agent, seat, or template can make tob execute code
outside its declared scope, that is a security bug — please report it.

## Scope

In scope: the `tob` CLI, the `TobKit`/`RuneCore` Swift packages, the bundled
templates in `herdr-templates/`, and the install script.

Out of scope: the local CLI agents tob drives (chough, herdr-core, and
friends have their own channels), oMLX or ComfyUI servers, and anything
already requiring local interactive access to your user account.