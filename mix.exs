defmodule SqlParserEx.MixProject do
  use Mix.Project

  @version "0.2.0"
  @github_url "https://github.com/ndrluis/sql-parser-ex"

  def project do
    [
      app: :sql_parser_ex,
      version: @version,
      elixir: "~> 1.18",
      start_permanent: Mix.env() == :prod,
      description:
        "Elixir NIF wrapper for the sqlparser Rust crate — parse and reconstruct SQL across multiple dialects",
      deps: deps(),
      package: package(),
      docs: docs(),
      aliases: aliases()
    ]
  end

  def cli do
    [preferred_envs: [ci: :test]]
  end

  def application do
    [extra_applications: [:logger]]
  end

  defp aliases do
    [
      "rust.lint": [
        "cmd cargo clippy --manifest-path=native/sql_parser_ex/Cargo.toml -- -Dwarnings"
      ],
      "rust.fmt": [
        "cmd cargo fmt --manifest-path=native/sql_parser_ex/Cargo.toml --all -- --check"
      ],
      ci: ["format", "rust.fmt", "rust.lint", "credo", "dialyzer", "test --warnings-as-errors"]
    ]
  end

  defp deps do
    [
      {:rustler, "~> 0.38", optional: true},
      {:rustler_precompiled, "~> 0.10.1"},
      {:jason, "~> 1.4"},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false},
      {:ex_doc, "~> 0.34", only: :dev, runtime: false}
    ]
  end

  defp package do
    [
      maintainers: ["Andre Anastacio"],
      licenses: ["Apache-2.0"],
      links: %{"GitHub" => @github_url},
      files: ~w(
        lib
        native/sql_parser_ex/.cargo/config.toml
        native/sql_parser_ex/src
        native/sql_parser_ex/Cargo.toml
        native/sql_parser_ex/Cargo.lock
        mix.exs
        README.md
        CHANGELOG.md
        LICENSE
        .formatter.exs
        checksum-Elixir.SqlParserEx.Native.exs
      )
    ]
  end

  defp docs do
    [
      main: "SqlParserEx",
      source_url: @github_url,
      source_ref: "v#{@version}"
    ]
  end
end
