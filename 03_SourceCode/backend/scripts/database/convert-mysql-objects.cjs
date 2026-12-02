const fs = require("node:fs");
const path = require("node:path");
const { statements } = require("./sql-statements.cjs");

const sourcePath = path.resolve(__dirname, "../../src/core/database/ctdt.sql");
const outputPath = path.resolve(__dirname, "../../../../supabase/migrations/20261202000000_mysql_objects.sql");
const castOutputPath = path.resolve(__dirname, "mysql-pgloader-casts.load");

function stripVersionComments(sql) {
  return sql.replace(/\/\*!\d*\s*([\s\S]*?)\*\//g, "$1");
}

function splitTopLevel(input, delimiter) {
  const parts = [];
  let start = 0;
  let depth = 0;
  let quote = null;
  for (let i = 0; i < input.length; i++) {
    const char = input[i];
    if (quote) {
      if (char === quote && input[i - 1] !== "\\") quote = null;
    } else if (["'", '"', "`"].includes(char)) quote = char;
    else if (char === "(") depth++;
    else if (char === ")") depth--;
    else if (depth === 0 && input.startsWith(delimiter, i)) {
      parts.push(input.slice(start, i));
      start = i + delimiter.length;
      i += delimiter.length - 1;
    }
  }
  parts.push(input.slice(start));
  return parts;
}

function rewriteCall(sql, name, callback) {
  const matcher = new RegExp(`\\b${name}\\s*\\(`, "ig");
  let match;
  let output = "";
  let last = 0;
  while ((match = matcher.exec(sql))) {
    const open = matcher.lastIndex - 1;
    let depth = 1;
    let quote = null;
    let close = open + 1;
    for (; close < sql.length && depth; close++) {
      const char = sql[close];
      if (quote) {
        if (char === quote && sql[close - 1] !== "\\") quote = null;
      } else if (["'", '"', "`"].includes(char)) quote = char;
      else if (char === "(") depth++;
      else if (char === ")") depth--;
    }
    if (depth) continue;
    output += sql.slice(last, match.index) + callback(sql.slice(open + 1, close - 1));
    last = close;
    matcher.lastIndex = close;
  }
  return output + sql.slice(last);
}

function rewriteGroupConcat(body) {
  const separatorAt = body.toUpperCase().lastIndexOf(" SEPARATOR ");
  const separator = separatorAt < 0 ? "','" : body.slice(separatorAt + 10).trim();
  const core = separatorAt < 0 ? body : body.slice(0, separatorAt).trim();
  const orderAt = core.toUpperCase().indexOf(" ORDER BY ");
  const valuePart = orderAt < 0 ? core : core.slice(0, orderAt).trim();
  const order = orderAt < 0 ? "" : core.slice(orderAt + 10).trim();
  const distinct = /^DISTINCT\s+/i.test(valuePart);
  const value = valuePart.replace(/^DISTINCT\s+/i, "");
  return `STRING_AGG(${distinct ? "DISTINCT " : ""}${value}, ${separator}${order ? ` ORDER BY ${order}` : ""})`;
}

function convertSql(sql) {
  let result = stripVersionComments(sql)
    .replace(/`([^`]+)`/g, '"$1"')
    .replace(/\bCAST\s*\(([^()]+)\s+AS\s+CHAR\s*\)/gi, "CAST($1 AS TEXT)")
    .replace(/\bIFNULL\s*\(/gi, "COALESCE(")
    .replace(/\bUTC_TIMESTAMP\s*\(\s*\d*\s*\)/gi, "CURRENT_TIMESTAMP")
    .replace(/\bINTERVAL\s+(\d+)\s+(HOUR|DAY|MONTH|MINUTE|SECOND)\b/gi, "INTERVAL '$1 $2s'")
    .replace(/\bDATE_FORMAT\s*\(/gi, "mysql_date_format(")
    .replace(/\bLOCK\s+IN\s+SHARE\s+MODE\b/gi, "FOR SHARE")
    .replace(/\s*<=>\s*/g, " IS NOT DISTINCT FROM ");
  result = rewriteCall(result, "GROUP_CONCAT", rewriteGroupConcat);
  result = rewriteCall(result, "LOCATE", (body) => {
    const [needle, haystack, ...rest] = splitTopLevel(body, ",");
    return !needle || !haystack || rest.length
      ? `LOCATE(${body})`
      : `STRPOS(${haystack.trim()}, ${needle.trim()})`;
  });
  result = rewriteCall(result, "IF", (body) => {
    const [condition, yes, no, ...rest] = splitTopLevel(body, ",");
    return !condition || !yes || no === undefined || rest.length
      ? `IF(${body})`
      : `(CASE WHEN ${condition.trim()} THEN ${yes.trim()} ELSE ${no.trim()} END)`;
  });
  return result;
}

function convertRoutine(statement) {
  const clean = stripVersionComments(statement).replaceAll("`", "").trim();
  const trigger = clean.match(
    /CREATE\s+TRIGGER\s+(\w+)\s+(BEFORE|AFTER)\s+(INSERT|UPDATE|DELETE)\s+ON\s+(\w+)\s+FOR\s+EACH\s+ROW\s+([\s\S]+)$/i,
  );
  if (trigger) {
    const [, name, timing, event, table, sourceBody] = trigger;
    const rawBody = sourceBody.trim().replace(/^BEGIN\s*/i, "").replace(/\s*END\s*$/i, "");
    const declarations = [];
    let body = convertSql(rawBody)
      .replace(/\bDECLARE\s+(\w+)\s+([^;]+);/gi, (_all, variable, type) => {
        declarations.push(`${variable} ${type.replace(/\bUNSIGNED\b/gi, "")};`);
        return "";
      })
      .replace(/SIGNAL\s+SQLSTATE\s+'45000'\s+SET\s+MESSAGE_TEXT\s*=\s*'((?:''|[^'])*)'/gi, (_all, message) => `RAISE EXCEPTION '%', '${message}'`)
      .replace(/\bSET\s+(NEW\.[\w]+)\s*=/gi, "$1 :=");
    if (!/;\s*$/.test(body)) body += ";";
    const returnRecord = event.toUpperCase() === "DELETE" ? "OLD" : "NEW";
    const declarationClause = declarations.length ? `DECLARE ${declarations.join(" ")} ` : "";
    return `CREATE OR REPLACE FUNCTION ${name}_pg() RETURNS trigger LANGUAGE plpgsql AS $trigger$ ${declarationClause}BEGIN\n${body}\nRETURN ${returnRecord};\nEND; $trigger$;\nDROP TRIGGER IF EXISTS ${name} ON public.${table};\nCREATE TRIGGER ${name} ${timing} ${event} ON public.${table} FOR EACH ROW EXECUTE FUNCTION ${name}_pg();`;
  }

  const fn = clean.match(
    /CREATE\s+FUNCTION\s+(\w+)\s*\(([^)]*)\)\s*RETURNS\s+tinyint\s*\(\s*1\s*\)[\s\S]*?\bBEGIN([\s\S]*)END\s*$/i,
  );
  if (fn) {
    const [, name, args, rawBody] = fn;
    const declarations = [];
    const body = convertSql(rawBody.trim())
      .replace(/\bDECLARE\s+(\w+)\s+([^;]+);/gi, (_all, variable, type) => {
        declarations.push(`${variable} ${type.replace(/\bUNSIGNED\b/gi, "")};`);
        return "";
      })
      .replace(/\bUNSIGNED\b/gi, "");
    const argsPg = args.replace(/\bUNSIGNED\b/gi, "");
    const declarationClause = declarations.length ? `DECLARE ${declarations.join(" ")} ` : "";
    return `CREATE OR REPLACE FUNCTION ${name}(${argsPg}) RETURNS integer LANGUAGE plpgsql STABLE AS $function$ ${declarationClause}BEGIN\n${body}\nEND; $function$;`;
  }
  return null;
}

const source = fs.readFileSync(sourcePath, "utf8");
const dumpStatements = statements(source);
const routines = dumpStatements.map(convertRoutine).filter(Boolean);
const tableDefinitions = dumpStatements
  .map((statement) => {
    const match = stripVersionComments(statement).match(
      /\bCREATE\s+TABLE\s+(?:IF\s+NOT\s+EXISTS\s+)?`?(\w+)`?\s*\(([\s\S]*)\)\s*ENGINE\s*=/i,
    );
    if (!match) return null;
    const [, name, body] = match;
    const columns = splitTopLevel(body, ",")
      .map((definition) => definition.match(/^\s*`([^`]+)`\s+([\s\S]*)$/))
      .filter(Boolean)
      .map((column) => ({ name: column[1], definition: column[2] }));
    return { name, columns, definitions: splitTopLevel(body, ",") };
  })
  .filter(Boolean);
const tables = tableDefinitions.map(({ name }) => name);
const views = [];
for (const statement of dumpStatements) {
  const clean = stripVersionComments(statement).replaceAll("`", "").trim();
  const view = clean.match(/CREATE\s+ALGORITHM\s*=\s*UNDEFINED\s+SQL\s+SECURITY\s+DEFINER\s+VIEW\s+(\w+)\s+AS\s+([\s\S]+?)(?:\s+WITH\s+CASCADED\s+CHECK\s+OPTION)?\s*$/i);
  if (view) views.push({ name: view[1], sql: convertSql(view[2].replace(/;\s*$/, "")) });
}

const viewNames = new Set(views.map((view) => view.name.toLowerCase()));
const orderedViews = [];
const pendingViews = [...views];
while (pendingViews.length) {
  const index = pendingViews.findIndex((view) => {
    const dependencies = [...view.sql.matchAll(/\b(vw_[a-z0-9_]+)\b/gi)].map((match) => match[1].toLowerCase());
    return dependencies.every((name) => !viewNames.has(name) || orderedViews.some((done) => done.name.toLowerCase() === name));
  });
  if (index < 0) throw new Error(`View dependency cycle: ${pendingViews.map((view) => view.name).join(", ")}`);
  orderedViews.push(pendingViews.splice(index, 1)[0]);
}

const formatFunction = `CREATE OR REPLACE FUNCTION mysql_date_format(value anyelement, format text) RETURNS text LANGUAGE plpgsql IMMUTABLE STRICT AS $format$
DECLARE
  output text := '';
  i integer := 1;
  token text;
  fmt text := format;
  input_value timestamp := value::text::timestamp;
BEGIN
  WHILE i <= length(fmt) LOOP
    IF substr(fmt, i, 1) = '%' AND i < length(fmt) THEN
      token := substr(fmt, i + 1, 1);
      output := output || CASE token
        WHEN 'Y' THEN to_char(input_value, 'YYYY')
        WHEN 'y' THEN to_char(input_value, 'YY')
        WHEN 'm' THEN to_char(input_value, 'MM')
        WHEN 'c' THEN to_char(input_value, 'FMMM')
        WHEN 'd' THEN to_char(input_value, 'DD')
        WHEN 'e' THEN to_char(input_value, 'FMDD')
        WHEN 'H' THEN to_char(input_value, 'HH24')
        WHEN 'h' THEN to_char(input_value, 'HH12')
        WHEN 'I' THEN to_char(input_value, 'HH12')
        WHEN 'i' THEN to_char(input_value, 'MI')
        WHEN 's' THEN to_char(input_value, 'SS')
        WHEN 'f' THEN to_char(input_value, 'US')
        WHEN 'p' THEN to_char(input_value, 'AM')
        WHEN 'j' THEN to_char(input_value, 'DDD')
        WHEN '%' THEN '%'
        ELSE '%' || token
      END;
      i := i + 2;
    ELSE
      output := output || substr(fmt, i, 1);
      i := i + 1;
    END IF;
  END LOOP;
  RETURN output;
END; $format$;`;

const timestampDefaults = tableDefinitions.flatMap(({ name, columns }) =>
  columns
    .filter((column) => /\bDEFAULT\s+CURRENT_TIMESTAMP(?:\s*\(\s*\d*\s*\))?/i.test(column.definition))
    .map((column) => `ALTER TABLE public.${name} ALTER COLUMN "${column.name}" SET DEFAULT CURRENT_TIMESTAMP;`),
);
const tableByName = new Map(tableDefinitions.map((table) => [table.name.toLowerCase(), table]));
const bigintForeignKeyColumns = new Set();
for (const { name: table, columns, definitions } of tableDefinitions) {
  for (const definition of definitions) {
    const foreign = definition.trim().match(/^CONSTRAINT\s+`?([A-Za-z0-9_]+)`?\s+FOREIGN\s+KEY\s*\(([^)]+)\)\s+REFERENCES\s+`?([A-Za-z0-9_]+)`?\s*\(([^)]+)\)/i);
    if (!foreign) continue;
    const sourceColumns = splitTopLevel(foreign[2], ",").map((part) => part.match(/`?([A-Za-z0-9_]+)`?/)?.[1]);
    const targetColumns = splitTopLevel(foreign[4], ",").map((part) => part.match(/`?([A-Za-z0-9_]+)`?/)?.[1]);
    const targetTable = tableByName.get(foreign[3].toLowerCase());
    for (let index = 0; index < sourceColumns.length; index++) {
      const sourceColumn = columns.find((column) => column.name.toLowerCase() === sourceColumns[index]?.toLowerCase());
      const targetColumn = targetTable?.columns.find((column) => column.name.toLowerCase() === targetColumns[index]?.toLowerCase());
      if (
        sourceColumn && targetColumn &&
        /\bbigint(?:\(\d+\))?\s+unsigned\b/i.test(sourceColumn.definition) &&
        /\bbigint(?:\(\d+\))?\s+unsigned\b/i.test(targetColumn.definition) &&
        /\bAUTO_INCREMENT\b/i.test(targetColumn.definition)
      ) {
        bigintForeignKeyColumns.add(`${table}.${sourceColumn.name}`);
      }
    }
  }
}
const pgloaderCasts = [
  "type bigint with extra auto_increment to bigserial drop typemod",
  ...[...bigintForeignKeyColumns].sort().map((column) => `column ${column} to bigint drop typemod`),
].join(",\n     ");
fs.writeFileSync(castOutputPath, pgloaderCasts + "\n");
const bigintForeignKeyTypeChanges = [...bigintForeignKeyColumns].sort().map((column) => {
  const [table, name] = column.split(".");
  return `DO $type_change$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = '${table}' AND column_name = '${name}' AND data_type = 'numeric'
  ) THEN
    ALTER TABLE public.${table} ALTER COLUMN "${name}" TYPE bigint USING "${name}"::bigint;
  END IF;
END; $type_change$;`;
});
const autoUpdateTriggers = tableDefinitions.flatMap(({ name, columns }) => {
  const updatedColumns = columns.filter((column) => /\bON\s+UPDATE\s+CURRENT_TIMESTAMP(?:\s*\(\s*\d*\s*\))?/i.test(column.definition));
  if (!updatedColumns.length) return [];
  const trigger = `trg_${name}_mysql_auto_update`;
  const functionName = `${trigger}_fn`;
  const excludedColumns = updatedColumns.map((column) => `'${column.name}'`).join(", ");
  const assignments = updatedColumns.map((column) => `NEW."${column.name}" := CURRENT_TIMESTAMP;`).join("\n  ");
  return [
    `CREATE OR REPLACE FUNCTION ${functionName}() RETURNS trigger LANGUAGE plpgsql AS $auto_update$
BEGIN
  IF (to_jsonb(NEW) - ARRAY[${excludedColumns}]) IS DISTINCT FROM (to_jsonb(OLD) - ARRAY[${excludedColumns}]) THEN
    ${assignments}
  END IF;
  RETURN NEW;
END; $auto_update$;
DROP TRIGGER IF EXISTS ${trigger} ON public.${name};
CREATE TRIGGER ${trigger} BEFORE UPDATE ON public.${name} FOR EACH ROW EXECUTE FUNCTION ${functionName}();`,
  ];
});

function quotedColumns(source) {
  return splitTopLevel(source, ",")
    .map((part) => part.match(/`?([A-Za-z0-9_]+)`?(?:\s*\(\s*\d+\s*\))?(?:\s+(?:ASC|DESC))?/i)?.[1])
    .filter(Boolean)
    .map((column) => `"${column}"`)
    .join(", ");
}

function constraintGuard(table, name, ddl) {
  const escapedName = name.replaceAll("'", "''");
  return `DO $constraint$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = '${escapedName}' AND conrelid = 'public.${table}'::regclass
  ) THEN
    ${ddl};
  END IF;
END; $constraint$;`;
}

const primaryKeys = [];
const uniqueConstraints = [];
const secondaryIndexes = [];
const foreignKeys = [];
const checkConstraints = [];
for (const { name: table, definitions } of tableDefinitions) {
  for (const rawDefinition of definitions) {
    const definition = rawDefinition.trim();
    const primary = definition.match(/^PRIMARY\s+KEY\s*\(([^)]+)\)/i);
    if (primary) {
      const name = `${table}_pkey`;
      primaryKeys.push(constraintGuard(table, name, `ALTER TABLE public.${table} ADD CONSTRAINT ${name} PRIMARY KEY (${quotedColumns(primary[1])})`));
      continue;
    }

    const index = definition.match(/^(UNIQUE\s+)?(?:KEY|INDEX)\s+`?([A-Za-z0-9_]+)`?\s*\(([^)]+)\)/i);
    if (index) {
      const [, unique, sourceName, columnList] = index;
      const safeName = `${table}_${sourceName}`.slice(0, 63);
      if (unique) {
        uniqueConstraints.push(constraintGuard(table, safeName, `ALTER TABLE public.${table} ADD CONSTRAINT ${safeName} UNIQUE (${quotedColumns(columnList)})`));
      } else {
        secondaryIndexes.push(`CREATE INDEX IF NOT EXISTS ${safeName} ON public.${table} (${quotedColumns(columnList)});`);
      }
      continue;
    }

    const foreign = definition.match(/^CONSTRAINT\s+`?([A-Za-z0-9_]+)`?\s+FOREIGN\s+KEY\s*\(([^)]+)\)\s+REFERENCES\s+`?([A-Za-z0-9_]+)`?\s*\(([^)]+)\)([\s\S]*)$/i);
    if (foreign) {
      const [, name, sourceColumns, targetTable, targetColumns, actions] = foreign;
      const onUpdate = actions.match(/\bON\s+UPDATE\s+(CASCADE|RESTRICT|SET\s+NULL|SET\s+DEFAULT|NO\s+ACTION)/i)?.[1];
      const onDelete = actions.match(/\bON\s+DELETE\s+(CASCADE|RESTRICT|SET\s+NULL|SET\s+DEFAULT|NO\s+ACTION)/i)?.[1];
      const ddl = `ALTER TABLE public.${table} ADD CONSTRAINT ${name} FOREIGN KEY (${quotedColumns(sourceColumns)}) REFERENCES public.${targetTable} (${quotedColumns(targetColumns)})${onUpdate ? ` ON UPDATE ${onUpdate}` : ""}${onDelete ? ` ON DELETE ${onDelete}` : ""}`;
      foreignKeys.push(constraintGuard(table, name, ddl));
      continue;
    }

    const check = definition.match(/^CONSTRAINT\s+`?([A-Za-z0-9_]+)`?\s+CHECK\s*\(([\s\S]*)\)\s*(?:ENFORCED)?$/i);
    if (check) {
      const [, name, expression] = check;
      checkConstraints.push(constraintGuard(table, name, `ALTER TABLE public.${table} ADD CONSTRAINT ${name} CHECK (${convertSql(expression)})`));
    }
  }
}

const sql = [
  "-- Generated from the reviewed MySQL routines and views in ctdt.sql.",
  "-- Re-run scripts/database/convert-mysql-objects.cjs after changing that dump.",
  formatFunction,
  ...routines,
  ...[...orderedViews].reverse().map((view) => `DROP VIEW IF EXISTS ${view.name};`),
  ...bigintForeignKeyTypeChanges,
  ...autoUpdateTriggers,
  ...orderedViews.map((view) => `CREATE OR REPLACE VIEW ${view.name} WITH (security_invoker = true) AS ${view.sql};`),
  ...timestampDefaults,
  ...primaryKeys,
  ...uniqueConstraints,
  ...secondaryIndexes,
  ...foreignKeys,
  ...checkConstraints,
  "-- Supabase Data API roles must not read application tables directly.",
  ...tables.map((table) => `ALTER TABLE public.${table} ENABLE ROW LEVEL SECURITY;`),
].join("\n\n");
fs.mkdirSync(path.dirname(outputPath), { recursive: true });
fs.writeFileSync(outputPath, sql + "\n");
console.log(`Wrote ${routines.length} routines and ${orderedViews.length} views to ${outputPath}`);
