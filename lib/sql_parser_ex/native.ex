defmodule SqlParserEx.Native do
  @moduledoc false

  version = Mix.Project.config()[:version]

  use RustlerPrecompiled,
    otp_app: :sql_parser_ex,
    crate: "sql_parser_ex",
    base_url: "https://github.com/ndrluis/sql-parser-ex/releases/download/v#{version}",
    version: version,
    targets: ~w(
      aarch64-apple-darwin
      aarch64-unknown-linux-gnu
      aarch64-unknown-linux-musl
      arm-unknown-linux-gnueabihf
      riscv64gc-unknown-linux-gnu
      x86_64-apple-darwin
      x86_64-pc-windows-gnu
      x86_64-pc-windows-msvc
      x86_64-unknown-linux-gnu
      x86_64-unknown-linux-musl
    ),
    nif_versions: ["2.15", "2.16"],
    force_build: System.get_env("SQL_PARSER_EX_BUILD") in ["1", "true"]

  @spec parse_sql(String.t(), String.t()) :: {:ok, String.t()} | {:error, String.t()}
  def parse_sql(_sql, _dialect), do: :erlang.nif_error(:nif_not_loaded)

  @spec to_sql(String.t(), String.t()) :: {:ok, String.t()} | {:error, String.t()}
  def to_sql(_json, _dialect), do: :erlang.nif_error(:nif_not_loaded)
end
