"use strict";
// The Data Desk's page. Edits stay here until "저장": each is one cell of one file.

let data = null;
const edits = new Map(); // "file\0row\0column" -> {file, row, column, value}
let tab = "items";
let selected = null; // {table, id}
const filters = { search: "", missing: false, temp: false, file: "" };
const LANG_SKIP = new Set(["key", "note"]);

function el(tag, props = {}, ...children) {
	const node = document.createElement(tag);
	for (const [k, v] of Object.entries(props)) {
		if (k === "class") node.className = v;
		else if (k.startsWith("on")) node.addEventListener(k.slice(2), v);
		else node[k] = v;
	}
	for (const child of children) if (child != null) node.append(child);
	return node;
}

// --- Data -------------------------------------------------------------------------------

const rowsOf = (file) => data.files[file].rows;
const original = (file, row, column) => rowsOf(file).find((r) => r.row === row).cells[column] ?? "";
const editKey = (file, row, column) => `${file}\0${row}\0${column}`;

function cell(file, row, column) {
	const e = edits.get(editKey(file, row, column));
	return e ? e.value : original(file, row, column);
}

function setCell(file, row, column, value) {
	const key = editKey(file, row, column);
	if (value === original(file, row, column)) edits.delete(key);
	else edits.set(key, { file, row, column, value });
	updateBar();
}

function tableKey(name, row) {
	const t = data.schema.tables[name];
	return t.key.map((k) => cell(t.file, row, k)).join(".");
}

function findRow(name, id) {
	return rowsOf(data.schema.tables[name].file).find((r) => tableKey(name, r.row) === id);
}

// locale key -> {file, row}
function localeIndex() {
	const index = new Map();
	for (const file of data.schema.locale) for (const r of rowsOf(file)) index.set(r.cells.key, { file, row: r.row });
	return index;
}

const languagesOf = (file) => data.files[file].header.filter((c) => !LANG_SKIP.has(c));

function koText(key) {
	const at = localeIndex().get(key);
	return at ? cell(at.file, at.row, "ko") : "";
}

// How a row reads in Korean, for lists: its text columns joined.
function label(name, row) {
	const t = data.schema.tables[name];
	return (t.texts || []).map((x) => koText(x.prefix + cell(t.file, row, x.column))).filter(Boolean).join(" · ");
}

// --- Inputs -----------------------------------------------------------------------------

function bound(file, row, column, props = {}) {
	const input = el("input", { value: cell(file, row, column), ...props });
	const sync = () => input.classList.toggle("changed", input.value !== original(file, row, column));
	input.addEventListener("input", () => { setCell(file, row, column, input.value); sync(); });
	sync();
	return input;
}

function boundSelect(file, row, column, options, onChange) {
	const select = el("select");
	const current = cell(file, row, column);
	if (!options.some((o) => o.value === current)) options = [{ value: current, text: `${current} (없는 값)` }, ...options];
	for (const o of options) select.append(el("option", { value: o.value, textContent: o.text, selected: o.value === current }));
	select.classList.toggle("changed", current !== original(file, row, column));
	select.addEventListener("change", () => { setCell(file, row, column, select.value); onChange(); });
	return select;
}

const placeholders = (text) => [...text.matchAll(/\{([a-z_][a-z0-9_]*)\}/g)].map((m) => m[1]).sort().filter((v, i, a) => a.indexOf(v) === i).join(",");

// One locale key's inputs, a line per language. A language whose {placeholders} differ from
// the Korean is marked (the game's check would refuse it).
function languageInput(file, row, language) {
	const input = bound(file, row, language, { placeholder: language === "ko" ? "" : "(비어 있음: 한국어로 보임)" });
	const mark = () => {
		const value = cell(file, row, language);
		input.classList.toggle("bad", value !== "" && placeholders(value) !== placeholders(cell(file, row, "ko")));
	};
	input.addEventListener("input", mark);
	mark();
	return input;
}

// A section's heading, with where its value is stored beside it.
function heading(text, source) {
	return el("h4", {}, text, " ", el("span", { class: "source", textContent: source }));
}

const textSource = (key) => {
	const at = localeIndex().get(key);
	return at ? `${at.file} · ${key}` : key;
};

function textEditor(key) {
	const at = localeIndex().get(key);
	if (!at) return el("p", { class: "warn", textContent: `locale/에 ${key} 키가 없습니다.` });
	const box = el("div", { class: "langs" });
	for (const language of languagesOf(at.file)) box.append(el("label", { textContent: language }), languageInput(at.file, at.row, language));
	return box;
}

// --- Items ------------------------------------------------------------------------------

function select(table, id) {
	selected = { table, id };
	tab = "items";
	render();
}

function usedBy(name, id) {
	const found = [];
	const row = findRow(name, id);
	for (const [other, t] of Object.entries(data.schema.tables)) {
		for (const [column, info] of Object.entries(t.columns)) {
			for (const r of rowsOf(t.file)) {
				const value = cell(t.file, r.row, column);
				const hits = (info.ref === name && value === id)
					|| (name === "documents" && info.ref_list === "document" && value.split(/\s+/).includes(cell(data.schema.tables.documents.file, row.row, "document")));
				if (hits) found.push({ table: other, id: tableKey(other, r.row), column: info.label || column });
			}
		}
	}
	return found;
}

function fieldEditor(name, row, column, info) {
	const t = data.schema.tables[name];
	const redraw = () => render();
	if (info.enum) return boundSelect(t.file, row, column, info.enum.map((v) => ({ value: v, text: v })), redraw);
	if (info.ref) {
		const target = data.schema.tables[info.ref];
		const options = rowsOf(target.file).map((r) => {
			const id = tableKey(info.ref, r.row);
			const words = label(info.ref, r.row);
			return { value: id, text: words ? `${words}  (${id})` : id };
		});
		if (info.optional) options.unshift({ value: "", text: "(없음)" });
		const box = el("div", {}, boundSelect(t.file, row, column, options, redraw));
		const id = cell(t.file, row, column);
		const chosen = findRow(info.ref, id);
		if (chosen) {
			const nested = el("div", { class: "nested" });
			nested.append(el("div", { class: "link" }, "연결: ", el("a", { textContent: `${target.file} · ${id}`, title: "이 항목 열기", onclick: () => select(info.ref, id) })));
			for (const x of target.texts || []) {
				const key = x.prefix + cell(target.file, chosen.row, x.column);
				nested.append(heading(x.label, textSource(key)), textEditor(key));
			}
			box.append(nested);
		}
		return box;
	}
	return bound(t.file, row, column);
}

function evidenceText(t, row) {
	const spots = (t.evidence || {})[cell(t.file, row, "check")];
	if (!spots) return "짚을 곳 없음. 서류 요청으로 처리합니다.";
	return spots.map((s) => {
		if (s.startsWith("@")) return s.slice(1);
		const found = findRow("documents", cell(t.file, row, s));
		return found ? label("documents", found.row) : `(없는 칸: ${cell(t.file, row, s)})`;
	}).join("  ↔  ");
}

function itemCard() {
	if (!selected) return el("div", { class: "card dim", textContent: "왼쪽에서 항목을 고르세요." });
	const { table: name, id } = selected;
	const t = data.schema.tables[name];
	const found = findRow(name, id);
	if (!found) return el("div", { class: "card warn", textContent: `${id}를 찾을 수 없습니다.` });
	const row = found.row;
	const card = el("div", { class: "card" }, el("h2", { textContent: id }), el("small", { class: "dim", textContent: `${t.label} · ${t.file}` }));
	for (const x of t.texts || []) {
		const key = x.prefix + cell(t.file, row, x.column);
		card.append(el("section", {}, heading(x.label, textSource(key)), textEditor(key)));
	}
	for (const [column, info] of Object.entries(t.columns)) {
		card.append(el("section", {}, heading(info.label || column, `${t.file} · ${column} 열`), fieldEditor(name, row, column, info)));
	}
	for (const extra of t.extras || []) {
		const other = data.schema.tables[extra.table];
		const match = rowsOf(other.file).find((r) => cell(other.file, r.row, extra.on) === id);
		card.append(el("section", {}, heading(extra.label, `${other.file} · ${extra.column} 열`),
			match ? bound(other.file, match.row, extra.column) : el("p", { class: "dim", textContent: `${other.file}에 줄이 없습니다.` })));
	}
	if (t.evidence) card.append(el("section", {}, el("h4", { textContent: "증거로 짚을 두 곳" }), el("div", { textContent: evidenceText(t, row) })));
	if (data.files[t.file].header.includes("note")) card.append(el("section", {}, heading("메모", `${t.file} · note 열`), bound(t.file, row, "note")));

	const uses = usedBy(name, id).filter((u) => !data.schema.tables[u.table].hidden);
	const list = el("ul");
	for (const u of uses) {
		list.append(el("li", {}, el("a", { textContent: u.id, onclick: () => select(u.table, u.id) }),
			el("span", { class: "dim", textContent: `  ${data.schema.tables[u.table].label} · ${u.column}` })));
	}
	card.append(el("section", { class: "used" }, el("h4", { textContent: "어디서 쓰나" }), uses.length ? list : el("p", { class: "dim", textContent: "이 항목을 가리키는 다른 표의 줄은 없습니다." })));
	return card;
}

function itemsView() {
	const list = el("div", { class: "list" });
	for (const [name, t] of Object.entries(data.schema.tables)) {
		if (t.hidden) continue;
		list.append(el("h3", { textContent: t.label }));
		for (const r of rowsOf(t.file)) {
			const id = tableKey(name, r.row);
			const on = selected && selected.table === name && selected.id === id;
			list.append(el("button", { class: on ? "on" : "", onclick: () => select(name, id) }, id, " ", el("small", { textContent: label(name, r.row) })));
		}
	}
	return el("div", { class: "items" }, list, itemCard());
}

// --- Translations -----------------------------------------------------------------------

function textRows() {
	const out = [];
	for (const file of data.schema.locale) for (const r of rowsOf(file)) out.push({ file, row: r.row, key: r.cells.key });
	return out;
}

const isMissing = (r) => languagesOf(r.file).some((l) => cell(r.file, r.row, l) === "");
const isTemp = (r) => cell(r.file, r.row, "note").includes("임시");

function textsTable(languages) {
	const q = filters.search.toLowerCase();
	const rows = textRows().filter((r) => {
		if (filters.file && r.file !== filters.file) return false;
		if (filters.missing && !isMissing(r)) return false;
		if (filters.temp && !isTemp(r)) return false;
		if (!q) return true;
		return r.key.toLowerCase().includes(q) || languages.concat("note").some((l) => cell(r.file, r.row, l).toLowerCase().includes(q));
	});
	const head = el("tr", {}, el("th", { textContent: "키" }), ...languages.map((l) => el("th", { textContent: l })), el("th", { textContent: "메모" }));
	const table = el("table", {}, el("thead", {}, head));
	const body = el("tbody");
	for (const r of rows) {
		body.append(el("tr", {},
			el("td", { class: "key", textContent: r.key, title: r.file }),
			...languages.map((l) => el("td", {}, languageInput(r.file, r.row, l))),
			el("td", {}, bound(r.file, r.row, "note"))));
	}
	table.append(body);
	return el("div", {}, el("p", { class: "dim", textContent: `${rows.length}줄 표시` }), table);
}

function textsView() {
	const languages = [...new Set(data.schema.locale.flatMap(languagesOf))];
	const all = textRows();
	const holder = el("div", {}, textsTable(languages));
	const refresh = () => holder.replaceChildren(textsTable(languages));
	const check = (labelText, key) => el("label", {}, el("input", { type: "checkbox", checked: filters[key], onchange: (e) => { filters[key] = e.target.checked; refresh(); } }), ` ${labelText}`);
	const files = el("select", { onchange: (e) => { filters.file = e.target.value; refresh(); } }, el("option", { value: "", textContent: "모든 파일" }));
	for (const f of data.schema.locale) files.append(el("option", { value: f, textContent: f, selected: filters.file === f }));
	return el("div", {},
		el("div", { class: "filters" },
			el("input", { type: "search", placeholder: "키나 문구로 찾기", value: filters.search, oninput: (e) => { filters.search = e.target.value; refresh(); } }),
			files,
			check(`빠진 번역만 (${all.filter(isMissing).length})`, "missing"),
			check(`임시 번역만 (${all.filter(isTemp).length})`, "temp")),
		holder);
}

// --- Page -------------------------------------------------------------------------------

function render() {
	document.getElementById("tab-items").classList.toggle("on", tab === "items");
	document.getElementById("tab-texts").classList.toggle("on", tab === "texts");
	document.getElementById("main").replaceChildren(tab === "items" ? itemsView() : textsView());
	updateBar();
}

function updateBar() {
	document.getElementById("pending").textContent = edits.size ? `저장 안 한 변경 ${edits.size}개` : "";
	document.getElementById("save").disabled = edits.size === 0;
	document.getElementById("discard").disabled = edits.size === 0;
}

function showMessage(text, bad = false) {
	const box = document.getElementById("message");
	box.textContent = text;
	box.className = bad ? "bad" : "";
	box.hidden = false;
	clearTimeout(showMessage.timer);
	if (!bad) showMessage.timer = setTimeout(() => { box.hidden = true; }, 6000);
}

async function load() {
	const reply = await fetch("/api/data");
	data = await reply.json();
	render();
}

async function post(path) {
	const hashes = {};
	for (const e of edits.values()) hashes[e.file] = data.files[e.file].hash;
	const reply = await fetch(path, { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ edits: [...edits.values()], hashes }) });
	const body = await reply.json();
	if (reply.status === 409) {
		document.getElementById("preview").close();
		showMessage(`이 파일이 도구 밖에서 바뀌었습니다: ${body.conflict}\n덮어쓰지 않았습니다. 페이지를 새로 고치면 새 내용을 읽습니다(저장 안 한 변경은 사라집니다).`, true);
		return null;
	}
	if (!reply.ok) {
		document.getElementById("preview").close();
		showMessage(body.error || "요청이 실패했습니다.", true);
		return null;
	}
	return body;
}

async function openPreview() {
	const body = await post("/api/preview");
	if (!body) return;
	const table = el("table", {}, el("thead", {}, el("tr", {}, ...["파일", "항목", "열", "바뀌는 내용"].map((h) => el("th", { textContent: h })))));
	const rows = el("tbody");
	for (const c of body.changes) {
		rows.append(el("tr", {}, el("td", { textContent: c.file }), el("td", { textContent: c.key }), el("td", { textContent: c.column }),
			el("td", {}, el("div", { class: "old", textContent: c.old || "(비어 있음)" }), el("div", { textContent: c.new || "(비어 있음)" }))));
	}
	table.append(rows);
	document.getElementById("preview-list").replaceChildren(table);
	document.getElementById("preview-status").textContent = "";
	document.getElementById("preview-status").className = "";
	document.getElementById("preview-save").disabled = false;
	document.getElementById("preview").showModal();
}

async function save() {
	const status = document.getElementById("preview-status");
	status.textContent = "게임의 검사를 돌리는 중…";
	document.getElementById("preview-save").disabled = true;
	const body = await post("/api/save");
	if (!body) return;
	if (!body.ok) {
		status.textContent = `게임의 검사를 통과하지 못해 저장하지 않았습니다:\n${body.errors.join("\n")}`;
		status.className = "warn";
		return;
	}
	status.className = "";
	document.getElementById("preview").close();
	edits.clear();
	await load();
	const reload = { texts: "실행 중인 게임에 바로 반영했습니다.", data: "실행 중인 게임에 반영하고 오늘을 다시 시작했습니다.", failed: "실행 중인 게임에 반영하지 못했습니다. 게임에서 F5를 눌러 보세요." }[body.reloaded] || "";
	showMessage(`저장했습니다: ${body.saved.join(", ")}\n${reload}`);
}

document.getElementById("tab-items").addEventListener("click", () => { tab = "items"; render(); });
document.getElementById("tab-texts").addEventListener("click", () => { tab = "texts"; render(); });
document.getElementById("save").addEventListener("click", openPreview);
document.getElementById("discard").addEventListener("click", () => { edits.clear(); render(); });
document.getElementById("preview-cancel").addEventListener("click", () => document.getElementById("preview").close());
document.getElementById("preview-save").addEventListener("click", save);
window.addEventListener("beforeunload", (e) => { if (edits.size) e.preventDefault(); });
load();
