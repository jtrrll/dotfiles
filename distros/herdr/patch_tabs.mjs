import { execFileSync } from "node:child_process";
import {
	cpSync,
	existsSync,
	lstatSync,
	mkdirSync,
	readdirSync,
	readFileSync,
	readlinkSync,
	realpathSync,
	renameSync,
	rmSync,
	writeFileSync,
} from "node:fs";
import { basename, dirname, join, resolve } from "node:path";

const MARK = ".herdr-chat";
const DEFAULT_VIEW = /^export default class \w+ extends View\b/m;
const OPEN_NEW_MENU = /openOverlay\(\{\s*mod:\s*"new-menu"([^}]*)\}\)/g;

const TAB_WRAPPERS = [
	{ mod: "chat-sheet-tabs", shipped: "sheet-tabs", flag: "--sheet-tabs" },
	{ mod: "chat-tabs", shipped: "tabs", flag: "--tabs" },
];

function linkEnd(filePath) {
	let current = filePath;
	for (let hops = 0; hops < 40; hops++) {
		let link = "";
		try {
			link = lstatSync(current).isSymbolicLink() ? readlinkSync(current) : "";
		} catch {
			return current;
		}
		if (!link) return current;
		current = resolve(realpathSync(dirname(current)), link);
	}
	throw new Error(`${filePath}: too many levels of symbolic links`);
}

function readOrNull(filePath) {
	try {
		return readFileSync(filePath, "utf8");
	} catch (err) {
		if (err.code === "ENOENT") return null;
		throw err;
	}
}

function replaceFile(filePath, transform) {
	const target = linkEnd(filePath);
	const tmp = resolve(dirname(target), `.${basename(target)}.herdr-chat.tmp`);
	for (let attempt = 0; attempt < 5; attempt++) {
		const before = readOrNull(target);
		const after = transform(before);
		if (after === null) return false;
		try {
			writeFileSync(tmp, after);
			if (readOrNull(target) !== before) continue;
			renameSync(tmp, target);
			return true;
		} finally {
			rmSync(tmp, { force: true });
		}
	}
	throw new Error(`${filePath}: keeps changing`);
}

function extraHeightForTemplate(chatNewMenuTemplate) {
	const agentsPath = join(chatNewMenuTemplate, "agents.js");
	if (!existsSync(agentsPath)) return 98;
	const text = readFileSync(agentsPath, "utf8");
	const match = /export const CHAT_AGENTS\s*=\s*(\[[\s\S]*\]);/.exec(text);
	if (!match) return 98;
	const agents = JSON.parse(match[1]);
	if (!Array.isArray(agents) || agents.length === 0) return 44;
	return 36 + agents.length * 31;
}

function rewriteNewMenuOverlay(source, extraHeight) {
	let replacements = 0;
	const rewritten = source.replace(OPEN_NEW_MENU, (_match, rest) => {
		replacements += 1;
		const adjustedRest = rest.replace(/height:\s*(\d+)\b/, (_h, num) => {
			const next = Math.min(760, Number(num) + extraHeight);
			return `height: ${next}`;
		});
		return `openOverlay({ mod: "chat-new-menu"${adjustedRest}})`;
	});
	return { rewritten, replacements };
}

function stageMods(shippedDir, stageDir, chatNewMenuTemplate) {
	const result = {};
	const extraHeight = extraHeightForTemplate(chatNewMenuTemplate);

	const newMenuMain = join(shippedDir, "new-menu", "main.js");
	if (!existsSync(newMenuMain)) {
		result["chat-new-menu"] = `no ${newMenuMain}`;
	} else {
		const src = readFileSync(newMenuMain, "utf8");
		if (!DEFAULT_VIEW.test(src)) {
			result["chat-new-menu"] =
				"mods/new-menu/main.js has no default View class";
		} else if (!/\brow\s*\(/.test(src) || !/\brender\s*\(/.test(src)) {
			result["chat-new-menu"] =
				"mods/new-menu/main.js no longer defines row() and render()";
		} else {
			const targetDir = join(stageDir, "chat-new-menu");
			mkdirSync(targetDir, { recursive: true });
			cpSync(chatNewMenuTemplate, targetDir, { recursive: true });
			writeFileSync(
				join(targetDir, "new-menu-base.js"),
				`// Copied from shipped mods/new-menu/main.js by herdr-chat-setup.\n${src}`,
			);
			writeFileSync(join(targetDir, MARK), "");
			result["chat-new-menu"] = "ok";
		}
	}

	for (const { mod, shipped } of TAB_WRAPPERS) {
		if (result["chat-new-menu"] !== "ok") {
			result[mod] = "chat-new-menu not available";
			continue;
		}
		const srcDir = join(shippedDir, shipped);
		const srcMain = join(srcDir, "main.js");
		if (!existsSync(srcMain)) {
			result[mod] = `absent: no mods/${shipped}/main.js`;
			continue;
		}
		const mainText = readFileSync(srcMain, "utf8");
		const { rewritten, replacements } = rewriteNewMenuOverlay(
			mainText,
			extraHeight,
		);
		if (replacements === 0) {
			result[mod] = `mods/${shipped}/main.js no longer opens new-menu overlay`;
			continue;
		}
		const targetDir = join(stageDir, mod);
		mkdirSync(targetDir, { recursive: true });
		for (const file of readdirSync(srcDir)) {
			if (file.endsWith(".js") || file === "mod.json") {
				const text =
					file === "main.js"
						? rewritten
						: readFileSync(join(srcDir, file), "utf8");
				writeFileSync(join(targetDir, file), text);
			}
		}
		writeFileSync(join(targetDir, MARK), "");
		result[mod] = "ok";
	}

	return result;
}

function shippedLayouts(home) {
	const rec = JSON.parse(readFileSync(join(home, "installed.json"), "utf8"));
	return new Set(
		Object.keys(rec)
			.filter((key) => key.startsWith("layout:"))
			.map((key) => key.slice(7)),
	);
}

function personalLayouts(home, shipped) {
	const dir = join(home, "layouts");
	if (!existsSync(dir)) return [];
	return readdirSync(dir)
		.filter((file) => file.endsWith(".json"))
		.map((file) => file.slice(0, -5))
		.filter((name) => !shipped.has(name))
		.sort()
		.flatMap((name) => {
			try {
				return [
					[name, JSON.parse(readFileSync(join(dir, `${name}.json`), "utf8"))],
				];
			} catch {
				return [];
			}
		});
}

function shownLayout(home, app) {
	if (app) {
		try {
			const status = JSON.parse(
				execFileSync(app, ["status"], {
					encoding: "utf8",
					timeout: 5000,
					stdio: ["ignore", "pipe", "ignore"],
					env: { ...process.env, HERDR_APP_HOME: home },
				}),
			);
			if (typeof status.layout === "string") return status.layout;
		} catch {}
	}
	try {
		return (
			JSON.parse(readFileSync(join(home, "shared.json"), "utf8")).layout ??
			"main"
		);
	} catch {
		return "main";
	}
}

function targetLayoutName(home, app) {
	const shipped = shippedLayouts(home);
	const shown = shownLayout(home, app);
	if (!shipped.has(shown)) return shown;
	const personal = personalLayouts(home, shipped);
	const copies = personal
		.filter(([, layout]) => layout?.cloned_from?.name === shown)
		.map(([name]) => name);
	if (copies.includes(`${shown}-copy`)) return `${shown}-copy`;
	if (copies.length === 1) return copies[0];
	return null;
}

function walk(node, visit) {
	if (!node || typeof node !== "object") return;
	visit(node);
	for (const child of node.children ?? []) {
		walk(child, visit);
	}
}

function patchLayoutTree(layout, enabled) {
	let changed = false;
	walk(layout, (node) => {
		const content = node.content;
		if (!content?.mod) return;
		if (enabled.sheetTabs && content.mod === "sheet-tabs") {
			node.content = {
				mod: "chat-sheet-tabs",
				props: { ...(content.props ?? {}), replaces: content },
			};
			changed = true;
		} else if (enabled.tabs && content.mod === "tabs") {
			node.content = {
				mod: "chat-tabs",
				props: { ...(content.props ?? {}), replaces: content },
			};
			changed = true;
		}
	});
	return changed;
}

function patchLayout(home, app, enabled) {
	const name = targetLayoutName(home, app);
	if (!name) return { status: "skipped", layout: null };
	const layoutPath = join(home, "layouts", `${name}.json`);
	const changed = replaceFile(layoutPath, (before) => {
		if (before === null) return null;
		const parsed = JSON.parse(before);
		return patchLayoutTree(parsed, enabled)
			? `${JSON.stringify(parsed, null, 2)}\n`
			: null;
	});
	return { status: changed ? "changed" : "already", layout: name };
}

const [cmd, ...args] = process.argv.slice(2);
if (cmd === "stage") {
	const [shippedDir, stageDir, templateDir] = args;
	if (!shippedDir || !stageDir || !templateDir) {
		process.stderr.write(
			"usage: node patch_tabs.mjs stage <shipped-mods-dir> <stage-dir> <chat-new-menu-template>\n",
		);
		process.exit(2);
	}
	process.stdout.write(
		`${JSON.stringify(stageMods(shippedDir, stageDir, templateDir))}\n`,
	);
} else if (cmd === "layout") {
	const home = args[0];
	if (!home) {
		process.stderr.write(
			"usage: node patch_tabs.mjs layout <app-home> [--app <herdr-app>] [--sheet-tabs] [--tabs]\n",
		);
		process.exit(2);
	}
	const appIndex = args.indexOf("--app");
	const app = appIndex >= 0 ? (args[appIndex + 1] ?? null) : null;
	const enabled = {
		sheetTabs: args.includes("--sheet-tabs"),
		tabs: args.includes("--tabs"),
	};
	process.stdout.write(`${JSON.stringify(patchLayout(home, app, enabled))}\n`);
} else {
	process.stderr.write("usage: node patch_tabs.mjs stage|layout ...\n");
	process.exit(2);
}
