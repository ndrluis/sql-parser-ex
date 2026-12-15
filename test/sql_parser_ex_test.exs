defmodule SqlParserExTest do
  use ExUnit.Case, async: true
  doctest SqlParserEx

  describe "parse/2" do
    test "returns {:ok, map} for valid SQL" do
      assert {:ok, ast} = SqlParserEx.parse("SELECT 1")
      assert is_map(ast)
      assert map_size(ast) > 0
    end

    test "returns error for invalid SQL" do
      assert {:error, reason} = SqlParserEx.parse("SELECT * FROM")
      assert is_binary(reason)
    end

    test "returns error for multiple statements" do
      assert {:error, reason} = SqlParserEx.parse("SELECT 1; SELECT 2")
      assert reason =~ "expected exactly one statement"
    end

    test "returns error for empty input" do
      assert {:error, "no statements found in SQL input"} = SqlParserEx.parse("")
    end

    test "returns error for unknown dialect" do
      assert {:error, {:unknown_dialect, :cobol}} =
               SqlParserEx.parse("SELECT 1", dialect: :cobol)
    end

    test "parses with :postgres dialect" do
      assert {:ok, _ast} = SqlParserEx.parse("SELECT $1::int", dialect: :postgres)
    end

    test "parses with :mysql dialect" do
      assert {:ok, _ast} =
               SqlParserEx.parse("SELECT `id` FROM `users`", dialect: :mysql)
    end
  end

  describe "parse_many/2" do
    test "returns list of maps" do
      assert {:ok, [s1, s2]} = SqlParserEx.parse_many("SELECT 1; SELECT 2")
      assert is_map(s1) and map_size(s1) > 0
      assert is_map(s2) and map_size(s2) > 0
    end

    test "single statement returns one-element list" do
      assert {:ok, [_]} = SqlParserEx.parse_many("SELECT 1")
    end

    test "returns error for invalid SQL" do
      assert {:error, reason} = SqlParserEx.parse_many("NOT VALID SQL AT ALL !!!!")
      assert is_binary(reason)
    end

    # parse("") returns {:error, "no statements found..."} while parse_many("") returns
    # {:ok, []} — this asymmetry is intentional: parse/2 requires exactly one statement.
    test "returns empty list for empty input (asymmetric with parse/2)" do
      assert {:ok, []} = SqlParserEx.parse_many("")
    end

    test "returns error for unknown dialect" do
      assert {:error, {:unknown_dialect, :cobol}} =
               SqlParserEx.parse_many("SELECT 1", dialect: :cobol)
    end

    test "parses multi-statement with mysql dialect" do
      assert {:ok, [s1, s2]} =
               SqlParserEx.parse_many("SELECT 1; SELECT 2", dialect: :mysql)

      assert is_map(s1) and map_size(s1) > 0
      assert is_map(s2) and map_size(s2) > 0
    end
  end

  describe "to_sql/2" do
    test "round-trips a simple SELECT" do
      sql = "SELECT id FROM users"
      assert {:ok, ast} = SqlParserEx.parse(sql)
      assert {:ok, reconstructed} = SqlParserEx.to_sql(ast)
      assert is_binary(reconstructed) and reconstructed =~ "SELECT"
      assert {:ok, _reparsed} = SqlParserEx.parse(reconstructed)
    end

    test "preserves negated membership and explicit null ordering" do
      sql = "SELECT id FROM users WHERE id NOT IN (1, 2) ORDER BY id DESC NULLS LAST"
      assert {:ok, ast} = SqlParserEx.parse(sql)
      assert {:ok, ^sql} = SqlParserEx.to_sql(ast)
    end

    test "round-trips postgres-specific syntax" do
      assert {:ok, ast} = SqlParserEx.parse("SELECT $1::int", dialect: :postgres)
      assert {:ok, sql} = SqlParserEx.to_sql(ast, dialect: :postgres)
      assert sql =~ "$1"
      assert {:ok, _reparsed} = SqlParserEx.parse(sql, dialect: :postgres)
    end

    # The dialect: option in to_sql/2 is validated but does not affect output.
    # The Rust NIF uses a dialect-agnostic Display impl — all dialects produce identical SQL.
    test "to_sql dialect option does not affect output (NIF limitation)" do
      assert {:ok, ast} = SqlParserEx.parse("SELECT 1")
      assert {:ok, generic_sql} = SqlParserEx.to_sql(ast, dialect: :generic)
      assert {:ok, postgres_sql} = SqlParserEx.to_sql(ast, dialect: :postgres)
      assert generic_sql == postgres_sql
    end

    test "returns encode_error for non-map input" do
      assert {:error, {:encode_error, reason}} = SqlParserEx.to_sql("not a map")
      assert reason =~ "expected a map"
    end

    test "returns encode_error for non-JSON-encodable value" do
      assert {:error, {:encode_error, _}} = SqlParserEx.to_sql(%{"key" => self()})
    end

    test "returns error for NIF-undeserializable map" do
      assert {:error, reason} = SqlParserEx.to_sql(%{"NotAStatement" => %{}})
      assert is_binary(reason) and reason =~ "deserialization error"
    end

    test "returns error for unknown dialect" do
      assert {:ok, ast} = SqlParserEx.parse("SELECT 1")

      assert {:error, {:unknown_dialect, :cobol}} =
               SqlParserEx.to_sql(ast, dialect: :cobol)
    end
  end

  describe "DML/DDL round-trips" do
    test "INSERT INTO" do
      sql = "INSERT INTO users (id) VALUES (1)"
      assert {:ok, ast} = SqlParserEx.parse(sql)
      assert {:ok, reconstructed} = SqlParserEx.to_sql(ast)
      assert is_binary(reconstructed) and reconstructed =~ "INSERT"
    end

    test "CREATE TABLE" do
      sql = "CREATE TABLE users (id INT)"
      assert {:ok, ast} = SqlParserEx.parse(sql)
      assert {:ok, reconstructed} = SqlParserEx.to_sql(ast)
      assert is_binary(reconstructed) and reconstructed =~ "CREATE"
    end

    test "UPDATE" do
      sql = "UPDATE users SET name = 'Alice' WHERE id = 1"
      assert {:ok, ast} = SqlParserEx.parse(sql)
      assert {:ok, reconstructed} = SqlParserEx.to_sql(ast)
      assert is_binary(reconstructed) and reconstructed =~ "UPDATE"
    end

    test "DROP TABLE" do
      sql = "DROP TABLE users"
      assert {:ok, ast} = SqlParserEx.parse(sql)
      assert {:ok, reconstructed} = SqlParserEx.to_sql(ast)
      assert is_binary(reconstructed) and reconstructed =~ "DROP"
    end
  end

  describe "edge case inputs" do
    test "whitespace-only input returns error" do
      assert {:error, _} = SqlParserEx.parse("   ")
    end

    test "newline-only input returns error" do
      assert {:error, _} = SqlParserEx.parse("\n")
    end

    # parse("   ") returns {:error, _} (tested above) while parse_many("   ") returns
    # {:ok, []} — same asymmetry as empty input: parse/2 requires exactly one statement.
    test "whitespace-only input to parse_many returns empty list" do
      assert {:ok, []} = SqlParserEx.parse_many("   ")
    end
  end

  describe "dialects/0" do
    test "returns list of atoms" do
      assert :postgres in SqlParserEx.dialects()
      assert :generic in SqlParserEx.dialects()
    end

    test "returns all supported dialects" do
      # Deliberate change-detector snapshot — update both here and @valid_dialects when adding dialects.
      expected = ~w(generic ansi postgres mysql sqlite mssql bigquery
                    clickhouse duckdb databricks hive redshift snowflake)a
      assert Enum.sort(SqlParserEx.dialects()) == Enum.sort(expected)
    end

    test "parse/2 succeeds for all supported dialects" do
      for dialect <- SqlParserEx.dialects() do
        assert {:ok, _} = SqlParserEx.parse("SELECT 1", dialect: dialect),
               "failed for dialect #{dialect}"
      end
    end

    test "mssql dialect parses TOP syntax" do
      assert {:ok, _ast} =
               SqlParserEx.parse("SELECT TOP 10 id FROM users", dialect: :mssql)
    end

    test "bigquery dialect parses backtick-quoted identifiers" do
      assert {:ok, _ast} =
               SqlParserEx.parse("SELECT `id` FROM `dataset.users`", dialect: :bigquery)
    end
  end
end
