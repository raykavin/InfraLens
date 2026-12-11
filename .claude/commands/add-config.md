---
description: Add a backend configuration setting end to end - typed field, validation, example config and docs - following the repository's configuration rules.
argument-hint: "<yaml.key> <type> <purpose, default and whether it is required>"
disable-model-invocation: true
---

# Add a configuration setting

Setting: $ARGUMENTS

Paths are relative to `backend/`. Frontend values are `VITE_*` build-time
variables instead (public, declared in `frontend/src/vite-env.d.ts`); if
the request is about the frontend, say so and stop.

1. **Design.** Decide the YAML path (`snake_case`, inside an existing
   section when it fits), the Go type (`time.Duration` for durations, a
   pointer to a struct for optional blocks, as `HTTPServer.TLS` does), the
   default and whether it is required. Ask if required-ness or the default
   is unclear. Secrets are configuration values too: never a hard-coded
   default.
2. **Field** in `internal/config/config.go`: `mapstructure` tag plus a doc
   comment stating meaning, unit and default.
3. **Validation** in `internal/config/loader.go`: add the check to the
   `ValidateX` of its section, or create a new `ValidateX` and compose it
   only in the entry points that need it
   (`config.Compose(...)` in `cmd/*/main.go`). Fail fast with
   `"<yaml.path> is required"`-style messages. Defaults for optional values
   go in the entry point's `Options.Defaults`.
4. **Example** in every `configs/*.example.yml` that the affected entry
   points use: a realistic placeholder (`changeme` for secrets) and a short
   comment for non-obvious values. Never edit or read the real
   `configs/*.yml` (gitignored, may hold secrets); tell the user which key
   to add to theirs.
5. **Use** the value through the typed config passed in by
   `internal/app`; never read the file or environment variables directly.
6. **Tests** for the new validation branch (missing/invalid value).
7. Run `/validate backend` and update `README.md`/`MANUAL.md` if they
   document configuration.
