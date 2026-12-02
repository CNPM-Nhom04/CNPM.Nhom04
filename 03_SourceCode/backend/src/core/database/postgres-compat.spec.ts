import { mysqlSqlToPostgres } from "./postgres-compat";

describe("mysqlSqlToPostgres", () => {
  it("converts positional parameters and expands IN arrays", () => {
    expect(
      mysqlSqlToPostgres("SELECT id FROM users WHERE id IN (?) AND status=?", [
        [2, 3],
        "ACTIVE",
      ]),
    ).toEqual({
      sql: "SELECT id FROM users WHERE id IN ($1, $2) AND status=$3",
      params: [2, 3, "ACTIVE"],
    });
  });

  it("rewrites MySQL expressions and aggregate ordering", () => {
    expect(
      mysqlSqlToPostgres(
        "SELECT CAST(id AS CHAR),DATE_FORMAT(created_at,'%Y-%m-%d'),GROUP_CONCAT(DISTINCT role_name ORDER BY id SEPARATOR ', ') FROM users WHERE LOCATE(?,name)>0",
        ["An"],
      ),
    ).toEqual({
      sql: "SELECT CAST(id AS TEXT),mysql_date_format(created_at,'%Y-%m-%d'),STRING_AGG(DISTINCT role_name, ', ' ORDER BY id) FROM users WHERE STRPOS(name, $1)>0",
      params: ["An"],
    });
  });

  it("rewrites duplicate-key updates and returns generated IDs", () => {
    expect(
      mysqlSqlToPostgres(
        "INSERT INTO system_settings(setting_key,value_type) VALUES(?,?) ON DUPLICATE KEY UPDATE value_type=VALUES(value_type)",
        ["key", "STRING"],
      ),
    ).toEqual({
      sql: "INSERT INTO system_settings(setting_key,value_type) VALUES($1,$2) ON CONFLICT (setting_key) DO UPDATE SET value_type=EXCLUDED.value_type RETURNING id",
      params: ["key", "STRING"],
    });
  });

  it("preserves question marks inside SQL string literals", () => {
    expect(mysqlSqlToPostgres("SELECT '?' AS marker WHERE id=?", [5])).toEqual({
      sql: "SELECT '?' AS marker WHERE id=$1",
      params: [5],
    });
  });

  it("converts MySQL date arithmetic and boolean checks", () => {
    expect(
      mysqlSqlToPostgres(
        "UPDATE student_course_results SET passed_at=IF(?=1,UTC_TIMESTAMP(6),DATE_SUB(CAST(? AS DATETIME),INTERVAL 7 HOUR)) WHERE id=? AND must_change_password=0",
        [true, "2026-12-02 10:00:00", 9],
      ),
    ).toEqual({
      sql: "UPDATE student_course_results SET passed_at=(CASE WHEN $1 IS TRUE THEN CURRENT_TIMESTAMP ELSE (CAST($2 AS TIMESTAMP) - INTERVAL '7 hours') END) WHERE id=$3 AND must_change_password IS FALSE",
      params: [true, "2026-12-02 10:00:00", 9],
    });
  });

  it("makes INSERT IGNORE idempotent for PostgreSQL", () => {
    expect(
      mysqlSqlToPostgres("INSERT IGNORE INTO role_permissions(role_id) VALUES(?)", [4]),
    ).toEqual({
      sql: "INSERT INTO role_permissions(role_id) VALUES($1) ON CONFLICT DO NOTHING RETURNING 1 AS affected",
      params: [4],
    });
  });

  it("leaves native PostgreSQL placeholders from TypeORM builders intact", () => {
    expect(mysqlSqlToPostgres("SELECT id FROM users WHERE id=$1", [9])).toEqual({
      sql: "SELECT id FROM users WHERE id=$1",
      params: [9],
    });
  });
});
