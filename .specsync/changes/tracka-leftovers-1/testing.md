# Testing

- bash -n scripts/install.sh (parses; mktemp + trap verified by reading).
- swift build + swift test on the branch (253/0 baseline to hold).
- Doctor tests all pass explicit -r, so the default change is covered by a
  no-args run in a scratch directory (manual check, recorded below).
- YAML parse of ci.yml after the header rewrite.
