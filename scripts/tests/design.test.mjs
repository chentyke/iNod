import { strict as assert } from "node:assert";
import { spawnSync } from "node:child_process";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test } from "node:test";
import { fileURLToPath } from "node:url";

const script = fileURLToPath(new URL("../check-design.mjs", import.meta.url));

function check(t, swift, ...expected) {
    const directory = mkdtempSync(join(tmpdir(), "design-"));
    t.after(() => rmSync(directory, { recursive: true }));
    writeFileSync(join(directory, "Card.swift"), swift);
    const { status, stderr } = spawnSync(process.execPath, [script, directory], { encoding: "utf8" });
    assert.equal(status, expected.length ? 1 : 0, stderr);
    const issues = [...stderr.matchAll(/Card\.swift:(\d+): \[([\w-]+)\]/g)];
    assert.deepEqual(issues.map(([, line, rule]) => `${line} ${rule}`).sort(), expected.sort(), stderr);
}

test("checks the full gradient call but ignores neutral masks and unrelated colors", t => {
    check(t, `LinearGradient(
        colors: [.black.opacity(0.2), .red], startPoint: .top, endPoint: .bottom)
    .background(.linearGradient(colors: [.orange, .clear], startPoint: .top, endPoint: .bottom))
    .foregroundStyle(Color.seekGreen.gradient)
    LinearGradient(colors: [.black, Color.clear], startPoint: .top, endPoint: .bottom).tint(.blue)
    .foregroundStyle(Color.white.gradient)`, "1 gradient", "3 gradient", "4 gradient");
});

test("keeps the different opacity limits for fills and strokes and exempts dots", t => {
    check(t, `Circle().fill(.red)
    .fill(.red.opacity(0.149))
    .background {
        Color.seekGreen.opacity(selected ? 0.15 : 0.1)
    }
    .strokeBorder(.blue.opacity(0.3), lineWidth: 0.5)
    .stroke(.red.opacity(0.31))
    .fill(Color.orange)`, "3 tinted-fill", "7 tinted-stroke", "8 tinted-fill");
});

test("ignores examples in strings and comments while checking code after URL literals", t => {
    check(t, `Text("https://example.com").background(.orange)
    Text(".background(.blue)")
    /* .fill(.green)
       .stroke(.red) */
    // LinearGradient(colors: [.red, .clear])
    Text("// design-check: allow example").background(.blue)`, "1 tinted-fill", "6 tinted-fill");
});

test("an exemption requires a reason on the same or preceding line", t => {
    check(t, `// design-check: allow avatar
    .background(.blue)
    .fill(.red) // design-check: allow icon
    Text("other")
    .stroke(.green) // design-check: allow`, "5 allow", "5 tinted-stroke");
});

test("horizontal scroll content uses shared margins, with zero allowed for nested scrollers", t => {
    check(t, `.contentMargins(.horizontal, 0, for: .scrollContent)
    .contentMargins(.top, 12, for: .scrollContent)
    .contentMargins(.leading, margins.leading, for: .scrollContent)
    .contentMargins(.horizontal, 16, for: .scrollContent)
    .contentMargins(
        .trailing, 8, for: .scrollContent)`, "4 side-margin", "5 side-margin");
});
