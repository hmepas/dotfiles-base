import { readFileSync } from "node:fs";
import { createRequire } from "node:module";
import { join } from "node:path";
import { type ExtensionAPI, getPackageDir, stripFrontmatter } from "@earendil-works/pi-coding-agent";

// Pi doesn't re-export these helpers. Use its installed parser for quoting, defaults and slices.
const requirePi = createRequire(join(getPackageDir(), "package.json"));

function fillArguments(body: string, args: string): string | undefined {
	if (!body.includes("$")) return;
	const { parseCommandArgs, substituteArgs } = requirePi("./dist/core/prompt-templates.js") as {
		parseCommandArgs(text: string): string[];
		substituteArgs(content: string, args: string[]): string;
	};
	// Substituting no arguments removes every real placeholder but leaves literal dollars alone.
	if (substituteArgs(body, []) === body) return;
	return substituteArgs(body, parseCommandArgs(args));
}

function expandPrompts(pi: ExtensionAPI, text: string, mode: "preview" | "submit") {
	if (!text.includes("/")) return text;
	const prompts = new Map(
		pi.getCommands()
			.filter((cmd) => cmd.source === "prompt")
			.map((cmd) => [`/${cmd.name}`, cmd.sourceInfo.path]),
	);
	const lines = text.split("\n");
	const calls: { index: number; key: string; path: string }[] = [];
	const escapedLines = new Map<number, string>();
	let fence: string | undefined;

	// Count actual invocations before deciding where their arguments end.
	for (const [i, line] of lines.entries()) {
		const trimmed = line.trim();
		const marker = trimmed.match(/^(`{3,}|~{3,})/)?.[0];
		if (fence) {
			if (marker === trimmed && marker.startsWith(fence)) fence = undefined;
			continue;
		}
		if (marker) {
			fence = marker;
			continue;
		}

		const match = trimmed.match(/^(\\?)(\/\S+)/);
		if (!match) continue;
		const [, escaped, key] = match;
		const path = prompts.get(key);
		if (!path) continue;
		if (escaped) {
			escapedLines.set(i, line);
			lines[i] = line.replace("\\/", "/");
			continue;
		}
		calls.push({ index: i, key, path });
	}

	const wholeMessage = calls.length === 1 && calls[0].index === lines.findIndex((line) => line.trim());
	for (const { index: i, key, path } of calls) {
		const body = stripFrontmatter(readFileSync(path, "utf8")).trimEnd();
		if (!body) throw new Error(`Empty prompt template: ${key}`);
		const rest = lines[i].trimStart().slice(key.length).trimStart();
		const args = wholeMessage ? [rest, ...lines.slice(i + 1)].join("\n") : rest;
		const filled = fillArguments(body, args);
		if (wholeMessage && filled !== undefined) lines.length = i + 1;

		// Plain snippets must not swallow the task, even when used on their own.
		lines[i] = filled ?? body;
		if (filled === undefined && rest) lines[i] += `\n\n${rest}`;
		else if (lines[i + 1]?.trim() || (mode === "preview" && i === lines.length - 1)) lines[i] += "\n";
	}

	if (mode === "preview") {
		// Retain escapes for Enter, except on lines already consumed as arguments.
		for (const [i, line] of escapedLines) if (i < lines.length) lines[i] = line;
	} else if (lines[0].startsWith("/") && (calls[0]?.index === 0 || escapedLines.has(0))) {
		// Pi parses the leading slash again after input hooks.
		lines[0] = ` ${lines[0]}`;
	}
	return lines.join("\n");
}

export default function (pi: ExtensionAPI) {
	pi.on("input", (event, ctx) => {
		if (ctx.mode !== "tui" || event.source !== "interactive") return;
		try {
			const text = expandPrompts(pi, event.text, "submit");
			if (text !== event.text) return { action: "transform", text, images: event.images };
		} catch (error) {
			// Don't fall through to Pi's single-template parser and lose the rest of the task.
			if (!ctx.ui.getEditorText()) ctx.ui.setEditorText(event.text);
			ctx.ui.notify(`Prompt not sent: ${error}`, "error");
			return { action: "handled" };
		}
	});

	pi.registerShortcut("alt+e", {
		description: "Preview /prompt expansions in the editor without sending",
		handler({ ui }) {
			const draft = ui.getEditorText();
			try {
				const expanded = expandPrompts(pi, draft, "preview");
				if (expanded !== draft) ui.setEditorText(expanded);
				else ui.notify("No prompt templates at the start of a line", "info");
			} catch (error) {
				ui.notify(`Cannot expand prompts: ${error}`, "error");
			}
		},
	});
}
