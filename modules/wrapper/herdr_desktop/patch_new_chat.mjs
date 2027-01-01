import { readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";

function replaceOnce(source, search, replacement, label) {
	const first = source.indexOf(search);
	if (first < 0) {
		throw new Error(`patch_new_chat: anchor not found for ${label}`);
	}
	if (source.indexOf(search, first + search.length) >= 0) {
		throw new Error(
			`patch_new_chat: anchor matched multiple times for ${label}`,
		);
	}
	return (
		source.slice(0, first) + replacement + source.slice(first + search.length)
	);
}

function validatePaletteEntry(entry, index) {
	if (!entry || typeof entry !== "object" || Array.isArray(entry)) {
		throw new Error(`patch_new_chat: palette[${index}] must be an object`);
	}
	if (typeof entry.title !== "string" || !entry.title.trim()) {
		throw new Error(
			`patch_new_chat: palette[${index}].title must be a non-empty string`,
		);
	}
	if (typeof entry.command !== "string" || !entry.command.trim()) {
		throw new Error(
			`patch_new_chat: palette[${index}].command must be a non-empty string`,
		);
	}
	if (entry.command !== "mod.open" && !entry.command.startsWith("new-chat.")) {
		throw new Error(
			`patch_new_chat: palette[${index}].command (${entry.command}) must be mod.open or new-chat.<cmd>`,
		);
	}
	if (entry.group === "Recent") {
		throw new Error(`patch_new_chat: palette[${index}].group cannot be Recent`);
	}
}

function patchMainJs(source) {
	let out = source;

	out = replaceOnce(
		out,
		`const openChoice = (c) => (c.isTerminal ? openTerminal() : openChat(c.id));`,
		`const openChoice = (c, place = "tab") => (c.isTerminal ? openTerminal(place) : openChat(c.id, place));`,
		"openChoice",
	);

	out = replaceOnce(
		out,
		`async function openTerminal() {
  const f = focused();
  const space = spaces().find((s) => s.id === f?.space);
  const folder = f?.cwd || space?.folder || null;
  run("tab.new", { ...(space ? { space: space.id } : {}), ...(folder ? { folder } : {}) });
  await rememberLast("terminal");
}`,
		`async function openTerminal(place = "tab") {
  const f = focused();
  const space = spaces().find((s) => s.id === f?.space) ?? spaces().find((s) => s.active);
  const folder = f?.cwd || space?.folder || null;
  if (place === "right" || place === "down") {
    const pane = f?.pane ?? panes().find((p) => p.focused)?.pane ?? null;
    if (pane) {
      run("pane.split", { direction: place, pane });
      await rememberLast("terminal");
      return;
    }
  }
  run("tab.new", { ...(space ? { space: space.id } : {}), ...(folder ? { folder } : {}) });
  await rememberLast("terminal");
}`,
		"openTerminal",
	);

	out = replaceOnce(
		out,
		`async function openChat(provider) {
  const f = focused();
  const space = spaces().find((s) => s.id === f?.space);
  // Another machine's (\`hc machine\`) focused terminal or space: its folder is there, a chat's host would run here.
  // A focused layout block or window terminal (pane null) isn't the space's; Herdr's own mods tell it the same way.
  const [what, machine] = f?.pane === null ? ["This terminal", machineOf(f.terminal)] : ["This space", space?.machine ?? null];
  if (machine) throw new Error(\`\${what} is on \${machine}: chats run on this computer only.\`);
  const cwd = f?.cwd || space?.folder || null;
  const chat = \`c-\${hexId(8)}\`;
  run("tab.new", { name: provider, mod: "chat", props: { chat, provider, ...(cwd ? { cwd } : {}) } });
  await rememberLast(provider);
}`,
		`async function openChat(provider, place = "tab") {
  const f = focused();
  const space = spaces().find((s) => s.id === f?.space) ?? spaces().find((s) => s.active);
  const [what, machine] = f?.pane === null ? ["This terminal", machineOf(f.terminal)] : ["This space", space?.machine ?? null];
  if (machine) throw new Error(\`\${what} is on \${machine}: chats run on this computer only.\`);
  const cwd = f?.cwd || space?.folder || null;
  const chat = \`c-\${hexId(8)}\`;
  const chatProps = { chat, provider, ...(cwd ? { cwd } : {}) };
  if (place === "right" || place === "down") {
    const pane = f?.pane ?? panes().find((p) => p.focused)?.pane ?? null;
    if (pane) {
      run("pane.split", { direction: place, pane, mod: "chat", props: chatProps });
      await rememberLast(provider);
      return;
    }
  }
  run("tab.new", { name: provider, mod: "chat", props: chatProps });
  await rememberLast(provider);
}`,
		"openChat",
	);

	out = replaceOnce(
		out,
		`        const c = await nextCommand();
        const choice = CHOICES.find((x) => x.id === c);
        try {
          if (c === "open") run("mod.open", { name: "new-chat" });
          else if (choice) await openChoice(choice);
          else if (c === "continue" || c.startsWith("continue:")) await continueAsChat(c.slice(9), cx);
          else if (c === "update-check") await updates(true);
        } catch (e) {
          toast({ title: c.startsWith("continue") ? "Continue as chat" : failTitle(choice), body: String(e?.message ?? e), level: "error" });
        }`,
		`        const c = await nextCommand();
        const choice = CHOICES.find((x) => x.id === c);
        const splitMatch = /^split-(right|down)(?:-(.+))?$/.exec(c);
        const splitChoice = splitMatch?.[2] ? CHOICES.find((x) => x.id === splitMatch[2]) : null;
        try {
          if (c === "open") run("mod.open", { name: "new-chat" });
          else if (choice) await openChoice(choice);
          else if (splitMatch && !splitMatch[2]) openOverlay({ mod: "new-chat", kind: "dialog", width: 300, props: { place: splitMatch[1] } });
          else if (splitChoice) await openChoice(splitChoice, splitMatch[1]);
          else if (c === "continue" || c.startsWith("continue:")) await continueAsChat(c.slice(9), cx);
          else if (c === "update-check") await updates(true);
        } catch (e) {
          toast({ title: c.startsWith("continue") ? "Continue as chat" : failTitle(choice ?? splitChoice), body: String(e?.message ?? e), level: "error" });
        }`,
		"Commands.nextCommand",
	);

	out = replaceOnce(
		out,
		`    const overlay = props()?.overlay;
    cx.spawn(async () => {
      try {
        await openChoice(choice);`,
		`    const overlay = props()?.overlay;
    const place = props()?.place ?? "tab";
    cx.spawn(async () => {
      try {
        await openChoice(choice, place);`,
		"NewChat.open",
	);

	out = replaceOnce(
		out,
		`      .child(div().px(8).pt(4).pb(6).text_size(11.5).text_color(t.dim).child("New chat"))`,
		`      .child(div().px(8).pt(4).pb(6).text_size(11.5).text_color(t.dim).child(props()?.place === "right" ? "Split right with chat" : props()?.place === "down" ? "Split down with chat" : "New chat"))`,
		"NewChat.render heading",
	);

	return out;
}

const [modDir, paletteFile] = process.argv.slice(2);
if (!modDir || !paletteFile) {
	process.stderr.write(
		"usage: node patch_new_chat.mjs <new-chat-dir> <palette-json-file>\n",
	);
	process.exit(2);
}

const palette = JSON.parse(readFileSync(paletteFile, "utf8"));
if (!Array.isArray(palette)) {
	throw new Error("patch_new_chat: palette JSON must be an array");
}
palette.forEach(validatePaletteEntry);

const mainPath = join(modDir, "main.js");
const patchedMain = patchMainJs(readFileSync(mainPath, "utf8"));
writeFileSync(mainPath, patchedMain);

const manifestPath = join(modDir, "mod.json");
const manifest = JSON.parse(readFileSync(manifestPath, "utf8"));
manifest.palette = palette;
writeFileSync(manifestPath, `${JSON.stringify(manifest, null, 2)}\n`);
