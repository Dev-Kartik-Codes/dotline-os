## Summary
<!-- Briefly describe what changed and why. -->

## Affected Profiles
- [ ] `dotline-core`
- [ ] `dotline-core-nvidia`
- [ ] `dotline-turbo`
- [ ] `dotline-legacy`
- [ ] `dotline-vault`
- [ ] Docs / CI / tooling only

## Verification Checklist
- [ ] `pytest -v tests/` passed locally
- [ ] `bash -n` and `shellcheck -S warning` passed on edited scripts
- [ ] No CRLF endings, floating `:latest` base tags, or proprietary font assets introduced
- [ ] Multi-line `description:` avoided in `recipes/*.yml`
- [ ] Booted VM / bare-metal tested (note if visual or hardware testing is pending)

## Benchmarks / Screenshots (if applicable)
<!-- Paste real `dotline-doctor --json` or `scripts/bench-dotline.sh` output only. -->
