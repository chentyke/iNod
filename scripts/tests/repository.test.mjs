import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { readFileSync, readdirSync } from "node:fs";
import { join } from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";

const root = fileURLToPath(new URL("../../", import.meta.url));
function* swiftSources(dir) {
    for (const name of readdirSync(join(root, dir), { recursive: true })) {
        if (name.endsWith(".swift")) {
            const path = join(dir, name);
            yield [path, readFileSync(join(root, path), "utf8")];
        }
    }
}

test("Core stays independent of the app, WebKit and UI frameworks", () => {
    for (const [path, source] of swiftSources("Sources/NodeSeekCore")) {
        assert.doesNotMatch(source, /^\s*(?:@\w+\s+|\w+\s+)*import\s+(?:NodeSeekClient|NodeSeek|WebKit|SwiftUI|UIKit|AppKit)\b/m, path);
    }
});

test("website pages share SitePage's WebKit configuration", () => {
    for (const dir of ["Sources/NodeSeekClient", "NodeSeek"]) {
        for (const [path, source] of swiftSources(dir)) {
            if (path === "Sources/NodeSeekClient/Website/SitePage.swift") continue;
            assert.doesNotMatch(source, /\bWebPage\s*(?:\.\s*(?:Configuration|init)\s*)?\(/, path + ": use SitePage.make()");
        }
    }
});

test("UI tests launch iNod with recorded responses or in offline mode", () => {
    for (const [path, source] of swiftSources("NodeSeekUITests")) {
        assert.doesNotMatch(source, /XCUIApplication\(\s*\)\s*\.launch\(/, path + ": use ForumFixture");
        const launches = /\b(?:let|var)\s+(\w+)\s*=\s*XCUIApplication\(\s*\)([\s\S]*?)\b\1\.launch\(\)/g;
        for (const [, app, setup] of source.matchAll(launches)) {
            const recorded = setup.includes(`${app}.launchEnvironment["NODESEEK_UI_TEST_WEBSITE"] =`)
                && !/"NODESEEK_UI_TEST_WEBSITE"\]\s*=\s*(?:nil\b|try\?)/.test(setup);
            const offline = setup.includes(`${app}.launchArguments`) && setup.includes('"--ui-test-offline"');
            assert.ok(recorded || offline, path + ": use ForumFixture or --ui-test-offline");
        }
    }
});

test("Swift Testing checks the result after ThreadPages.merge mutates its receiver", () => {
    const directMerge = /#require\s*\(\s*\w+\s*\.merge\s*\([^,()]+,\s*requestedPage\s*:[^()]+\)\s*\)/;
    for (const [path, source] of swiftSources("Tests")) {
        assert.doesNotMatch(source, directMerge, path + ": 先用 let 保存 merge 的结果，再用 #require 检查这个值");
    }
});

test("CI skips builds only for docs and limits package-only tests to Swift and website checks", () => {
    function scope(paths, skipSwift, skipUI) {
        const output = execFileSync(process.execPath, ["scripts/ci-scope.mjs"], {
            cwd: root, input: paths.join("\0"), encoding: "utf8"
        });
        assert.equal(output, `skip-swift=${skipSwift}\nskip-ui=${skipUI}\n`, paths.join(", "));
    }
    scope([], false, false);
    scope(["README.md", ".github/PULL_REQUEST_TEMPLATE.md", "docs/readme/hero.png"], true, true);
    scope(["CONTRIBUTING.md", "Tests/NodeSeekCoreTests/Fixtures/thread.json"], false, true);
    scope(["Tests/NodeSeekClientTests/AccountSessionTests.swift", "NodeSeek/App/NodeSeekApp.swift"], false, false);
    scope(["scripts/ci-scope.mjs"], false, false);
});
