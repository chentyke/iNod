// Usage: node scripts/check-design.mjs [directory]   (defaults to NodeSeek/)

import { readdirSync, readFileSync, statSync } from "node:fs";
import { join, relative, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const root = fileURLToPath(new URL("..", import.meta.url));
const target = resolve(root, process.argv[2] ?? "NodeSeek");

// Colors that carry meaning (status, emphasis). Neutral ink, card, tray and hairline colors are fine anywhere.
const statusColor = String.raw`(?:Color\.)?\.?(?:seekGreen|red|orange|blue|green|purple|yellow|pink|mint|teal|indigo|cyan|brown|accentColor|tint)\b`;

/// The highest opacity a color could take, read from the `.opacity(...)` right after it.
/// Without one the color is drawn at full strength; `.opacity(isOn ? 0.8 : 0.3)` counts as 0.8.
function strongest(afterColor) {
    const opacity = afterColor.match(/^\s*\.opacity\s*\(([^()]*(?:\([^()]*\)[^()]*)*)\)/);
    if (!opacity) return 1;
    const values = (opacity[1].match(/\b\d*\.?\d+\b/g) ?? []).map(Number);
    return values.length > 0 ? Math.max(...values) : 1;
}

// Stop at the call's closing parenthesis so colors in other modifiers don't count.
function gradientArguments(code, start) {
    let depth = 1;
    for (let i = start; i < code.length; i++) {
        if (code[i] === "(") depth++;
        if (code[i] === ")" && --depth === 0) return code.slice(start, i);
    }
    return "";
}

const gradientCalls = /\b(?:Linear|Radial|Angular|Elliptical)Gradient\s*\(/gi;
const gradientColor = new RegExp(String.raw`(?<!\w)${statusColor}|\bColor\.(?!black\b|white\b|clear\b)\w+|\bColor\s*\(\s*(?:red|hue)\s*:`);
const gradientStyles = /\b(?!black\b|white\b|clear\b)\w+\s*\.gradient\b/g;

// Scan direct color arguments across line breaks, including simple trailing closures.
const fills = new RegExp(String.raw`\.(?:fill\s*\(|background\s*[(\{])\s*${statusColor}`, "g");
const strokes = new RegExp(String.raw`\.(?:stroke|strokeBorder)\s*\(\s*${statusColor}`, "g");
const sideMargins = /\.contentMargins\s*\(\s*\.(?:leading|trailing|horizontal)\s*,\s*(-?\d+(?:\.\d+)?)\s*,\s*for\s*:\s*\.scrollContent\s*\)/g;

function swiftFiles(directory) {
    return readdirSync(directory).flatMap((name) => {
        const path = join(directory, name);
        if (statSync(path).isDirectory()) return swiftFiles(path);
        return name.endsWith(".swift") ? [path] : [];
    });
}

const problems = [];
for (const file of swiftFiles(target)) {
    const source = readFileSync(file, "utf8");
    const lines = source.split("\n");
    const lineAt = index => source.slice(0, index).split("\n").length - 1;
    const exemptions = new Set();
    const report = (index, id, rule) => {
        if (exemptions.has(index) || exemptions.has(index - 1)) return;
        problems.push(`${relative(root, file)}:${index + 1}: [${id}] ${rule}\n    ${lines[index].trim()}`);
    };

    // Preserve positions and distinguish real line comments from text such as a URL.
    const code = source.replace(/"""[\s\S]*?"""|"(?:\\.|[^"\\\n])*"|\/\*[\s\S]*?\*\/|\/\/[^\n]*/g, (token, offset) => {
        const directive = token.match(/^\/\/\s*design-check:\s*allow\b(.*)$/);
        if (directive) {
            const index = lineAt(offset);
            if (directive[1].trim()) exemptions.add(index);
            else report(index, "allow", "design-check: allow 后要写原因");
        }
        return token.replace(/[^\n]/g, " ");
    });

    for (const match of code.matchAll(gradientCalls)) {
        if (gradientColor.test(gradientArguments(code, match.index + match[0].length))) {
            report(lineAt(match.index), "gradient", "不用彩色渐变铺色");
        }
    }
    for (const match of code.matchAll(gradientStyles)) {
        report(lineAt(match.index), "gradient", "不用彩色渐变铺色");
    }
    for (const match of code.matchAll(fills)) {
        // Dots are small by nature; the rule is about tinted cards, rows and blocks.
        if (match[0].startsWith(".fill") && /\bCircle\(\)\s*$/.test(code.slice(0, match.index))) continue;
        if (strongest(code.slice(match.index + match[0].length)) >= 0.15) {
            report(lineAt(match.index), "tinted-fill", "状态色的填充或背景不透明度应低于 0.15");
        }
    }
    for (const match of code.matchAll(strokes)) {
        if (strongest(code.slice(match.index + match[0].length)) > 0.3) {
            report(lineAt(match.index), "tinted-stroke", "彩色描边的不透明度不应超过 0.3");
        }
    }
    for (const match of code.matchAll(sideMargins)) {
        // Nested horizontal scroll views clear the margins inherited from their enclosing list.
        if (Number(match[1]) !== 0) {
            report(lineAt(match.index), "side-margin", "用 seekCanvas() 或 readableContentMargins() 统一计算左右边距");
        }
    }
}

if (problems.length > 0) {
    console.error(problems.join("\n"));
    console.error(`\n${problems.length} 处界面问题。确有必要时，在该行或上一行写 // design-check: allow <原因>。`);
    process.exit(1);
}
console.log("Design checks passed.");
