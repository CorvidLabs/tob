# Context

The seat-env change's archived record pinned its evidence to the pre-template-fix
code. corvid-agent's review found the onboard providers template wrote a profile
without base_url, which the strict ProviderRegistry.load refuses — so a fresh
`tob onboard` roster would not resolve. The fix (providers template carries
base_url + api_key_ref, with a load test) landed after that archive finalized,
so it ships as this own small change.
