# Optional precompiler design criteria · 20102

This experiment compared three Lua 5.1 representations for precompiled styles. Each candidate used the same source addon, library version, private utilities and compound interaction states. The comparison measured startup work, parser calls and retained memory.

- The source addon and the shared runtime must stay unchanged. Only the packaged TOC or XML loads generated data after `embeds.xml`.
- Compiled rules must respect private aliases, runtime overrides, dynamic class strings and live color tokens. Missing or stale generated data must fall back to the runtime parser.
- The runtime must work without a developer toolchain or binary Lua chunks. One engine may serve several addons with independent contexts.

The selected implementation uses exact strings and selective invalidation. See the [decision record](../../decisions.tsv), [compiler guide](../../compiler.md) and [subsequent measurements](../../compiler-audit.md).
