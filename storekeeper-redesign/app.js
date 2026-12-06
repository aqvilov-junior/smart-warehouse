/* ============================================================
   Склад WMS · Рабочее место кладовщика — демо-логика
   Чистый JavaScript, без фреймворков.
   ============================================================ */
"use strict";

/* ---------------- Справочники ---------------- */

const OPERATIONS = {
  placement: { label: "Размещение", icon: "i-place", badge: "op-badge--placement" },
  move: { label: "Перемещение", icon: "i-move", badge: "op-badge--move" },
  pick: { label: "Отбор", icon: "i-pick", badge: "op-badge--pick" },
};

const PRODUCTS = {
  "2000000000013": { sku: "SKU-0001", name: "Вода питьевая" },
  "2000000000022": { sku: "SKU-0002", name: "Вода питьевая 0.5 л" },
  "2000000000030": { sku: "SKU-0003", name: "Салфетки влажные" },
};

/* Остатки в ячейках — финальное состояние демо-сценария (после 10→4→отбор 3) */
const CELL_STOCK = {
  "A-1-1": [
    { sku: "SKU-0001", name: "Вода питьевая", qty: 6 },
  ],
  "A-1-2": [
    { sku: "SKU-0001", name: "Вода питьевая", qty: 1 },
  ],
  "A-1-3": [
    { sku: "SKU-0002", name: "Вода питьевая 0.5 л", qty: 17 },
    { sku: "SKU-0003", name: "Салфетки влажные", qty: 2 },
  ],
};

/* ---------------- Демо-задания ---------------- */

let TASKS = [
  {
    id: "t1",
    number: "000000001",
    operation: "placement",
    status: "open",
    positions: [
      { id: "p1", sku: "SKU-0001", name: "Вода питьевая", ean: "2000000000013", source: null, destination: "A-1-1", plan: 10, fact: 10, requiredScans: 1, scans: 0 },
    ],
  },
  {
    id: "t2",
    number: "000000002",
    operation: "move",
    status: "open",
    positions: [
      { id: "p2", sku: "SKU-0001", name: "Вода питьевая", ean: "2000000000013", source: "A-1-1", destination: "A-1-2", plan: 4, fact: 4, requiredScans: 0, scans: 0 },
    ],
  },
  {
    id: "t3",
    number: "000000003",
    operation: "pick",
    status: "open",
    positions: [
      { id: "p3", sku: "SKU-0001", name: "Вода питьевая", ean: "2000000000013", source: "A-1-2", destination: null, plan: 3, fact: 3, requiredScans: 1, scans: 0 },
    ],
  },
];

/* ---------------- Утилиты DOM ---------------- */

const $ = (sel) => document.querySelector(sel);
const $$ = (sel) => Array.from(document.querySelectorAll(sel));
const svg = (name, cls = "") => `<svg class="icon ${cls}" aria-hidden="true"><use href="#${name}"/></svg>`;
const plural = (n, one, few, many) => {
  const m10 = n % 10, m100 = n % 100;
  if (m10 === 1 && m100 !== 11) return one;
  if (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14)) return few;
  return many;
};

/* ---------------- Навигация ---------------- */

const SCREENS = { tasks: "#screen-tasks", task: "#screen-task", scanner: "#screen-scanner", voice: "#screen-voice" };
let currentScreen = "tasks";

function showScreen(name) {
  currentScreen = name;
  Object.entries(SCREENS).forEach(([key, sel]) => {
    $(sel).hidden = key !== name;
  });
  $$(".bottomnav__item").forEach((btn) => {
    btn.classList.toggle("is-active", btn.dataset.nav === name);
  });
  if (name === "tasks") renderTasks();
  window.scrollTo({ top: 0 });
}

$$(".bottomnav__item").forEach((btn) => {
  btn.addEventListener("click", () => showScreen(btn.dataset.nav));
});

/* ---------------- Toast ---------------- */

let toastTimer;
function showToast(text) {
  const toast = $("#toast");
  $("#toast-text").textContent = text;
  toast.hidden = false;
  requestAnimationFrame(() => toast.classList.add("is-visible"));
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => {
    toast.classList.remove("is-visible");
    setTimeout(() => { toast.hidden = true; }, 200);
  }, 2600);
}

/* ---------------- Список заданий ---------------- */

let activeFilter = "all";

function routeText(pos) {
  if (pos.source && pos.destination) return `${pos.source} → ${pos.destination}`;
  if (pos.destination) return `→ ${pos.destination}`;
  if (pos.source) return `${pos.source} →`;
  return "";
}

function renderTasks() {
  const list = $("#task-list");
  const empty = $("#tasks-empty");
  const openTasks = TASKS.filter((t) => t.status === "open");
  const filtered = TASKS.filter((t) => activeFilter === "all" || t.operation === activeFilter);

  $("#tasks-count").textContent = openTasks.length
    ? `${openTasks.length} ${plural(openTasks.length, "задание ждёт", "задания ждут", "заданий ждут")} выполнения`
    : "Все задания выполнены";

  list.replaceChildren();
  empty.hidden = filtered.length !== 0;

  for (const task of filtered) {
    const op = OPERATIONS[task.operation];
    const pos = task.positions[0];
    const done = task.status === "done";
    const card = document.createElement("button");
    card.type = "button";
    card.className = `task-card op--${task.operation}${done ? " is-done" : ""}`;
    card.setAttribute("aria-label", `${op.label} № ${task.number}, ${task.positions.length} ${plural(task.positions.length, "позиция", "позиции", "позиций")}`);
    card.innerHTML = `
      <span class="task-card__icon">${svg(op.icon)}</span>
      <span class="task-card__body">
        <span class="task-card__title">${op.label} № ${task.number}</span>
        <span class="task-card__meta">
          <span>${task.positions.length} ${plural(task.positions.length, "позиция", "позиции", "позиций")}</span>
          ${pos ? `<span class="task-card__route">${svg("i-move")}<strong>${routeText(pos)}</strong></span>` : ""}
          ${done ? `<span class="done-chip">${svg("i-check", "icon--sm")} Выполнено</span>` : ""}
        </span>
      </span>
      ${done ? "" : `<span class="task-card__chevron">${svg("i-chevron-right")}</span>`}
    `;
    if (!done) card.addEventListener("click", () => openTask(task.id));
    list.append(card);
  }
}

$("#task-filter").addEventListener("click", (e) => {
  const chip = e.target.closest(".chip");
  if (!chip) return;
  activeFilter = chip.dataset.filter;
  $$("#task-filter .chip").forEach((c) => c.classList.toggle("is-active", c === chip));
  renderTasks();
});

function refreshTasks() {
  const btn = $("#refresh-tasks");
  btn.disabled = true;
  setTimeout(() => {
    btn.disabled = false;
    renderTasks();
    showToast("Список заданий обновлён");
  }, 500);
}
$("#refresh-tasks").addEventListener("click", refreshTasks);
$("#refresh-tasks-empty").addEventListener("click", refreshTasks);

/* ---------------- Карточка задания ---------------- */

let currentTask = null;

function openTask(id) {
  currentTask = TASKS.find((t) => t.id === id);
  if (!currentTask) return;
  const op = OPERATIONS[currentTask.operation];
  $("#task-op-badge").className = `op-badge ${op.badge}`;
  $("#task-op-icon").setAttribute("href", `#${op.icon}`);
  $("#task-op-label").textContent = op.label;
  $("#task-heading").textContent = `Задание № ${currentTask.number}`;
  $("#task-scan-feedback").textContent = "";
  $("#task-scan-feedback").className = "scan-feedback";
  $("#scanner-shell").hidden = true;
  $("#task-code-input").value = "";
  renderPositions();
  showScreen("task");
}

function positionVerified(pos) {
  return pos.scans >= pos.requiredScans;
}

function renderPositions() {
  const list = $("#position-list");
  list.replaceChildren();
  let verified = 0;

  for (const pos of currentTask.positions) {
    const isVerified = positionVerified(pos);
    if (isVerified) verified += 1;
    const scanRequired = pos.requiredScans > 0;
    const card = document.createElement("article");
    card.className = `position-card${isVerified ? " is-verified" : ""}`;

    const route = routeText(pos);
    card.innerHTML = `
      <div class="position-card__head">
        <div>
          <div class="position-card__sku">${pos.sku}</div>
          <div class="position-card__name">${pos.name}</div>
        </div>
        <span class="position-card__state" aria-hidden="true">${svg(isVerified ? "i-check" : (scanRequired ? "i-scan" : "i-check"))}</span>
      </div>
      ${route ? `<div class="position-card__route">${svg("i-map-pin")}<span>${route}</span></div>` : ""}
      <div class="position-card__foot">
        <div class="quantity" aria-label="Фактическое количество">
          <span class="quantity__label">Факт</span>
          <button class="quantity__btn" type="button" data-act="dec" aria-label="Уменьшить количество">${svg("i-minus")}</button>
          <span class="quantity__value" data-role="fact">${pos.fact}</span>
          <button class="quantity__btn" type="button" data-act="inc" aria-label="Увеличить количество">${svg("i-plus")}</button>
        </div>
        <span class="scan-count">
          ${scanRequired ? `${svg("i-scan")} Сверен: ${pos.scans}/${pos.requiredScans}` : `${svg("i-check")} Без сканирования`}
        </span>
      </div>
    `;

    card.querySelector('[data-act="dec"]').addEventListener("click", () => {
      pos.fact = Math.max(0, pos.fact - 1);
      card.querySelector('[data-role="fact"]').textContent = pos.fact;
    });
    card.querySelector('[data-act="inc"]').addEventListener("click", () => {
      pos.fact += 1;
      card.querySelector('[data-role="fact"]').textContent = pos.fact;
    });

    list.append(card);
  }

  const total = currentTask.positions.length;
  const pct = total ? Math.round((verified / total) * 100) : 0;
  $("#task-progress-fill").style.width = `${pct}%`;
  $("#task-progress-label").textContent = `Сверено ${verified} из ${total}`;
  $("#confirm-task").disabled = verified !== total;
}

/* ---------------- Сканирование в задании ---------------- */

$("#scan-open").addEventListener("click", () => {
  const shell = $("#scanner-shell");
  shell.hidden = !shell.hidden;
  if (!shell.hidden) $("#task-code-input").focus();
});

$("#task-code-submit").addEventListener("click", () => {
  const input = $("#task-code-input");
  scanIntoTask(input.value.trim());
  input.value = "";
});

$("#task-code-input").addEventListener("keydown", (e) => {
  if (e.key === "Enter") {
    e.preventDefault();
    $("#task-code-submit").click();
  }
});

$(".scan-block").addEventListener("click", (e) => {
  const codeBtn = e.target.closest(".scan-demo__code");
  if (codeBtn) scanIntoTask(codeBtn.dataset.code);
});

function setScanFeedback(text, kind) {
  const el = $("#task-scan-feedback");
  el.textContent = text;
  el.className = "scan-feedback";
  if (kind) el.classList.add(kind);
}

function scanIntoTask(code) {
  if (!currentTask || currentTask.status === "done") return;
  code = (code || "").replace(/\D/g, "");
  if (!code) { setScanFeedback("Введите или считайте код EAN-13.", "is-error"); return; }

  const product = PRODUCTS[code];
  if (!product) {
    setScanFeedback(`Код не найден: ${code}. Проверьте этикетку товара.`, "is-error");
    return;
  }

  const unverified = currentTask.positions.filter((p) => !positionVerified(p));
  const match = unverified.find((p) => p.ean === code);

  if (!unverified.length) {
    setScanFeedback("Все позиции уже сверены. Подтвердите задание.", "is-success");
  } else if (match) {
    match.scans += 1;
    setScanFeedback(`Товар подтверждён: ${product.name} (${product.sku}).`, "is-success");
  } else {
    const expected = unverified.map((p) => p.sku).join(", ");
    setScanFeedback(`Чужой товар: ${product.name} (${product.sku}). В задании — ${expected}.`, "is-error");
  }
  renderPositions();
}

/* ---------------- Подтверждение задания ---------------- */

$("#confirm-task").addEventListener("click", () => {
  if (!currentTask || $("#confirm-task").disabled) return;
  currentTask.status = "done";
  const num = currentTask.number;
  showToast(`Задание № ${num} выполнено`);
  currentTask = null;
  showScreen("tasks");
});

$("#back-to-tasks").addEventListener("click", () => {
  currentTask = null;
  showScreen("tasks");
});

/* ---------------- Самостоятельный сканер ---------------- */

$("#scanner-activate").addEventListener("click", () => {
  const shell = $("#scanner-shell-standalone");
  shell.hidden = !shell.hidden;
});

$("#scanner-form").addEventListener("submit", (e) => {
  e.preventDefault();
  const input = $("#standalone-code-input");
  scanStandalone(input.value.trim());
  input.value = "";
});

$("#screen-scanner").addEventListener("click", (e) => {
  const btn = e.target.closest(".scan-demo__code");
  if (btn) scanStandalone(btn.dataset.standaloneCode);
});

function setStandaloneFeedback(text, kind) {
  const el = $("#standalone-feedback");
  el.textContent = text;
  el.className = "scan-feedback";
  if (kind) el.classList.add(kind);
}

function scanStandalone(code) {
  code = (code || "").replace(/\D/g, "");
  const result = $("#standalone-result");
  if (!code) { setStandaloneFeedback("Введите или считайте код EAN-13.", "is-error"); result.hidden = true; return; }

  const product = PRODUCTS[code];
  if (!product) {
    setStandaloneFeedback(`Код не найден: ${code}. Товар отсутствует в базе.`, "is-error");
    result.hidden = true;
    return;
  }

  const cells = Object.entries(CELL_STOCK)
    .filter(([, items]) => items.some((it) => it.sku === product.sku))
    .map(([addr, items]) => ({ addr, qty: items.find((it) => it.sku === product.sku).qty }));

  setStandaloneFeedback(`Код распознан. Товар: ${product.name}.`, "is-success");
  result.hidden = false;
  result.innerHTML = `
    <div class="result-card__head">
      <h2 class="result-card__title">${product.name}</h2>
      <span class="position-card__sku">${product.sku}</span>
    </div>
    <ul class="stock-list">
      ${cells.length ? cells.map((c) => `
        <li>
          <span class="stock-list__name">Ячейка <strong>${c.addr}</strong></span>
          <span class="stock-list__qty">${c.qty} <small>ед.</small></span>
        </li>`).join("") : `
        <li><span class="stock-list__name">Товар не размещён в ячейках</span></li>`}
    </ul>
  `;
}

/* ---------------- Голосовой помощник ---------------- */

const SpeechRecognition = window.SpeechRecognition || window.webkitSpeechRecognition;
const canSpeak = Boolean(window.speechSynthesis && window.SpeechSynthesisUtterance);
const numberFormat = new Intl.NumberFormat("ru-RU");
const pluralRules = new Intl.PluralRules("ru-RU");
const unitForms = { one: "единица", few: "единицы", many: "единиц", other: "единицы" };
let lastVoiceSpeech = "";

function speakText(text) {
  if (!canSpeak || !text) return;
  const utterance = new SpeechSynthesisUtterance(text);
  utterance.lang = "ru-RU";
  window.speechSynthesis.cancel();
  window.speechSynthesis.speak(utterance);
}

function spokenQty(n) {
  return `${numberFormat.format(n)} ${unitForms[pluralRules.select(n)]}`;
}

function normalizeAddress(str) {
  const m = str.toUpperCase().match(/([ABАВ])[-\s]?(\d+)[-\s](\d+)/);
  if (!m) return null;
  const zone = m[1] === "А" ? "A" : m[1] === "В" ? "B" : m[1];
  return `${zone}-${m[2]}-${m[3]}`;
}

function voiceLookup(phrase) {
  const status = $("#voice-status");
  const result = $("#voice-result");
  const list = $("#voice-result-list");
  const title = $("#voice-result-title");
  phrase = (phrase || "").trim();
  if (!phrase) { status.textContent = "Введите адрес, название или артикул."; return; }

  status.textContent = "Проверяю остатки…";

  setTimeout(() => {
    const addr = normalizeAddress(phrase);
    let speech = "";

    if (addr) {
      const items = CELL_STOCK[addr];
      if (!items) {
        title.textContent = `Ячейка ${addr} не найдена`;
        list.innerHTML = "";
        status.textContent = "Ячейка не найдена. Уточните адрес.";
        result.hidden = true;
        speakText(`Ячейка ${addr} не найдена.`);
        return;
      }
      title.textContent = `Ячейка ${addr}`;
      list.innerHTML = items.map((it) => `
        <li>
          <span class="stock-list__name">${it.name}<small>${it.sku}</small></span>
          <span class="stock-list__qty">${numberFormat.format(it.qty)} <small>ед.</small></span>
        </li>`).join("");
      speech = items.length
        ? `В ячейке ${addr}: ${items.map((it) => `${it.name}, ${spokenQty(it.qty)}`).join(". ")}.`
        : `Ячейка ${addr} пуста.`;
      status.textContent = canSpeak ? "" : "Озвучивание недоступно на этом устройстве.";
    } else {
      const q = phrase.toLowerCase();
      const hits = Object.values(PRODUCTS).filter((p) =>
        p.name.toLowerCase().includes(q) || p.sku.toLowerCase().includes(q));
      if (!hits.length) {
        title.textContent = "Ничего не найдено";
        list.innerHTML = "";
        status.textContent = `По запросу «${phrase}» ничего не найдено.`;
        result.hidden = true;
        speakText("Ничего не найдено.");
        return;
      }
      title.textContent = "Остатки товара";
      list.innerHTML = hits.map((p) => {
        const cells = Object.entries(CELL_STOCK)
          .filter(([, items]) => items.some((it) => it.sku === p.sku))
          .map(([a, items]) => ({ a, qty: items.find((it) => it.sku === p.sku).qty }));
        const total = cells.reduce((s, c) => s + c.qty, 0);
        return `
          <li>
            <span class="stock-list__name">${p.name}<small>${p.sku}</small></span>
            <span class="stock-list__qty">${numberFormat.format(total)} <small>ед.</small></span>
          </li>
          ${cells.map((c) => `
            <li class="stock-list__sub">
              <span class="stock-list__name">Ячейка ${c.a}</span>
              <span class="stock-list__qty">${numberFormat.format(c.qty)} <small>ед.</small></span>
            </li>`).join("")}`;
      }).join("");
      speech = hits.map((p) => `${p.name}, артикул ${p.sku}, всего ${spokenQty(
        Object.entries(CELL_STOCK).reduce((s, [, items]) => s + (items.find((it) => it.sku === p.sku)?.qty || 0), 0)
      )}.`).join(". ");
      status.textContent = canSpeak ? "" : "Озвучивание недоступно на этом устройстве.";
    }

    result.hidden = false;
    lastVoiceSpeech = speech;
    speakText(speech);
  }, 350);
}

$("#voice-form").addEventListener("submit", (e) => {
  e.preventDefault();
  const input = $("#voice-input");
  voiceLookup(input.value);
});

$("#voice-replay").addEventListener("click", () => speakText(lastVoiceSpeech));

$("#screen-voice").addEventListener("click", (e) => {
  const btn = e.target.closest(".voice-demo__phrase");
  if (btn) {
    $("#voice-input").value = btn.dataset.phrase;
    voiceLookup(btn.dataset.phrase);
  }
});

$("#voice-button").addEventListener("click", () => {
  const status = $("#voice-status");
  if (!SpeechRecognition || !window.isSecureContext) {
    status.textContent = window.isSecureContext
      ? "Этот браузер не поддерживает распознавание речи. Введите запрос вручную."
      : "Для микрофона откройте WMS по HTTPS. Сейчас можно ввести запрос вручную.";
    return;
  }
  const recognition = new SpeechRecognition();
  recognition.lang = "ru-RU";
  recognition.maxAlternatives = 3;
  const btn = $("#voice-button");
  btn.classList.add("is-listening");
  status.textContent = "Слушаю…";
  recognition.onresult = (event) => {
    const alternatives = Array.from(event.results[event.resultIndex]).map((r) => r.transcript);
    voiceLookup(alternatives[0]);
  };
  recognition.onnomatch = () => { status.textContent = "Речь не распознана. Повторите фразу."; };
  recognition.onerror = (event) => {
    status.textContent = event.error === "not-allowed"
      ? "Разрешите доступ к микрофону."
      : "Микрофон недоступен. Введите запрос вручную.";
  };
  recognition.onend = () => { btn.classList.remove("is-listening"); };
  try { recognition.start(); } catch { btn.classList.remove("is-listening"); }
});

/* ---------------- Инициализация ---------------- */

showScreen("tasks");
