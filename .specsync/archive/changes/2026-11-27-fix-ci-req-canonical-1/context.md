# Context

Astra r8 (/tmp/reviews/astra-round8.md) blocked the visibility-switch pre-flight
on three findings: F0 — specs/ci/requirements.md held TWO REQ-ci-1 definitions,
the approved two-phase text (materialized verbatim from ci-two-phase-1) plus an
unapproved hand-written paraphrase whose checksum clause was dropped; the
materialization of the later Modified delta APPENDED instead of replacing, and
the earlier Added delta never materialized as approved. F1 — release.yml and
chough-labels.yml header comments assert the post-switch hosted state in
present tense above pre-switch self-hosted runs-on lines. F2 — the
canonical-loss check is a no-op in work clones (no usable default branch);
upstream chough/specsync issue candidate, not fixable here.

This change fixes F0 (one definition: the approved two-phase text) and F1
(honest PRE-SWITCH comments naming the flip and tob#52).
