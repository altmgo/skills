// PreToolUse(Edit|Write|MultiEdit): block writes to secrets, keys and git internals.
const path = require("path");

const RULES = [
  [/(^|\/)\.env(\.(?!example$|sample$|template$)[^/]+)?$/, ".env secrets file"],
  [/\.(pem|key|p12|pfx|jks|keystore|crt|cer)$/i, "key/certificate file"],
  [/(^|\/)id_(rsa|dsa|ecdsa|ed25519)(\.pub)?$/, "SSH key"],
  [/(^|\/)(credentials|secrets?)(\.[\w-]+)*\.(json|ya?ml|properties|toml)$/i, "credentials file"],
  [/(^|\/)\.(npmrc|pypirc|netrc)$/, "registry credentials file"],
  [/(^|\/)\.aws\/credentials$/, "AWS credentials"],
  [/(^|\/)\.git\//, "git internals"],
];

function check(filePath) {
  const p = filePath.split(path.sep).join("/");
  for (const [re, why] of RULES) if (re.test(p)) return why;
  return null;
}

if (require.main === module) {
  let raw = "";
  process.stdin.on("data", (c) => (raw += c));
  process.stdin.on("end", () => {
    let filePath = "";
    try { filePath = JSON.parse(raw).tool_input?.file_path ?? ""; } catch { process.exit(0); }
    const why = filePath && check(filePath);
    if (why) {
      process.stderr.write(`Blocked by project hook: ${filePath} is a ${why}. Ask the user to edit it manually.\n`);
      process.exit(2);
    }
  });
}

module.exports = { check };
