"use strict";

const DATA_ROOT = "../../builds/animation-catalog/";
const STORAGE_KEY = "cavepave-animation-review-v1";
const ORIGINS = {artist: "Artist", code: "Code effects", hybrid: "Artist + code", "third-party": "Third-party CC0", unverified: "Unverified origin"};
const STATUSES = {"in-use": "In game", available: "Available", legacy: "Legacy", reference: "Reference only"};
const $ = id => document.getElementById(id);
const state = {entries: [], group: "all", status: "all", origin: "all", decision: "all", search: "", speed: 1, background: "checker", playing: !matchMedia("(prefers-reduced-motion: reduce)").matches, cards: [], selected: null, inspector: {time: 0, frame: 0, playing: false}, review: {}};
const imageCache = new Map();
let storageAvailable = true;
let observer;
let lastTime = performance.now();
let toastTimer;

try { state.review = JSON.parse(localStorage.getItem(STORAGE_KEY) || "{}"); }
catch { state.review = {}; storageAvailable = false; }

function node(tag, className, text) {
  const element = document.createElement(tag);
  if (className) element.className = className;
  if (text !== undefined) element.textContent = text;
  return element;
}

function choice(id) { return state.review[id]?.decision || "undecided"; }
function isAnimated(entry) { return entry.kind === "animation" && entry.frames.length > 1 && entry.fps > 0; }
function toast(message) {
  $("toast").textContent = message; $("toast").hidden = false;
  clearTimeout(toastTimer); toastTimer = setTimeout(() => { $("toast").hidden = true; }, 2600);
}
function saveReview() {
  try { localStorage.setItem(STORAGE_KEY, JSON.stringify(state.review)); }
  catch { storageAvailable = false; toast("Browser storage is unavailable. Export your choices before closing."); }
  updateReviewCount();
}
function updateReviewCount() {
  const values = Object.values(state.review);
  const use = values.filter(item => item.decision === "use").length;
  const skip = values.filter(item => item.decision === "skip").length;
  $("reviewCount").textContent = use || skip ? `${use} Use · ${skip} Skip${storageAvailable ? " · saved locally" : " · session only"}` : "No choices saved yet";
}

function badges(entry) {
  const row = node("div", "badges");
  row.append(node("span", `badge ${entry.origin}`, ORIGINS[entry.origin]), node("span", `badge ${entry.status}`, STATUSES[entry.status]));
  if (entry.kind === "pose") row.append(node("span", "badge", "Single pose"));
  return row;
}

function setChoice(entry, value) {
  const previous = state.review[entry.id] || {};
  state.review[entry.id] = {...previous, decision: value, title: entry.title, updatedAt: new Date().toISOString()};
  saveReview();
  for (const card of state.cards) {
    if (card.entry.id === entry.id) {
      card.element.classList.toggle("chosen-use", value === "use");
      card.element.classList.toggle("chosen-skip", value === "skip");
      updateChoices(card.element.querySelector(".choices"), entry);
    }
  }
  if (state.selected?.id === entry.id) updateChoices($("detailChoices"), entry);
  if (state.decision !== "all") renderGallery();
}

function updateChoices(container, entry) {
  container.replaceChildren();
  for (const [value, label] of [["use", "Use"], ["skip", "Skip"], ["undecided", "Decide later"]]) {
    const button = node("button", "choice", label);
    button.dataset.value = value;
    button.setAttribute("aria-pressed", String(choice(entry.id) === value));
    button.setAttribute("aria-label", `${label}: ${entry.title}`);
    button.addEventListener("click", () => setChoice(entry, value));
    container.append(button);
  }
}

function getImage(entry) {
  if (!imageCache.has(entry.sheet)) {
    const image = new Image();
    image.src = entry.sheet.startsWith("data:") ? entry.sheet : DATA_ROOT + entry.sheet;
    const item = {image, ready: false, failed: false};
    const refresh = () => {
      for (const card of state.cards) if (card.entry.sheet === entry.sheet) draw(card.canvas, card.entry, frameAt(card.entry, card.time));
      if (state.selected?.sheet === entry.sheet && $("details").open) renderInspector();
    };
    image.onload = () => { item.ready = true; refresh(); };
    image.onerror = () => { item.failed = true; refresh(); };
    imageCache.set(entry.sheet, item);
    if (image.complete && image.naturalWidth) item.ready = true;
  }
  return imageCache.get(entry.sheet);
}

function frameAt(entry, time, loop = true) {
  if (!isAnimated(entry)) return 0;
  const total = entry.frames.reduce((sum, frame) => sum + frame.duration, 0);
  let elapsed = time * entry.fps;
  if (loop) elapsed %= total;
  else if (elapsed >= total) return entry.frames.length - 1;
  for (let index = 0; index < entry.frames.length; index++) {
    elapsed -= entry.frames[index].duration;
    if (elapsed < 0) return index;
  }
  return entry.frames.length - 1;
}

function draw(canvas, entry, index) {
  const box = canvas.getBoundingClientRect();
  const ratio = Math.min(devicePixelRatio || 1, 2);
  const width = Math.max(1, Math.round(box.width * ratio));
  const height = Math.max(1, Math.round(box.height * ratio));
  if (canvas.width !== width || canvas.height !== height) { canvas.width = width; canvas.height = height; }
  const context = canvas.getContext("2d");
  context.clearRect(0, 0, width, height);
  context.imageSmoothingEnabled = false;
  const item = getImage(entry);
  canvas.dataset.ready = String(item.ready);
  canvas.dataset.frame = String(index);
  if (!item.ready) {
    context.font = `${13 * ratio}px sans-serif`;
    context.fillStyle = "#aab4c3"; context.textAlign = "center";
    context.fillText(item.failed ? "Preview could not load" : "Loading frames…", width / 2, height / 2);
    return;
  }
  const frame = entry.frames[Math.min(index, entry.frames.length - 1)];
  const scale = Math.min((width - 28 * ratio) / entry.width, (height - 28 * ratio) / entry.height, 4 * ratio);
  const x = Math.round((width - frame.w * scale) / 2);
  const y = Math.round((height - entry.height * scale) / 2 + (entry.height - frame.h) * scale);
  context.drawImage(item.image, frame.x, frame.y, frame.w, frame.h, x, y, frame.w * scale, frame.h * scale);
}

function filteredEntries() {
  return state.entries.filter(entry => (state.group === "all" || entry.group === state.group)
    && (state.status === "all" || entry.status === state.status)
    && (state.origin === "all" || entry.origin === state.origin)
    && (state.decision === "all" || choice(entry.id) === state.decision)
    && (!state.search || `${entry.title} ${entry.group} ${entry.note} ${entry.sources.join(" ")}`.toLowerCase().includes(state.search)));
}

function renderGroups() {
  const counts = new Map();
  for (const entry of state.entries) counts.set(entry.group, (counts.get(entry.group) || 0) + 1);
  const order = ["Arthur", "Haze", "Thrantis", "Scar", "Ker", "Ratsman", "Lumen", "Environment & NPCs", "Entry cards", "Code effects", "Third-party VFX", "Static references"];
  const groups = [...counts.keys()].sort((a, b) => {
    const rank = name => order.includes(name) ? order.indexOf(name) : 99;
    return rank(a) - rank(b) || a.localeCompare(b);
  });
  $("groups").replaceChildren();
  for (const name of ["all", ...groups]) {
    const button = node("button", `group-button${state.group === name ? " active" : ""}`);
    button.append(node("span", "", name === "all" ? "All collections" : name), node("span", "", String(name === "all" ? state.entries.length : counts.get(name))));
    button.setAttribute("aria-pressed", String(state.group === name));
    button.addEventListener("click", () => { state.group = name; renderGroups(); renderGallery(); });
    $("groups").append(button);
  }
}

function renderGallery() {
  observer?.disconnect();
  state.cards = [];
  $("gallery").replaceChildren();
  const matches = filteredEntries();
  $("resultCount").textContent = `${matches.length} of ${state.entries.length} entries`;
  $("empty").hidden = matches.length > 0;
  observer = new IntersectionObserver(records => {
    for (const record of records) {
      const card = state.cards.find(item => item.element === record.target);
      if (card) { card.visible = record.isIntersecting; if (card.visible) getImage(card.entry); }
    }
  }, {rootMargin: "180px"});
  for (const entry of matches) {
    const element = node("article", `card${choice(entry.id) === "use" ? " chosen-use" : choice(entry.id) === "skip" ? " chosen-skip" : ""}`);
    element.dataset.id = entry.id;
    const preview = node("button", "card-preview");
    preview.setAttribute("aria-label", `Inspect ${entry.title}`);
    const stage = node("div", `stage ${state.background}`);
    const canvas = node("canvas"); canvas.setAttribute("aria-label", `${entry.title} preview`);
    const counter = node("span", "frame-counter", isAnimated(entry) ? `1 / ${entry.frames.length}` : entry.kind === "layers" ? `${entry.frames.length} static layers` : entry.kind === "expressions" ? `${entry.frames.length} static image${entry.frames.length === 1 ? "" : "s"}` : entry.frames.length === 1 ? "Single pose" : `${entry.frames.length} reference frames`);
    stage.append(canvas, counter, node("span", "view-label", "Inspect")); preview.append(stage);
    preview.addEventListener("click", () => openDetails(entry));
    const body = node("div", "card-body");
    const meta = `${entry.frames.length} ${entry.kind === "layers" ? "layers" : "frames"} · ${entry.width}×${entry.height}${isAnimated(entry) ? ` · ${entry.fps} FPS${entry.native || entry.origin === "code" || entry.origin === "hybrid" ? "" : " preview"}` : ""}`;
    body.append(badges(entry), node("h2", "", entry.title), node("div", "meta", meta), node("p", "hint", entry.recommendation));
    const choices = node("div", "choices"); updateChoices(choices, entry); body.append(choices);
    element.append(preview, body); $("gallery").append(element);
    state.cards.push({entry, element, canvas, counter, time: 0, visible: false}); observer.observe(element);
  }
  // Paint a first frame without depending on a visible-window animation tick.
  for (const card of state.cards) {
    const bounds = card.element.getBoundingClientRect();
    if (bounds.top < innerHeight + 180 && bounds.bottom > -180) {
      card.visible = true;
      draw(card.canvas, card.entry, 0);
    }
  }
}

async function copyPath(path) {
  try { await navigator.clipboard.writeText(path); toast("Source path copied"); }
  catch { toast("Select and copy the displayed source path manually."); }
}

function openDetails(entry) {
  state.selected = entry;
  state.inspector = {time: 0, frame: 0, playing: state.playing && isAnimated(entry)};
  $("detailTitle").textContent = entry.title; $("detailGroup").textContent = entry.group;
  $("detailBadges").replaceChildren(badges(entry));
  $("recommendation").textContent = entry.recommendation; $("detailNote").textContent = entry.note;
  const facts = [["Frames", String(entry.frames.length)], ["Canvas", `${entry.width} × ${entry.height} px`], ["Playback", isAnimated(entry) ? `${entry.fps} FPS` : entry.kind === "pose" ? "Single pose" : "Static selection"], ["Timing source", entry.timing], ["Game loop", entry.kind !== "animation" ? "Not an animation cycle" : entry.loop ? "Looping" : "One-shot / explicit lifecycle"], ["Godot clip", entry.animation || (entry.native === false && entry.origin !== "artist" ? "Runtime code; no SpriteFrames clip" : "Not registered")]];
  $("facts").replaceChildren();
  for (const [label, value] of facts) $("facts").append(node("dt", "", label), node("dd", "", value));
  $("aliases").hidden = !entry.aliases.length;
  $("aliases").textContent = entry.aliases.length ? `Identical duplicate folder${entry.aliases.length === 1 ? "" : "s"} also found: ${entry.aliases.join("; ")}. These copies are grouped here, not separate new animations. Nothing has been deleted.` : "";
  $("sourcePaths").replaceChildren();
  const sources = [...new Set(entry.sources)];
  for (const source of sources) {
    const row = node("div", "source-line");
    const code = node("code", "", source);
    const copy = node("button", "", "Copy"); copy.setAttribute("aria-label", `Copy ${source}`);
    copy.addEventListener("click", () => copyPath(source)); row.append(code, copy); $("sourcePaths").append(row);
  }
  $("deliveryDetails").hidden = !entry.sourceDelivery.length;
  $("deliveryDetails").open = false; $("deliveryPaths").textContent = entry.sourceDelivery.join("\n");
  $("notes").value = state.review[entry.id]?.notes || "";
  updateChoices($("detailChoices"), entry);
  $("detailStage").className = `stage ${state.background}`;
  $("scrub").max = entry.frames.length - 1; $("scrub").value = 0;
  $("loopPreview").checked = true; $("loopPreview").disabled = !isAnimated(entry);
  $("detailPlay").disabled = !isAnimated(entry);
  $("frameStrip").replaceChildren();
  for (let index = 0; index < entry.frames.length; index++) {
    const button = node("button"); button.setAttribute("aria-label", `${entry.kind === "layers" ? "Layer" : "Frame"} ${index + 1}`);
    const canvas = node("canvas"); const number = node("span", "", String(index + 1));
    button.append(canvas, number); button.addEventListener("click", () => selectFrame(index)); $("frameStrip").append(button);
  }
  getImage(entry);
  $("details").showModal();
  updateInspectorButtons();
  renderInspector();
}

function selectFrame(index) {
  const entry = state.selected; if (!entry) return;
  state.inspector.playing = false;
  state.inspector.frame = Math.max(0, Math.min(entry.frames.length - 1, index));
  state.inspector.time = entry.frames.slice(0, state.inspector.frame).reduce((sum, frame) => sum + frame.duration, 0) / (entry.fps || 1);
  updateInspectorButtons();
  renderInspector();
}

function renderInspector() {
  const entry = state.selected;
  if (!entry || !$("details").open) return;
  draw($("detailCanvas"), entry, state.inspector.frame);
  $("scrub").value = state.inspector.frame;
  $("frameLabel").textContent = `${entry.kind === "layers" ? "Layer" : "Frame"} ${state.inspector.frame + 1} / ${entry.frames.length}`;
  [...$("frameStrip").children].forEach((button, index) => {
    button.classList.toggle("active", index === state.inspector.frame);
    const canvas = button.querySelector("canvas");
    if (canvas.dataset.ready !== "true") draw(canvas, entry, index);
  });
  $("previousFrame").disabled = state.inspector.frame === 0;
  $("nextFrame").disabled = state.inspector.frame === entry.frames.length - 1;
}

function updateInspectorButtons() {
  $("detailPlay").textContent = state.inspector.playing ? "Pause" : "Play";
  $("previousFrame").disabled = state.inspector.frame === 0;
  $("nextFrame").disabled = !state.selected || state.inspector.frame === state.selected.frames.length - 1;
}

function animate(now) {
  const delta = Math.min((now - lastTime) / 1000, 0.1); lastTime = now;
  for (const card of state.cards) {
    if (!card.visible) continue;
    if (state.playing && !document.hidden && !$("details").open) card.time += delta * state.speed;
    const index = frameAt(card.entry, card.time);
    draw(card.canvas, card.entry, index);
    if (isAnimated(card.entry)) card.counter.textContent = `${index + 1} / ${card.entry.frames.length}`;
  }
  if ($("details").open && state.selected) {
    const entry = state.selected;
    if (state.inspector.playing && !document.hidden) {
      state.inspector.time += delta * state.speed;
      state.inspector.frame = frameAt(entry, state.inspector.time, $("loopPreview").checked);
      if (!$("loopPreview").checked && state.inspector.time * entry.fps >= entry.frames.reduce((sum, frame) => sum + frame.duration, 0)) {
        state.inspector.playing = false; updateInspectorButtons();
      }
    }
    renderInspector();
  }
  requestAnimationFrame(animate);
}

$("search").addEventListener("input", event => { state.search = event.target.value.toLowerCase().trim(); renderGallery(); });
for (const id of ["origin", "decision"]) $(id).addEventListener("change", event => { state[id] = event.target.value; renderGallery(); });
$("speed").addEventListener("change", event => { state.speed = Number(event.target.value); });
$("background").addEventListener("change", event => {
  state.background = event.target.value;
  document.querySelectorAll(".stage").forEach(element => { element.className = `stage ${state.background}`; });
});
$("togglePlay").addEventListener("click", () => {
  state.playing = !state.playing;
  $("togglePlay").textContent = state.playing ? "Pause previews" : "Play previews";
  $("togglePlay").setAttribute("aria-pressed", String(state.playing));
});
$("statuses").addEventListener("click", event => {
  const button = event.target.closest("[data-status]"); if (!button) return;
  state.status = button.dataset.status;
  $("statuses").querySelectorAll("button").forEach(item => item.classList.toggle("active", item === button));
  renderGallery();
});
$("closeDetails").addEventListener("click", () => $("details").close());
$("details").addEventListener("click", event => { if (event.target === $("details")) $("details").close(); });
$("details").addEventListener("close", () => { state.selected = null; state.inspector.playing = false; });
$("detailPlay").addEventListener("click", () => {
  if (!state.inspector.playing && state.inspector.frame === state.selected.frames.length - 1) state.inspector.time = 0;
  state.inspector.playing = !state.inspector.playing; updateInspectorButtons();
});
$("previousFrame").addEventListener("click", () => selectFrame(state.inspector.frame - 1));
$("nextFrame").addEventListener("click", () => selectFrame(state.inspector.frame + 1));
$("scrub").addEventListener("input", event => selectFrame(Number(event.target.value)));
$("notes").addEventListener("input", event => {
  if (!state.selected) return;
  const previous = state.review[state.selected.id] || {};
  state.review[state.selected.id] = {...previous, title: state.selected.title, notes: event.target.value, updatedAt: new Date().toISOString()}; saveReview();
});
$("exportReview").addEventListener("click", () => {
  const reviewed = state.entries.filter(entry => choice(entry.id) !== "undecided" || state.review[entry.id]?.notes).map(entry => ({id: entry.id, title: entry.title, origin: ORIGINS[entry.origin], gameStatus: STATUSES[entry.status], sources: entry.sources, decision: choice(entry.id), notes: state.review[entry.id]?.notes || ""}));
  const blob = new Blob([JSON.stringify({project: "Cave Pave", exportedAt: new Date().toISOString(), note: "Review preferences only; no game assets changed or deleted.", entries: reviewed}, null, 2)], {type: "application/json"});
  const url = URL.createObjectURL(blob); const link = node("a"); link.href = url; link.download = "cavepave-animation-choices.json"; link.click();
  setTimeout(() => URL.revokeObjectURL(url), 1000);
  toast(`Exported ${reviewed.length} reviewed entries`);
});

async function start() {
  $("togglePlay").textContent = state.playing ? "Pause previews" : "Play previews";
  $("togglePlay").setAttribute("aria-pressed", String(state.playing));
  try {
    let data = window.CAVE_PAVE_CATALOGUE;
    if (!data) {
      const response = await fetch(DATA_ROOT + "catalog.json");
      if (!response.ok) throw new Error(`Catalogue data returned HTTP ${response.status}`);
      data = await response.json();
    }
    state.entries = data.entries;
    $("totalEntries").textContent = data.coverage.catalogueEntries;
    $("coverage").textContent = `${data.coverage.coveredSourceFiles} / ${data.coverage.looseSourceFiles} animation source files indexed`;
    $("footer").textContent = `${data.coverage.nativeClips} native SpriteFrames clips · ${data.coverage.duplicateFolders} duplicate source folders grouped · Original art unchanged · Review choices never modify the game.`;
    renderGroups(); renderGallery(); updateReviewCount(); requestAnimationFrame(animate);
  } catch (error) {
    $("error").hidden = false;
    $("error").textContent = `Cannot load the local catalogue. Run the exporter and builder, then open this page through tools/serve_animation_catalog.py rather than file://. ${error.message}`;
    $("resultCount").textContent = "Catalogue unavailable";
  }
}
start();
