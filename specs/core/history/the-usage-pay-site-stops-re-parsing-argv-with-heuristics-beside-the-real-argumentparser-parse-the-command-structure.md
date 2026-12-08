---
change: "the-usage-pay-site-stops-re-parsing-argv-with-heuristics-beside-the-real-argumentparser-parse-the-command-structure"
date: 2026-12-01
---

The usage pay site stops re-parsing argv with heuristics beside the real ArgumentParser: parse the command structure once at the entry points and pass the parsed verb and target into the pay site so boolean flags can never mis-key the work item (fable round-5 MEDIUM finding Tob.swift:126)
