# Requirements

DESIGN-provider-layer.md SHALL state:
1. Provider profiles in `~/.config/tob/providers.toml` (name, base_url, api_key_ref,
   models with context windows), refs-not-literals (TOB-4).
2. Field-wise precedence: flag > env > pointer file (`~/.config/tob/provider.active`)
   > file default > built-in omlx.
3. The generic connectivity probe SHALL be the OpenAI-compatible `GET <base>/models`
   with the resolved key — never oMLX-specific endpoints; oMLX surfaces keep their
   own endpoints.
4. The default `omlx-agents` key ref applies ONLY when the resolved profile is omlx;
   a non-omlx profile without a resolvable key fails loudly at resolve/test time.
5. The Keychain ref contract is stated exactly (`security find-generic-password -s <ref> -w`).
6. First implementation slice (0.3.2-sized): ProviderRegistry + `tob providers list`
   + `tob providers test` (generic probe), oMLX default profile, URLProtocol-fake tests.
