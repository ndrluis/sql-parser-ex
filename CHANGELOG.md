# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
## v0.2.0 - 2026-12-15


### Changed

* Upgraded `sqlparser` from 0.61.0 to 0.64.0. AST maps now use `options.sort` instead of `options.asc` for ordering. Reparse stored SQL before passing older ASTs to `to_sql/2`.
* Raised the minimum Elixir version from 1.16 to 1.18. Added Elixir 1.20 support on Erlang/OTP 28 and 29 and dropped CI coverage for OTP 26.

### Fixed

* Enabled precompiled NIF installation on RISC-V Linux (GNU) and excluded local Cargo build output from the Hex package.

### Security

* Updated the native JSON parser (`serde_json`) to 1.0.157 to address RUSTSEC-2026-0649, RUSTSEC-2026-0650 and RUSTSEC-2026-0659.## v0.1.0 - 2026-04-12
