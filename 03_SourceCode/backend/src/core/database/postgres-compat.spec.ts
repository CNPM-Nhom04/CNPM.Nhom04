import {
  mysqlSqlToPostgres,
  restoreCamelCaseResultKeys,
} from "./postgres-compat";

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

  it("restores camelCase result keys without changing SQL alias semantics", () => {
    expect(
      mysqlSqlToPostgres(
        "SELECT CAST(u.id AS CHAR) unitId,u.unit_name AS unitName,u.status status_code FROM units u",
      ),
    ).toEqual({
      sql: "SELECT CAST(u.id AS TEXT) unitId,u.unit_name AS unitName,u.status status_code FROM units u",
      params: [],
    });
    expect(
      restoreCamelCaseResultKeys(
        "SELECT CAST(u.id AS CHAR) unitId,u.unit_name AS unitName,u.status status_code FROM units u",
        [{ unitid: "1", unitname: "Khoa", status_code: "ACTIVE" }],
      ),
    ).toEqual([
      { unitId: "1", unitName: "Khoa", status_code: "ACTIVE" },
    ]);
  });

  it("restores aliases in nested and SELECT-without-FROM queries", () => {
    const query =
      "SELECT (SELECT COUNT(*) AS innerCount FROM users) totalUsers, u.name AS unitName FROM units u UNION SELECT 1 AS currentValue";
    expect(
      mysqlSqlToPostgres(query),
    ).toEqual({
      sql: query,
      params: [],
    });
    expect(
      restoreCamelCaseResultKeys(query, [
        { totalusers: "3", unitname: "Khoa" },
      ]),
    ).toEqual([{ totalUsers: "3", unitName: "Khoa" }]);
    expect(
      restoreCamelCaseResultKeys("SELECT 1 AS currentValue", [
        { currentvalue: 1 },
      ]),
    ).toEqual([{ currentValue: 1 }]);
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

  it("keeps explicit types on nullable date parameters", () => {
    expect(
      mysqlSqlToPostgres(
        "UPDATE student_course_results SET passed_at=IF(CAST(? AS DATETIME) IS NULL,NULL,DATE_SUB(CAST(? AS DATETIME),INTERVAL 7 HOUR)) WHERE id=?",
        [null, null, "9"],
      ),
    ).toEqual({
      sql: "UPDATE student_course_results SET passed_at=(CASE WHEN CAST($1 AS TIMESTAMP) IS NULL THEN NULL ELSE (CAST($2 AS TIMESTAMP) - INTERVAL '7 hours') END) WHERE id=$3",
      params: [null, null, "9"],
    });
  });

  it("converts TIMESTAMPADD used by session validation and reset-token throttling", () => {
    expect(
      mysqlSqlToPostgres(
        "UPDATE auth_sessions SET last_seen_at=UTC_TIMESTAMP(6) WHERE id=? AND user_id=? AND revoked_at IS NULL AND expires_at>UTC_TIMESTAMP(6) AND last_seen_at>TIMESTAMPADD(MINUTE,-timeout_minutes,UTC_TIMESTAMP(6))",
        ["session-id", "user-id"],
      ),
    ).toEqual({
      sql: "UPDATE auth_sessions SET last_seen_at=CURRENT_TIMESTAMP WHERE id=$1 AND user_id=$2 AND revoked_at IS NULL AND expires_at>CURRENT_TIMESTAMP AND last_seen_at>(CURRENT_TIMESTAMP + (-timeout_minutes * INTERVAL '1 minute'))",
      params: ["session-id", "user-id"],
    });
    expect(
      mysqlSqlToPostgres(
        "SELECT id FROM password_reset_tokens WHERE created_at>TIMESTAMPADD(SECOND,-60,UTC_TIMESTAMP(6))",
      ),
    ).toEqual({
      sql: "SELECT id FROM password_reset_tokens WHERE created_at>(CURRENT_TIMESTAMP + (-60 * INTERVAL '1 second'))",
      params: [],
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
