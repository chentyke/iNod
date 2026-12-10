// Usage: PR_BODY=... node scripts/check-pr-screenshots.mjs <base-ref> [head-ref]
import { execFileSync } from "node:child_process";

const [base, head = "HEAD"] = process.argv.slice(2);
if (!base) {
    console.error("Usage: PR_BODY=... node scripts/check-pr-screenshots.mjs <base-ref> [head-ref]");
    process.exit(2);
}

// Use distinct line markers so that +++ and --- file headers never count as code.
const diff = execFileSync("git", [
    "diff", "--find-renames", "-U0", "--no-color", "--output-indicator-new=>",
    "--output-indicator-old=<", `${base}...${head}`, "--", "*.swift",
], { encoding: "utf8", maxBuffer: 32 * 1024 * 1024 });
const changesCode = diff.split("\n").some(line => /^[<>]/.test(line) && !/^[<>]\s*(?:\/\/.*)?$/.test(line));
if (!changesCode) {
    console.log("No Swift code changed.");
    process.exit(0);
}

const body = (process.env.PR_BODY ?? "")
    .replace(/\r\n/g, "\n")
    .replace(/<!--[\s\S]*?(?:-->|$)/g, "")
    .replace(/^ {0,3}(`{3,}|~{3,})[^\n]*\n[\s\S]*?^ {0,3}\1[ \t]*$/gm, "")
    .replace(/`[^`\n]*`/g, "");
const section = body.split(/^ {0,3}##[ \t]+截图或录屏[ \t]*$/m)[1]?.split(/^ {0,3}#{1,2}[ \t]+/m)[0] ?? "";
// Markdown images, HTML embeds and dragged videos all use the same upload URL.
const upload = /(?:^|[\s<("'|])https:\/\/github\.com\/user-attachments\/assets\/([\da-f]{8}(?:-[\da-f]{4}){3}-[\da-f]{12})(?=$|[\s>)"'|])/gi;
const ids = new Set(Array.from(section.matchAll(upload), match => match[1].toLowerCase()));
if (ids.size < 2) {
    console.error("这个 PR 改了 Swift 代码。请在“## 截图或录屏”下分别上传改动前、改动后的 GitHub 附件。");
    process.exit(1);
}
console.log("Found distinct GitHub attachments for the Swift changes.");
