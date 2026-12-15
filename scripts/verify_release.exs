[dir] = System.argv()
package = Path.expand(dir)

if File.exists?(Path.join(package, "native/sql_parser_ex/target")) do
  raise "Hex package includes Cargo build output"
end

checksum_file = Path.join(package, "checksum-Elixir.SqlParserEx.Native.exs")
{:%{}, _, entries} = checksum_file |> File.read!() |> Code.string_to_quoted!()

unless length(entries) == 20 and
         Enum.all?(entries, fn {_, hash} ->
           is_binary(hash) and hash =~ ~r/^sha256:[0-9a-f]{64}$/
         end) do
  raise "Expected a SHA256 checksum for each of the 20 release archives"
end

System.delete_env("SQL_PARSER_EX_BUILD")
Mix.install([{:sql_parser_ex, path: package}], force: true)

expected = RustlerPrecompiled.available_nifs(SqlParserEx.Native) |> Enum.map(&elem(&1, 0))
actual = Enum.map(entries, &elem(&1, 0))

unless Enum.sort(expected) == Enum.sort(actual) do
  raise "Missing: #{inspect(expected -- actual)}; unexpected: #{inspect(actual -- expected)}"
end

sql = "SELECT id FROM users WHERE id NOT IN (1, 2) ORDER BY id DESC NULLS LAST"
{:ok, ast} = SqlParserEx.parse(sql)
{:ok, ^sql} = SqlParserEx.to_sql(ast)

IO.puts(
  "Verified #{length(entries)} archive names and round-tripped SQL with the precompiled NIF"
)
