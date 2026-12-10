import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import { mkdirSync, mkdtempSync, renameSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const script = fileURLToPath(new URL("../check-pr-screenshots.mjs", import.meta.url));
const before = "https://github.com/user-attachments/assets/aaaaaaaa-1234-4567-890a-0123456789ab";
const after = "https://github.com/user-attachments/assets/bbbbbbbb-1234-4567-890a-0123456789ab";
const heading = "## 截图或录屏\n";

function repository(t) {
    const cwd = mkdtempSync(join(tmpdir(), "pr-screenshots-"));
    t.after(() => rmSync(cwd, { recursive: true, force: true }));
    const git = (...args) => execFileSync("git", [
        "-c", "user.name=Test", "-c", "user.email=test@example.invalid",
        "-c", "core.hooksPath=/dev/null", ...args,
    ], { cwd });
    git("init", "--quiet");
    function commit(path, content) {
        mkdirSync(dirname(join(cwd, path)), { recursive: true });
        if (content === null) rmSync(join(cwd, path));
        else writeFileSync(join(cwd, path), content);
        git("add", "-A");
        git("commit", "--no-gpg-sign", "-qm", "test");
    }
    function check(status, body = "") {
        const result = spawnSync(process.execPath, [script, "HEAD^"], {
            cwd, encoding: "utf8", env: { ...process.env, PR_BODY: body },
        });
        assert.equal(result.status, status, `${body}\n${result.stderr}${result.stdout}`);
        if (status === 1) assert.match(result.stderr, /截图或录屏/);
    }
    return { cwd, commit, check };
}

test("inspect Swift changes across the repository, including removals and edits during moves", t => {
    const { cwd, commit, check } = repository(t);
    const code = "let first = 1\nlet second = 2\nlet third = 3\n";
    commit("README.md", "original");
    commit("README.md", "edited");
    check(0);
    commit("Sources/示例 文件.swift", code);
    check(1);
    commit("Sources/示例 文件.swift", "// comment\n\n" + code);
    check(0);
    renameSync(join(cwd, "Sources/示例 文件.swift"), join(cwd, "Moved.swift"));
    commit("Moved.swift", "// comment\n\n" + code);
    check(0);
    renameSync(join(cwd, "Moved.swift"), join(cwd, "Edited.swift"));
    commit("Edited.swift", code + "let fourth = 4\n");
    check(1);
    commit("Edited.swift", null);
    check(1);
    commit("Tests/Example.swift", code);
    check(1);
});

test("count distinct GitHub uploads only in the requested section", t => {
    const { commit, check } = repository(t);
    commit("NodeSeek/View.swift", "let value = 1\n");
    commit("NodeSeek/View.swift", "let value = 2\n");
    check(0, heading + `![改前](${before})\r\n<img src="${after}"/>`);
    check(0, heading + `### 改前\n${before}\n### 改后\n${after}\n## 其它`);
    check(1, `${before}\n${after}`);
    for (const invalid of [
        "本地已确认", `![改后](./after.png)`, before.toUpperCase(), `<!-- ${after} -->`,
        `## 其它\n${after}`, `# 其它\n${after}`, `\`${after}\``, `~~~\n${after}\n~~~`,
        `https://example.org/?q=${after}`, after.replace("github.com", "github.com.example.org"),
        after + "/other", after + "0", "https://github.com/user-attachments/assets/not-an-id",
    ]) check(1, heading + before + "\n" + invalid);
});
