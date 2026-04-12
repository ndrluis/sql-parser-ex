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
    1. Commit `mix.exs`, `CHANGELOG.md`, and the generated `.changes/v{version}.md`.

1. Merge the PR.

1. Push the tag. This will trigger the "Build precompiled NIFs" GitHub Action and automatically create a GitHub release with the compiled artifacts:
    ```
    git tag v{version} && git push origin v{version}
    ```

1. Wait for the "Build precompiled NIFs" workflow to complete.

1. Generate the artifact checksums.

    1. Ensure you have the latest version of `main` (post PR merge).
    1. Remove any intermediate builds:
        ```
        rm -rf native/sql_parser_ex/target
        ```
    1. Download all the artifacts and generate the checksums:
        ```
        SQL_PARSER_EX_BUILD=true RUSTLER_PRECOMPILED_GITHUB_TOKEN=<your-github-token> \
          mix rustler_precompiled.download SqlParserEx.Native --all --print
        ```

1. Paste the checksums into the release description on GitHub.

    1. Go to https://github.com/ndrluis/sql-parser-ex/releases and open the release for `v{version}`.
    1. Click the "Edit" pencil icon.
    1. At the bottom, paste the SHA256 contents under the heading "SHA256 of the artifacts" (ensure the contents are formatted to look like code).

1. Run `mix hex.publish`.

    1. Double check the dependencies and files.
    1. Enter "Y" to confirm.
    1. Discard the auto-generated `checksum-*.exs` file (do not commit it).

1. Bump the version in `mix.exs` and add the `-dev` flag.

    * Example: `0.2.0` to `0.2.1-dev`.
    * Can either open a PR or push directly to `main`.
