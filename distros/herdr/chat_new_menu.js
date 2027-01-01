import { randomBytes, randomUUID } from "crypto";
import { v_flex } from "gpui-base";
import { div, image, svg } from "gpui-kit";
import { keys, panes, run, spaces, theme, window } from "herdr";
import { CHAT_AGENTS } from "./agents.js";
import NewMenu from "./new-menu-base.js";

function hexId(length) {
	let out = "";
	try {
		out = randomBytes(Math.ceil(length / 2)).toString("hex");
	} catch {}
	if (out.length < length) {
		try {
			out = randomUUID().replace(/-/g, "");
		} catch {}
	}
	while (out.length < length) {
		out += Math.random().toString(16).slice(2);
	}
	return out.slice(0, length);
}

function formatShortcut(chord, mac) {
	const labels = mac
		? { control: "⌃", alt: "⌥", shift: "⇧", platform: "⌘", function: "Fn" }
		: {
				control: "Ctrl",
				alt: "Alt",
				shift: "⇧",
				platform: "Super",
				function: "Fn",
			};
	const modifier = new Map([
		["ctrl", "control"],
		["alt", "alt"],
		["shift", "shift"],
		["fn", "function"],
		["cmd", "platform"],
		["super", "platform"],
		["win", "platform"],
		["secondary", mac ? "platform" : "control"],
	]);
	const keyLabels = new Map([
		...Object.entries(labels),
		["escape", "Esc"],
		["pageup", "Page Up"],
		["pagedown", "Page Down"],
	]);

	return (chord ?? "")
		.split(/\p{White_Space}+/u)
		.filter(Boolean)
		.map((stroke) => {
			const parts = stroke.split("-");
			const held = new Set();
			let key;
			for (let i = 0; i < parts.length; i++) {
				const part = parts[i];
				const lower = part.toLowerCase();
				const mod = modifier.get(lower);
				if (mod) {
					held.add(mod);
				} else if (i === parts.length - 1) {
					if (/^[A-Z]$/.test(part)) held.add("shift");
					key = lower;
				} else if (parts[i + 1] === "" && stroke.endsWith("-")) {
					key = "-";
					break;
				} else if (parts[i + 1].length > 1 && parts[i + 1].startsWith(">")) {
					key = part;
					i++;
				} else {
					return stroke;
				}
			}
			if (key === undefined) {
				key = ["shift", "control", "alt", "platform", "function"].find((mod) =>
					held.has(mod),
				);
				if (key === undefined) return stroke;
				held.delete(key);
			}
			const first = [...key][0] ?? "";
			const label =
				keyLabels.get(key) ?? first.toUpperCase() + key.slice(first.length);
			return [
				...Object.keys(labels)
					.filter((mod) => held.has(mod))
					.map((mod) => labels[mod]),
				label,
			].join(mac ? "" : " ");
		})
		.join(", ");
}

function shortcut(action) {
	const binding = keys().find(
		(entry) => entry.section === "global" && entry.action === action,
	);
	return formatShortcut(binding?.keys, window()?.platform === "macos");
}

function startChat(provider, space) {
	const cwd = panes().find((p) => p.focused)?.cwd || space?.folder || null;
	const chat = `c-${hexId(8)}`;
	run("tab.new", {
		...(space ? { space: space.id } : {}),
		name: provider,
		mod: "chat",
		props: { chat, provider, ...(cwd ? { cwd } : {}) },
	});
}

export default class ChatNewMenu extends NewMenu {
	render(cx) {
		const base = super.render(cx);
		const t = theme();
		const space = spaces().find((s) => s.active);
		const machine = space?.machine ?? null;
		const local = !machine;

		const chatRows =
			CHAT_AGENTS.length > 0
				? CHAT_AGENTS.map((agent) => {
						const iconEl = agent.tint
							? svg(agent.icon)
									.size(14)
									.text_color(local ? t.foreground : t.dim)
							: image(agent.icon).size(14);
						const hint = machine
							? `On ${machine}`
							: shortcut(`new-chat.${agent.id}`);
						return this.row(
							`chat-${agent.id}`,
							iconEl,
							agent.label,
							() => startChat(agent.id, space),
							hint,
							local,
						);
					})
				: [
						this.row(
							"chat-launcher",
							svg("mods/chat/icons/bot.svg")
								.size(14)
								.text_color(local ? t.foreground : t.dim),
							"New chat…",
							() => run("mod.open", { name: "new-chat" }),
							machine ? `On ${machine}` : shortcut("mod.open:new-chat"),
							local,
						),
					];

		return v_flex()
			.w_full()
			.min_h(0)
			.bg(t.popover)
			.child(
				v_flex()
					.px(5)
					.pt(5)
					.text_size(12.8)
					.when(CHAT_AGENTS.length > 0, (el) =>
						el.child(
							div()
								.px(9)
								.pt(4)
								.pb(4)
								.text_size(11)
								.text_color(t.dim)
								.child("Start a chat"),
						),
					)
					.children(chatRows)
					.child(div().h(1).mx(4).mt(5).bg(t.border)),
			)
			.child(base);
	}
}
