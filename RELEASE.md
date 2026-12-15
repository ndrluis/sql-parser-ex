# How to release

Because we use [`RustlerPrecompiled`](https://hexdocs.pm/rustler_precompiled/RustlerPrecompiled.html), releasing is a bit more involved than it would be otherwise.

We use [`changie`](https://changie.dev) to manage the changelog. During development, every notable change should have a corresponding entry created with `changie new`.

## During development

Whenever you make a notable change, create a changelog fragment:

```
changie new
```

This opens an interactive prompt to select the kind (Added, Fixed, etc.) and describe the change. Commit the generated file under `.changes/unreleased/`.

## Release steps

1. Pick the new release `version`.

    * We follow [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

1. Open a PR with the changes needed for the release:

    1. Update the `version` in `mix.exs`.
    1. Batch the unreleased changelog fragments into a versioned entry:
        ```
        changie batch v{version}
        ```
    1. Merge all versioned entries into `CHANGELOG.md`:
        ```
        changie merge
        ```
    1. Update the installation examples in `README.md`. Commit `mix.exs`, `README.md`, `CHANGELOG.md`, the generated `.changes/v{version}.md` and the removal of the batched fragments.
    1. Run **Precompile NIFs** on the PR branch using **Run workflow**. It builds both NIF versions for every target and tests the unpacked Hex package with the resulting binaries. Branch runs do not publish anything.

1. Merge the PR after the checks pass. Wait for CI and **Precompile NIFs** on `main` to pass. Check out that exact commit and confirm you have Hex publish access with `mix hex.user whoami`.

1. Push the tag matching `@version` in `mix.exs`. **Precompile NIFs** creates a GitHub release only after verifying the package:
    ```
    git tag v{version} && git push origin v{version}
    ```

1. Wait for the tag workflow to complete. Check that the GitHub release has 20 archives (10 targets × 2 NIF versions).

1. Generate the artifact checksums.

    1. Work from a clean checkout of the release tag. Download all artifacts and generate the checksum file for Hex:
        ```
        mix deps.get
        SQL_PARSER_EX_BUILD=1 mix rustler_precompiled.download SqlParserEx.Native --all --print
        ```
    1. Inspect the package and test the installation using a fresh cache. Do not set `SQL_PARSER_EX_BUILD` for the consumer test. It must download the matching archive from the GitHub release.
        ```
        mix hex.build --unpack --output tmp/package
        RUSTLER_PRECOMPILED_GLOBAL_CACHE_PATH="$(mktemp -d)" elixir scripts/verify_release.exs tmp/package
        mix hex.publish --dry-run
        ```
        Stop if any check fails. The package must contain the generated checksums and no Rust build output.

1. Paste the checksums into the release description on GitHub.

    1. Go to https://github.com/ndrluis/sql-parser-ex/releases and open the release for `v{version}`.
    1. Click the "Edit" pencil icon.
    1. At the bottom, paste the SHA256 contents under the heading "SHA256 of the artifacts" (ensure the contents are formatted to look like code).

1. Run `mix hex.publish`.

    1. Double check the dependencies and files.
    1. Enter "Y" to confirm.
    1. Discard the local changes to `checksum-Elixir.SqlParserEx.Native.exs` only after publishing. The generated checksums belong in the Hex package, not in Git.

1. Bump the version in `mix.exs` and add the `-dev` flag.

    * Example: `0.2.0` to `0.2.1-dev`.
    * Can either open a PR or push directly to `main`.
