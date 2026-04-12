use rustler::{Atom, Error, NifResult};
use sqlparser::dialect::{
    AnsiDialect, BigQueryDialect, ClickHouseDialect, DatabricksDialect, DuckDbDialect,
    GenericDialect, HiveDialect, MsSqlDialect, MySqlDialect, PostgreSqlDialect, RedshiftSqlDialect,
    SQLiteDialect, SnowflakeDialect,
};
use sqlparser::parser::{Parser, ParserError};

mod atoms {
    rustler::atoms! { ok, error }
}

fn dialect_from_str(name: &str) -> Option<Box<dyn sqlparser::dialect::Dialect>> {
    match name {
        "generic" => Some(Box::new(GenericDialect {})),
        "ansi" => Some(Box::new(AnsiDialect {})),
        "postgres" => Some(Box::new(PostgreSqlDialect {})),
        "mysql" => Some(Box::new(MySqlDialect {})),
        "sqlite" => Some(Box::new(SQLiteDialect {})),
        "mssql" => Some(Box::new(MsSqlDialect {})),
        "bigquery" => Some(Box::new(BigQueryDialect {})),
        "clickhouse" => Some(Box::new(ClickHouseDialect {})),
        "duckdb" => Some(Box::new(DuckDbDialect {})),
        "databricks" => Some(Box::new(DatabricksDialect {})),
        "hive" => Some(Box::new(HiveDialect {})),
        "redshift" => Some(Box::new(RedshiftSqlDialect {})),
        "snowflake" => Some(Box::new(SnowflakeDialect {})),
        _ => None,
    }
}

fn map_parser_error(e: ParserError) -> Error {
    let msg = match e {
        ParserError::TokenizerError(s) => format!("tokenizer error: {}", s),
        ParserError::ParserError(s) => format!("sql parser error: {}", s),
        ParserError::RecursionLimitExceeded => "recursion limit exceeded".to_string(),
    };
    Error::Term(Box::new(msg))
}

#[rustler::nif(schedule = "DirtyCpu")]
fn parse_sql(sql: String, dialect: String) -> NifResult<(Atom, String)> {
    let dialect_box = dialect_from_str(&dialect)
        .ok_or_else(|| Error::Term(Box::new(format!("unknown dialect: {}", dialect))))?;

    let statements = Parser::parse_sql(&*dialect_box, &sql).map_err(map_parser_error)?;

    let json = serde_json::to_string(&statements)
        .map_err(|e| Error::Term(Box::new(format!("serialization error: {}", e))))?;

    Ok((atoms::ok(), json))
}

#[rustler::nif(schedule = "DirtyCpu")]
fn to_sql(json: String, dialect: String) -> NifResult<(Atom, String)> {
    dialect_from_str(&dialect)
        .ok_or_else(|| Error::Term(Box::new(format!("unknown dialect: {}", dialect))))?;

    let statements: Vec<sqlparser::ast::Statement> = serde_json::from_str(&json)
        .map_err(|e| Error::Term(Box::new(format!("deserialization error: {}", e))))?;

    let sql_out = statements
        .first()
        .map(|s| s.to_string())
        .ok_or_else(|| Error::Term(Box::new("no statements in AST".to_string())))?;

    Ok((atoms::ok(), sql_out))
}

rustler::init!("Elixir.SqlParserEx.Native");
