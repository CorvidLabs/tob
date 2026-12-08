# Context

Two shipped changes in this PR each replaced REQ-core-25 with their own AC
list, and the second one dropped the AC the requirement carried before. The
canonical requirement at head lost the seat-list, unknown-harness and
env-binding criteria (and the TOB_SEATS regression lines). This change restores
the union of all approved criteria in one block, exactly as the reviewer
specified — no new criteria, only already-approved wording merged and deduped.
