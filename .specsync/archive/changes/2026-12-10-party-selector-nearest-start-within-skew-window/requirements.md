# Requirements

REQ-core-54's clarified-by paragraph: the per-terminal selector picks the
session whose header timestamp is NEAREST the anchor within the 5s skew
window (not the earliest at/after anchor-5s). Newest-writer fallback unchanged.
