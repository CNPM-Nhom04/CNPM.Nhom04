import { PostgresQueryRunner } from "typeorm/driver/postgres/PostgresQueryRunner";

const autoIdTables = new Set([
  "academic_terms",
  "admission_subscriptions",
  "api_access_logs",
  "api_clients",
  "api_scopes",
  "approval_actions",
  "approval_requests",
  "audit_logs",
  "course_offerings",
  "course_outline_versions",
  "course_registrations",
  "course_versions",
  "courses",
  "curriculum_courses",
  "curriculum_groups",
  "curriculum_prerequisites",
  "education_levels",
  "grade_policies",
  "grade_revisions",
  "graduation_events",
  "import_batches",
  "import_errors",
  "import_rows",
  "knowledge_blocks",
  "majors",
  "migrations",
  "notification_deliveries",
  "notifications",
  "organizational_units",
  "password_reset_tokens",
  "permissions",
  "program_learning_outcomes",
  "program_review_documents",
  "program_review_minutes",
  "program_version_tracks",
  "program_versions",
  "public_documents",
  "registration_period_scopes",
  "registration_periods",
  "roles",
  "student_classes",
  "student_course_results",
  "student_program_assignments",
  "students",
  "study_tracks",
  "system_settings",
  "thesis_defenses",
  "thesis_supervisors",
  "thesis_topics",
  "training_programs",
  "user_scopes",
  "users",
]);

function splitTopLevel(input: string, delimiter: string): string[] {
  const parts: string[] = [];
  let start = 0;
  let depth = 0;
  let quote: "'" | '"' | "`" | null = null;
  for (let index = 0; index < input.length; index++) {
    const char = input[index];
    if (quote) {
      if (char === quote && input[index - 1] !== "\\") quote = null;
      continue;
    }
    if (char === "'" || char === '"' || char === "`") quote = char;
    else if (char === "(") depth++;
    else if (char === ")") depth--;
    else if (depth === 0 && input.startsWith(delimiter, index)) {
      parts.push(input.slice(start, index));
      start = index + delimiter.length;
      index += delimiter.length - 1;
    }
  }
  parts.push(input.slice(start));
  return parts;
}

function camelCaseAlias(item: string): string | undefined {
  const expression = item.trim();
  const isCamelCase = (alias: string) =>
    /^[a-z][A-Za-z0-9_$]*$/.test(alias) && /[a-z][A-Z]/.test(alias);

  const explicit = /^(.*?)(\s+AS\s+)([A-Za-z_][A-Za-z0-9_$]*)$/i.exec(
    expression,
  );
  if (explicit && isCamelCase(explicit[3])) {
    return explicit[3];
  }

  const implicit = /^(.*\S)(\s+)([A-Za-z_][A-Za-z0-9_$]*)$/.exec(expression);
  if (implicit && isCamelCase(implicit[3])) {
    return implicit[3];
  }
  return undefined;
}

function camelCaseSelectAliases(sql: string): string[] {
  const ranges: Array<{ start: number; end: number }> = [];
  const pendingSelects = new Map<number, number>();
  let depth = 0;
  let quote: "'" | '"' | "`" | null = null;
  let lineComment = false;
  let blockComment = false;

  for (let index = 0; index < sql.length; ) {
    const char = sql[index];
    const next = sql[index + 1];
    if (lineComment) {
      if (char === "\n") lineComment = false;
      index++;
      continue;
    }
    if (blockComment) {
      if (char === "*" && next === "/") {
        blockComment = false;
        index += 2;
      } else {
        index++;
      }
      continue;
    }
    if (quote) {
      if (char === quote && next === quote) {
        index += 2;
      } else if (char === quote && sql[index - 1] !== "\\") {
        quote = null;
        index++;
      } else {
        index++;
      }
      continue;
    }
    if (char === "-" && next === "-") {
      lineComment = true;
      index += 2;
      continue;
    }
    if (char === "/" && next === "*") {
      blockComment = true;
      index += 2;
      continue;
    }
    if (char === "'" || char === '"' || char === "`") {
      quote = char;
      index++;
      continue;
    }
    if (char === "(") {
      depth++;
      index++;
      continue;
    }
    if (char === ")") {
      const start = pendingSelects.get(depth);
      if (start !== undefined) {
        ranges.push({ start, end: index });
        pendingSelects.delete(depth);
      }
      depth = Math.max(0, depth - 1);
      index++;
      continue;
    }
    if (char === ";") {
      const start = pendingSelects.get(depth);
      if (start !== undefined) {
        ranges.push({ start, end: index });
        pendingSelects.delete(depth);
      }
      index++;
      continue;
    }
    if (/[A-Za-z_]/.test(char)) {
      const wordStart = index;
      index++;
      while (index < sql.length && /[A-Za-z0-9_$]/.test(sql[index])) index++;
      const word = sql.slice(wordStart, index).toUpperCase();
      const start = pendingSelects.get(depth);
      if (word === "SELECT") {
        if (start !== undefined) ranges.push({ start, end: wordStart });
        pendingSelects.set(depth, index);
      } else if (word === "FROM" || word === "UNION") {
        if (start !== undefined) {
          ranges.push({ start, end: wordStart });
          pendingSelects.delete(depth);
        }
      }
      continue;
    }
    index++;
  }

  for (const start of pendingSelects.values()) {
    ranges.push({ start, end: sql.length });
  }

  const aliases = new Set<string>();
  for (const { start, end } of ranges) {
    for (const item of splitTopLevel(sql.slice(start, end), ",")) {
      const alias = camelCaseAlias(item);
      if (alias) aliases.add(alias);
    }
  }
  return [...aliases];
}

export function restoreCamelCaseResultKeys(
  sql: string,
  result: unknown,
): unknown {
  if (!Array.isArray(result)) return result;
  const aliases = camelCaseSelectAliases(sql);
  if (!aliases.length) return result;

  return result.map((row: unknown) => {
    if (typeof row !== "object" || row === null || Array.isArray(row)) {
      return row;
    }
    const restored: Record<string, unknown> = { ...row };
    for (const alias of aliases) {
      const lowered = alias.toLowerCase();
      if (lowered !== alias && lowered in restored && !(alias in restored)) {
        restored[alias] = restored[lowered];
        delete restored[lowered];
      }
    }
    return restored;
  });
}

function rewriteCalls(
  sql: string,
  name: string,
  rewrite: (body: string) => string,
): string {
  const matcher = new RegExp(`\\b${name}\\s*\\(`, "ig");
  let match: RegExpExecArray | null;
  let output = "";
  let last = 0;
  while ((match = matcher.exec(sql))) {
    const open = matcher.lastIndex - 1;
    let depth = 1;
    let quote: "'" | '"' | "`" | null = null;
    let close = open + 1;
    for (; close < sql.length && depth; close++) {
      const char = sql[close];
      if (quote) {
        if (char === quote && sql[close - 1] !== "\\") quote = null;
      } else if (char === "'" || char === '"' || char === "`") quote = char;
      else if (char === "(") depth++;
      else if (char === ")") depth--;
    }
    if (depth !== 0) continue;
    output += sql.slice(last, match.index) + rewrite(sql.slice(open + 1, close - 1));
    last = close;
    matcher.lastIndex = close;
  }
  return output + sql.slice(last);
}

function rewriteGroupConcat(body: string): string {
  const separatorAt = body.toUpperCase().lastIndexOf(" SEPARATOR ");
  const separator =
    separatorAt < 0 ? "','" : body.slice(separatorAt + " SEPARATOR ".length).trim();
  const withoutSeparator = separatorAt < 0 ? body : body.slice(0, separatorAt).trim();
  const orderAt = withoutSeparator.toUpperCase().indexOf(" ORDER BY ");
  const expression = (orderAt < 0
    ? withoutSeparator
    : withoutSeparator.slice(0, orderAt)
  ).trim();
  const order = orderAt < 0 ? "" : withoutSeparator.slice(orderAt + 10).trim();
  const distinct = /^DISTINCT\s+/i.test(expression);
  const value = expression.replace(/^DISTINCT\s+/i, "");
  return `STRING_AGG(${distinct ? "DISTINCT " : ""}${value}, ${separator}${order ? ` ORDER BY ${order}` : ""})`;
}

function rewriteLocate(body: string): string {
  const [needle, haystack, ...rest] = splitTopLevel(body, ",");
  if (!needle || !haystack || rest.length) return `LOCATE(${body})`;
  return `STRPOS(${haystack.trim()}, ${needle.trim()})`;
}

function rewriteIf(body: string): string {
  const [condition, yes, no, ...rest] = splitTopLevel(body, ",");
  if (!condition || !yes || no === undefined || rest.length) return `IF(${body})`;
  return `(CASE WHEN ${condition.trim()} THEN ${yes.trim()} ELSE ${no.trim()} END)`;
}

function rewriteDateArithmetic(body: string, operation: "ADD" | "SUB"): string {
  const [value, interval, ...rest] = splitTopLevel(body, ",");
  const parsed = interval?.trim().match(/^INTERVAL\s+(.+?)\s+(HOUR|DAY|MONTH|MINUTE|SECOND)$/i);
  if (!value || !parsed || rest.length) return `DATE_${operation}(${body})`;
  const amount = parsed[1].trim().replace(/^['"]|['"]$/g, "");
  const unit = parsed[2].toLowerCase();
  return `(${value.trim()} ${operation === "ADD" ? "+" : "-"} INTERVAL '${amount} ${unit}${unit.endsWith("s") ? "" : "s"}')`;
}

function rewriteTimestampAdd(body: string): string {
  const [unitPart, amount, value, ...rest] = splitTopLevel(body, ",");
  const intervalByUnit: Record<string, string> = {
    MICROSECOND: "1 microsecond",
    SECOND: "1 second",
    MINUTE: "1 minute",
    HOUR: "1 hour",
    DAY: "1 day",
    WEEK: "1 week",
    MONTH: "1 month",
    QUARTER: "3 months",
    YEAR: "1 year",
  };
  const interval = unitPart
    ? intervalByUnit[unitPart.trim().toUpperCase()]
    : undefined;
  if (!interval || !amount?.trim() || !value?.trim() || rest.length)
    return `TIMESTAMPADD(${body})`;
  return `(${value.trim()} + (${amount.trim()} * INTERVAL '${interval}'))`;
}

function rewriteDuplicateKey(sql: string): string {
  const match = sql.match(/\bON\s+DUPLICATE\s+KEY\s+UPDATE\b/i);
  if (!match) return sql;
  const table = sql.match(/\bINSERT\s+INTO\s+([\w"`]+)/i)?.[1]?.replace(/["`]/g, "");
  const conflictColumns: Record<string, string> = {
    graduation_policies: "program_version_track_id",
    graduation_evidence: "assignment_id",
    student_class_memberships: "student_id, class_id",
    program_ui_details: "program_version_id",
    system_settings: "setting_key",
    admission_subscriptions: "fingerprint",
  };
  const target = table && conflictColumns[table];
  if (!target) throw new Error(`PostgreSQL conflict target is not mapped for ${table || "INSERT"}`);
  const assignments = sql.slice(match.index! + match[0].length).trim();
  if (/^id\s*=\s*id\s*$/i.test(assignments) || /^student_id\s*=\s*student_id\s*$/i.test(assignments)) {
    return `${sql.slice(0, match.index)}ON CONFLICT (${target}) DO NOTHING`;
  }
  const translated = assignments
    .replace(/\bVALUES\s*\(\s*([\w]+)\s*\)/gi, "EXCLUDED.$1")
    .replace(/\bUTC_TIMESTAMP\s*\(\s*\d*\s*\)/gi, "CURRENT_TIMESTAMP");
  return `${sql.slice(0, match.index)}ON CONFLICT (${target}) DO UPDATE SET ${translated}`;
}

function translateQuestionMarks(sql: string, input: unknown[] = []) {
  if (/\$\d+\b/.test(sql)) return { sql, params: input };
  const params: unknown[] = [];
  let output = "";
  let quote: "'" | '"' | "`" | null = null;
  let lineComment = false;
  let blockComment = false;
  let inputIndex = 0;
  for (let index = 0; index < sql.length; index++) {
    const char = sql[index];
    const next = sql[index + 1];
    if (lineComment) {
      output += char;
      if (char === "\n") lineComment = false;
      continue;
    }
    if (blockComment) {
      output += char;
      if (char === "*" && next === "/") {
        output += next;
        index++;
        blockComment = false;
      }
      continue;
    }
    if (quote) {
      output += char;
      if (char === quote && next === quote) {
        output += next;
        index++;
      } else if (char === quote && sql[index - 1] !== "\\") quote = null;
      continue;
    }
    if (char === "-" && next === "-") {
      output += char + next;
      index++;
      lineComment = true;
    } else if (char === "/" && next === "*") {
      output += char + next;
      index++;
      blockComment = true;
    } else if (char === "'" || char === '"' || char === "`") {
      quote = char;
      output += char;
    } else if (char === "?") {
      const value = input[inputIndex++];
      const arrayContext = Array.isArray(value) && /\b(?:NOT\s+)?IN\s*\(\s*$/.test(output) && /^\s*\)/.test(sql.slice(index + 1));
      const values = arrayContext ? (value as unknown[]) : [value];
      if (arrayContext) {
        output = output.replace(/\b((?:NOT\s+)?IN)\s*\(\s*$/, "$1 (");
        output += values.length
          ? values.map((item) => {
              params.push(item);
              return `$${params.length}`;
            }).join(", ")
          : "NULL";
      } else {
        params.push(value);
        output += `$${params.length}`;
      }
    } else output += char;
  }
  if (inputIndex !== input.length) {
    throw new Error(`SQL parameter mismatch: used ${inputIndex}, received ${input.length}`);
  }
  return { sql: output, params };
}

export function mysqlSqlToPostgres(sql: string, parameters: unknown[] = []) {
  let translated = sql
    .replace(/`([^`]+)`/g, '"$1"')
    .replace(/\bCAST\s*\(([^()]+)\s+AS\s+CHAR\s*\)/gi, "CAST($1 AS TEXT)")
    .replace(/\bCAST\s*\(([^()]+)\s+AS\s+DATETIME\s*\)/gi, "CAST($1 AS TIMESTAMP)")
    .replace(/\bIFNULL\s*\(/gi, "COALESCE(")
    .replace(/\bUTC_TIMESTAMP\s*\(\s*\d*\s*\)/gi, "CURRENT_TIMESTAMP")
    .replace(/\bSET\s+time_zone\s*=\s*'[^']*'/gi, "SET TIME ZONE 'UTC'")
    .replace(/\bLOCK\s+IN\s+SHARE\s+MODE\b/gi, "FOR SHARE")
    .replace(/\bDATE_FORMAT\s*\(/gi, "mysql_date_format(")
    .replace(/\bINSERT\s+IGNORE\s+INTO\b/gi, "INSERT INTO");
  translated = rewriteCalls(translated, "GROUP_CONCAT", rewriteGroupConcat);
  translated = rewriteCalls(translated, "LOCATE", rewriteLocate);
  translated = rewriteCalls(translated, "IF", rewriteIf);
  translated = rewriteCalls(translated, "DATE_SUB", (body) => rewriteDateArithmetic(body, "SUB"));
  translated = rewriteCalls(translated, "DATE_ADD", (body) => rewriteDateArithmetic(body, "ADD"));
  translated = rewriteCalls(translated, "TIMESTAMPADD", rewriteTimestampAdd);
  translated = translated.replace(
    /\bINTERVAL\s+(\d+)\s+(HOUR|DAY|MONTH|MINUTE|SECOND)\b/gi,
    "INTERVAL '$1 $2s'",
  ).replace(/\b([\w.]*must_change_password)\s*=\s*0\b/gi, "$1 IS FALSE")
    .replace(/\b([\w.]*must_change_password)\s*=\s*1\b/gi, "$1 IS TRUE");
  translated = rewriteDuplicateKey(translated);
  if (/^\s*INSERT\s+INTO\b/i.test(translated) && /\bINSERT\s+IGNORE\s+INTO\b/i.test(sql) && !/\bON\s+CONFLICT\b/i.test(translated)) {
    translated = `${translated} ON CONFLICT DO NOTHING`;
  }
  const bound = translateQuestionMarks(translated, parameters);
  bound.sql = bound.sql
    .replace(/(\$\d+)\s*=\s*1\b/g, "$1 IS TRUE")
    .replace(/(\$\d+)\s*=\s*0\b/g, "$1 IS FALSE");
  const insertTable = bound.sql.match(/^\s*INSERT\s+INTO\s+([\w"]+)/i)?.[1]?.replaceAll('"', "");
  if (insertTable && !/\bRETURNING\b/i.test(bound.sql)) {
    bound.sql += autoIdTables.has(insertTable)
      ? " RETURNING id"
      : " RETURNING 1 AS affected";
  }
  return bound;
}

const originalQuery = PostgresQueryRunner.prototype.query;
PostgresQueryRunner.prototype.query = async function (
  query: string,
  parameters?: unknown[],
  useStructuredResult = false,
) {
  const sql = mysqlSqlToPostgres(query, parameters || []);
  const result = await originalQuery.call(this, sql.sql, sql.params, useStructuredResult);
  if (useStructuredResult) {
    if (
      /^\s*SELECT\b/i.test(query) &&
      result &&
      typeof result === "object" &&
      Array.isArray(result.records)
    ) {
      const records = restoreCamelCaseResultKeys(query, result.records);
      result.records = records;
      result.raw = records;
    }
    return result;
  }
  if (/^\s*INSERT\b/i.test(sql.sql)) {
    const rows = Array.isArray(result) ? result : [];
    return {
      insertId: rows[0]?.id,
      affectedRows: rows.length,
    };
  }
  if (/^\s*(?:UPDATE|DELETE)\b/i.test(sql.sql)) {
    return {
      affectedRows: Array.isArray(result) && Array.isArray(result[0]) ? result[1] : 0,
    };
  }
  return restoreCamelCaseResultKeys(query, result);
};
