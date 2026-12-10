# Context

External finding from the Grok dogfood (read-only, plan mode — no report
file, verdict delivered in-terminal). corvid-agent's #115 review missed it
because the original pin spaces its headers 8s apart, outside the 5s window;
the 5s lookback and the "earliest" tie-break interacted into a steal.
