// PreToolUse(Bash): exit 2 blocks the command and shows stderr to Claude.
// Catches what permission globs miss: flag variants, chained commands (`cd x && rm -rf y`).
const RULES = [
  [/\brm\s+(-[a-zA-Z]*r[a-zA-Z]*f|-[a-zA-Z]*f[a-zA-Z]*r|-r\s+-f|-f\s+-r|--recursive\s+--force|--force\s+--recursive)\b/, "recursive force delete (rm -rf)"],
  [/\bgit\s+push\b.*(\s-f\b|\s--force\b|\s--force-with-lease\b|\s\+\S+)/, "force push"],
  [/\bgit\s+reset\s+.*--hard\b/, "git reset --hard"],
  [/\bgit\s+clean\b/, "git clean"],
  [/\bgit\s+checkout\s+(\S+\s+)?--\s/, "git checkout -- (discards changes)"],
  [/\bgit\s+(restore)\b(?!.*--staged)/, "git restore (discards changes)"],
  [/\bgit\s+branch\s+.*-D\b/, "force branch delete"],
  [/\b(curl|wget)\b/, "network download (curl/wget)"],
  [/\bfind\b.*\s(-delete|-exec\s+rm)\b/, "find -delete / -exec rm"],
  [/\bsudo\b/, "sudo"],
  [/\bchmod\s+(-R\s+)?777\b/, "chmod 777"],
  [/\b(mkfs|dd\s+if=)/, "disk-level write"],
  [/\bdocker\s+(system|volume|image|container)\s+prune\b/, "docker prune"],
  [/(^|[\s;&|])(cat|less|more|head|tail|source|\.)\s+\S*\.env(\s|$|\.(?!example|sample|template))/, "reading .env secrets"],
];

function check(command) {
  for (const [re, why] of RULES) if (re.test(command)) return why;
  return null;
}

if (require.main === module) {
  let raw = "";
  process.stdin.on("data", (c) => (raw += c));
  process.stdin.on("end", () => {
    let command = "";
    try { command = JSON.parse(raw).tool_input?.command ?? ""; } catch { process.exit(0); }
    const why = check(command);
    if (why) {
      process.stderr.write(`Blocked by project hook: ${why}. Ask the user to run it manually if it is really needed.\n`);
      process.exit(2);
    }
  });
}

module.exports = { check };
