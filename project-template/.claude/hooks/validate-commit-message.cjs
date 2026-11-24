// PreToolUse(Bash): enforce Conventional Commits on `git commit -m ...` (incl. heredoc form).
// Commits without an inline message (-F, editor, --amend --no-edit) pass through.
const TYPES = "feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert";
const HEADER = new RegExp(`^(${TYPES})(\\([\\w./-]+\\))?!?: \\S.{0,71}$`);

function extractMessage(command) {
  if (!/\bgit\s+commit\b/.test(command)) return null;
  const heredoc = command.match(/<<-?\s*['"]?(\w+)['"]?\n([\s\S]*?)\n\s*\1/);
  if (heredoc) return heredoc[2];
  const inline = command.match(/(?:-m|--message)(?:\s+|=)(?:"((?:[^"\\]|\\.)*)"|'([^']*)')/);
  if (inline) return inline[1] ?? inline[2];
  return null;
}

function check(command) {
  const msg = extractMessage(command);
  if (msg === null) return null;
  const header = msg.trim().split("\n")[0];
  if (HEADER.test(header)) return null;
  return `commit header "${header}" is not Conventional Commits: <type>(<scope>)?: <summary>, max 72 chars, type one of ${TYPES.replace(/\|/g, ", ")}`;
}

if (require.main === module) {
  let raw = "";
  process.stdin.on("data", (c) => (raw += c));
  process.stdin.on("end", () => {
    let command = "";
    try { command = JSON.parse(raw).tool_input?.command ?? ""; } catch { process.exit(0); }
    const why = check(command);
    if (why) {
      process.stderr.write(`Blocked by project hook: ${why}.\n`);
      process.exit(2);
    }
  });
}

module.exports = { check };
