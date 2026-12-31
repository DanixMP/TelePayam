import { createTelevision } from "./tv.js";
import { translations } from "./translations.js";

const $ = (selector) => document.querySelector(selector);
const apiRoot = new URL("../api/v1/", import.meta.url);
const languageKey = "admin.locale";
const feedback = { status: [], error: [] };
const pageSize = 25;
const roleKeys = {
  student: "roleStudent",
  professor: "roleProfessor",
  staff: "roleStaff",
  moderator: "roleModerator",
  admin: "roleAdmin",
  super_admin: "roleSuperAdmin",
};
const statusKeys = {
  active: "statusActive",
  pending_profile: "statusPendingProfile",
  pending_approval: "statusPendingApproval",
  suspended: "statusSuspended",
  banned: "statusBanned",
  rejected: "statusRejected",
};
const reportStatusKeys = {
  open: "reportStatusOpen",
  assigned: "reportStatusAssigned",
  resolved: "reportStatusResolved",
  dismissed: "reportStatusDismissed",
};
const typeKeys = {
  message: "typeMessage",
  user: "typeUser",
  group: "typeGroup",
  channel: "typeChannel",
};
const reasonKeys = {
  "Harassment or abuse": "reasonHarassment",
  "Spam or scam": "reasonSpam",
  "Hate or discrimination": "reasonHate",
  Impersonation: "reasonImpersonation",
  "Violence or threat": "reasonViolence",
  Other: "reasonOther",
};
const outcomeKeys = {
  dismiss: "outcomeDismiss",
  warn: "outcomeWarn",
  mute: "outcomeMute",
  remove_content: "outcomeRemoveContent",
  ban: "outcomeBan",
  escalate: "outcomeEscalate",
};
const views = ["approvals", "users", "reports", "tv"];

let locale = "en";
let queueState = "loading";
let developmentCode = null;
let phone = "";
let session = null; // This tab only: never persist admin credentials in browser storage.
let registrations = null;
let busy = false;
let activeView = "approvals";
let overview = null;
let detailUser = null;
let detailReport = null;
let evidence = null;
let revealedNationalId = null;
let dialogStatus = [];
const userList = { items: [], total: 0, offset: 0, loading: true, loaded: false, error: false };
const reportList = { items: [], total: 0, offset: 0, loading: true, loaded: false, error: false };

function text(key, ...args) {
  const message = translations[locale][key];
  return typeof message === "function" ? message(...args) : message;
}

// Isolate names and identifiers interpolated into mixed-direction sentences.
const isolate = (value) => `\u2068${value}\u2069`;

function translate(root) {
  root.querySelectorAll("[data-i18n]").forEach((element) => {
    element.textContent = text(element.dataset.i18n);
  });
  root.querySelectorAll("[data-i18n-label]").forEach((element) => {
    element.setAttribute("aria-label", text(element.dataset.i18nLabel));
  });
  root.querySelectorAll("[data-i18n-placeholder]").forEach((element) => {
    element.setAttribute("placeholder", text(element.dataset.i18nPlaceholder));
  });
}

function formatNumber(value) {
  return new Intl.NumberFormat(locale).format(value);
}

function formatDate(value) {
  if (!value) return "—";
  // A date-only birthday represents a calendar day in every time zone.
  const dayOnly = /^\d{4}-\d{2}-\d{2}$/.test(value);
  return new Intl.DateTimeFormat(locale, {
    calendar: "persian",
    dateStyle: "medium",
    timeZone: dayOnly ? "UTC" : undefined,
  }).format(new Date(value));
}

function formatDateTime(value) {
  return value
    ? new Intl.DateTimeFormat(locale, { calendar: "persian", dateStyle: "medium", timeStyle: "short" }).format(new Date(value))
    : "—";
}

function roleLabel(role) {
  return roleKeys[role] ? text(roleKeys[role]) : role;
}

function statusLabel(status) {
  return statusKeys[status] ? text(statusKeys[status]) : text("unknownStatus");
}

function reportStatusLabel(status) {
  return reportStatusKeys[status] ? text(reportStatusKeys[status]) : status;
}

function typeLabel(type) {
  return typeKeys[type] ? text(typeKeys[type]) : type;
}

function reasonLabel(reason) {
  return reasonKeys[reason] ? text(reasonKeys[reason]) : reason;
}

function resolutionText(value) {
  if (!value) return "—";
  const index = value.indexOf(":");
  const outcome = index === -1 ? value : value.slice(0, index);
  const note = index === -1 ? "" : value.slice(index + 1).trim();
  const label = outcomeKeys[outcome] ? text(outcomeKeys[outcome]) : outcome;
  return note ? `${label} · ${note}` : label;
}

function labelApproval(button, name) {
  button.setAttribute("aria-label", text(button.dataset.i18n === "approving" ? "approving" : "approveStudent", isolate(name)));
}

function degreeLabel(degree) {
  switch (degree.trim().toLowerCase()) {
    case "bsc": case "bachelor": case "bachelor’s": case "bachelor's": case "کارشناسی":
      return text("degreeBachelor");
    case "msc": case "master": case "master’s": case "master's": case "کارشناسی ارشد":
      return text("degreeMaster");
    case "phd": case "doctorate": case "دکتری":
      return text("degreeDoctorate");
    case "other": case "سایر":
      return text("degreeOther");
    default:
      return degree;
  }
}

function setFeedback(channel, ...message) {
  feedback[channel] = message;
  $(`#${channel}`).textContent = message.length ? text(...message) : "";
}

function activeDialog() {
  const open = Array.from(document.querySelectorAll("dialog[open]"));
  return open.length ? open[open.length - 1] : null;
}

function dialogNotice(dialog) {
  return dialog ? dialog.querySelector(".notice") : null;
}

function dialogMessage(...message) {
  dialogStatus = message;
  const notice = dialogNotice(activeDialog());
  if (notice) notice.textContent = message.length ? text(...message) : "";
  else setFeedback("status", ...message);
}

function renderDevelopmentCode() {
  $("#dev-code").hidden = !developmentCode;
  $("#dev-code").textContent = developmentCode ? text("developmentCode", isolate(developmentCode)) : "";
}

function renderQueueState() {
  $("#count").textContent = registrations === null ? "" : formatNumber(registrations.length);
  $("#queue-state").textContent = text(queueState);
}

function renderStats(selector, cards) {
  const list = $(selector);
  list.replaceChildren(
    ...cards.map(({ label, value }) => {
      const item = document.createElement("li");
      item.className = "stat";
      const amount = document.createElement("span");
      amount.className = "stat-value";
      amount.textContent = typeof value === "number" ? formatNumber(value) : value;
      const caption = document.createElement("span");
      caption.className = "stat-label";
      caption.textContent = label;
      item.append(amount, caption);
      return item;
    }),
  );
}

function renderOverviewStats() {
  const users = overview?.users_by_status ?? {};
  renderStats("#user-stats", [
    { label: text("statAccounts"), value: overview ? overview.users_total : "—" },
    { label: text("statActive"), value: overview ? users.active ?? 0 : "—" },
    { label: text("statPending"), value: overview ? users.pending_approval ?? 0 : "—" },
    {
      label: text("statBlocked"),
      value: overview ? (users.suspended ?? 0) + (users.banned ?? 0) : "—",
    },
  ]);
  const reports = overview?.reports_by_status ?? {};
  renderStats("#report-stats", [
    { label: text("statOpenReports"), value: overview ? reports.open ?? 0 : "—" },
    { label: text("statUnderReview"), value: overview ? reports.assigned ?? 0 : "—" },
    { label: text("statResolved"), value: overview ? reports.resolved ?? 0 : "—" },
    { label: text("statDismissed"), value: overview ? reports.dismissed ?? 0 : "—" },
  ]);
}

function fact(label, value) {
  const wrapper = document.createElement("div");
  wrapper.className = "fact";
  const term = document.createElement("dt");
  term.textContent = label;
  const detail = document.createElement("dd");
  if (value instanceof Node) detail.append(value);
  else detail.textContent = value ?? "—";
  wrapper.append(term, detail);
  return wrapper;
}

function factList(items) {
  const list = document.createElement("ul");
  list.className = "fact-list";
  for (const item of items) {
    const entry = document.createElement("li");
    entry.textContent = item;
    list.append(entry);
  }
  return list;
}

function setCellLabels(row, keys) {
  const cells = row.querySelectorAll("th, td");
  keys.forEach((key, index) => {
    if (key && cells[index]) cells[index].dataset.label = text(key);
  });
}

function displayName(item) {
  const name = [item.first_name, item.last_name].filter(Boolean).join(" ").trim();
  return name || item.handle || item.phone || "—";
}

function personLine(person) {
  if (!person) return "—";
  const name = person.name || "—";
  return person.phone ? `${name} · ${person.phone}` : name;
}

function applyLocale(value) {
  locale = value === "fa" ? "fa" : "en";
  document.documentElement.lang = locale;
  document.documentElement.dir = locale === "fa" ? "rtl" : "ltr";
  document.title = text("pageTitle");
  $("#language").value = locale;
  translate(document);
  tv.render();
  renderDevelopmentCode();
  renderQueue(registrations);
  renderOverviewStats();
  renderUsers();
  renderReports();
  renderUserDialog();
  renderReportDialog();
  renderEvidence();
  setFeedback("status", ...feedback.status);
  setFeedback("error", ...feedback.error);
  if (dialogStatus.length) {
    const notice = dialogNotice(activeDialog());
    if (notice) notice.textContent = text(...dialogStatus);
  }
}

function errorKey(error) {
  switch (error.code) {
    case "network_error": return "networkError";
    case "otp_expired":
    case "otp_locked": return "codeUnavailable";
    case "otp_invalid": return "incorrectCode";
    case "otp_rate_limited": return "rateLimited";
    case "invalid_phone": return "invalidPhone";
    case "phone_exists": return "phoneExists";
    case "account_blocked":
    case "admin_access_required": return "adminAccess";
    case "totp_invalid":
    case "totp_setup_required": return "authenticatorRequired";
    case "self_status_change": return "selfStatusChange";
    case "protected_account": return "protectedAccount";
    case "admin_protected": return "adminProtected";
    case "account_not_moderatable": return "accountNotModeratable";
    case "status_unchanged": return "statusUnchanged";
    case "reason_required": return "statusReasonRequired";
    case "moderator_conflict": return "reviewConflict";
    case "report_closed": return "reportClosed";
    case "evidence_unavailable": return "evidenceUnavailable";
    case "message_required": return "messageRequired";
    case "unsafe_ban_target": return "unsafeBanTarget";
    case "tv_conflict": return "tvConflict";
    case "tv_invalid": return "tvInvalid";
    case "tv_size": return "tvSize";
    case "tv_format": return "tvFormat";
    case "tv_details": return "tvDetails";
    default: return error.status === 429 ? "rateLimited" : "requestFailed";
  }
}

function queryString(params) {
  const search = new URLSearchParams();
  for (const [key, value] of Object.entries(params)) {
    if (value !== "" && value !== null && value !== undefined) search.set(key, value);
  }
  const result = search.toString();
  return result ? `?${result}` : "";
}

function uploadRequest(url, headers, body, onProgress) {
  return new Promise((resolve, reject) => {
    const xhr = new XMLHttpRequest();
    xhr.open("POST", url);
    for (const [key, value] of Object.entries(headers)) xhr.setRequestHeader(key, value);
    xhr.upload.onprogress = event => {
      if (event.lengthComputable) onProgress(Math.floor(100 * event.loaded / event.total));
    };
    xhr.upload.onload = () => onProgress(100);
    xhr.onload = () => resolve(new Response(xhr.responseText, { status: xhr.status }));
    xhr.onerror = xhr.onabort = () => reject(new Error("network_error"));
    xhr.send(body);
  });
}

async function api(path, { body, token, method = body ? "POST" : "GET", keepalive = false, onProgress } = {}) {
  const headers = { Accept: "application/json" };
  if (body && !(body instanceof FormData)) headers["Content-Type"] = "application/json";
  if (token) headers.Authorization = `Bearer ${token}`;
  let response;
  try {
    response = onProgress ? await uploadRequest(new URL(path, apiRoot), headers, body, onProgress)
      : await fetch(new URL(path, apiRoot), {
      method, headers, body: body instanceof FormData ? body : JSON.stringify(body),
      credentials: "omit", cache: "no-store", keepalive,
    });
  } catch {
    throw Object.assign(new Error("network_error"), { code: "network_error" });
  }
  if (response.status === 204) return;
  if (!response.ok) {
    const result = await response.json().catch(() => null);
    const code = result?.error?.code ?? (path.startsWith("admin/tv") || path.startsWith("tv/")
      ? ({409: "tv_conflict", 413: "tv_size", 415: "tv_format",
          422: path.startsWith("admin/tv") ? "tv_details" : "tv_invalid"})[response.status] : undefined);
    throw Object.assign(new Error(code), {
      status: response.status, code,
    });
  }
  return response.json();
}

function revoke(pair, keepalive = false) {
  return api("auth/logout", {
    token: pair.access_token, body: { refresh_token: pair.refresh_token }, keepalive,
  });
}

async function acceptSession(pair) {
  if (!["admin", "super_admin"].includes(pair.user.role) || pair.user.status !== "active") {
    await revoke(pair).catch(() => {});
    throw Object.assign(new Error("admin_access_required"), { status: 403, code: "admin_access_required" });
  }
  session = pair;
  $("#manage-admins").hidden = pair.user.role !== "super_admin";
}

async function adminApi(path, body, method, onProgress) {
  const target = path === "tv/channels/main/programming" ? path : `admin/${path}`;
  const send = () => api(target, { body, method, token: session.access_token, onProgress });
  try {
    return await send();
  } catch (error) {
    if (error.status !== 401) throw error;
  }
  // UI actions are serialized so two requests cannot reuse a rotating refresh token.
  await acceptSession(await api("auth/refresh", { body: { refresh_token: session.refresh_token } }));
  return send();
}

function showCodes(show) {
  $("#phone-form").hidden = show;
  $("#code-form").hidden = !show;
  $(show ? "#phone-step" : "#codes-step").removeAttribute("aria-current");
  $(show ? "#codes-step" : "#phone-step").setAttribute("aria-current", "step");
  $("#code-form").reset();
  developmentCode = null;
  renderDevelopmentCode();
  $("#destination").textContent = show ? phone : "";
  $(show ? "#sms" : "#phone").focus();
}

function currentView() {
  const name = location.hash.replace(/^#/, "");
  return views.includes(name) ? name : "approvals";
}

function switchViewUI(view) {
  activeView = view;
  document.querySelectorAll("#panel-nav [data-view]").forEach((button) => {
    if (button.dataset.view === view) button.setAttribute("aria-current", "page");
    else button.removeAttribute("aria-current");
  });
  document.querySelectorAll(".view").forEach((section) => {
    section.hidden = section.dataset.view !== view;
  });
}

function resetLists() {
  tv.reset();
  registrations = null;
  queueState = "loading";
  overview = null;
  detailUser = null;
  detailReport = null;
  evidence = null;
  revealedNationalId = null;
  dialogStatus = [];
  Object.assign(userList, { items: [], total: 0, offset: 0, loading: true, loaded: false, error: false });
  Object.assign(reportList, { items: [], total: 0, offset: 0, loading: true, loaded: false, error: false });
  ["#user-search", "#user-role", "#user-status", "#report-search", "#report-status", "#report-type"].forEach((selector) => {
    $(selector).value = "";
  });
  $("#user-status-form").hidden = false;
  $("#status-reason").value = "";
  $("#report-resolve-form").reset();
  $("#evidence-panel").hidden = true;
  $("#load-evidence").hidden = false;
}

function signedOut() {
  session = null;
  phone = "";
  if ($("#user-dialog").open) $("#user-dialog").close();
  if ($("#report-dialog").open) $("#report-dialog").close();
  resetLists();
  renderQueue();
  renderOverviewStats();
  renderUsers();
  renderReports();
  renderUserDialog();
  renderReportDialog();
  renderEvidence();
  $("#panel").hidden = true;
  $("#panel-nav").hidden = true;
  $("#sign-out").hidden = true;
  $("#manage-admins").hidden = true;
  $("#manage-admins").open = false;
  $("#add-admin-form").reset();
  $("#sign-in").hidden = false;
  $("#phone-form").reset();
  showCodes(false);
  switchViewUI("approvals");
}

async function run(action) {
  if (busy) return;
  busy = true;
  const trigger = document.activeElement;
  let focusAfter;
  setFeedback("error");
  setFeedback("status");
  const notice = dialogNotice(activeDialog());
  if (notice) notice.textContent = "";
  const disabled = [];
  document.querySelectorAll("button").forEach((button) => {
    if (!button.disabled) {
      disabled.push(button);
      button.disabled = true;
    }
  });
  const readonly = [];
  document.querySelectorAll("input").forEach((input) => {
    if (!input.readOnly) {
      readonly.push(input);
      input.readOnly = true;
    }
  });
  try {
    focusAfter = await action();
  } catch (error) {
    let message = errorKey(error);
    if (session && [401, 403].includes(error.status)) {
      const old = session;
      signedOut();
      void revoke(old).catch(() => {});
      message = "sessionEnded";
    }
    const openNotice = dialogNotice(activeDialog());
    if (openNotice) openNotice.textContent = text(message);
    else setFeedback("error", message);
    if (document.activeElement === document.body && trigger instanceof HTMLButtonElement && trigger.isConnected) {
      focusAfter = trigger;
    }
  } finally {
    busy = false;
    disabled.forEach((button) => { button.disabled = false; });
    if (activeView === "tv") tv.render();
    readonly.forEach((input) => { input.readOnly = false; });
    focusAfter?.focus();
  }
}

async function sendCode() {
  phone = $("#phone").value.trim();
  const result = await api("auth/otp/request", { body: { phone } });
  showCodes(true);
  developmentCode = result.development_code;
  renderDevelopmentCode();
  setFeedback("status", "codeRequested");
}

function renderQueue(items = null) {
  registrations = items;
  const rows = $("#rows");
  rows.replaceChildren();
  $("#count").hidden = items === null;
  $("#requests").hidden = !items?.length;
  $("#queue-state").hidden = Boolean(items?.length);
  queueState = items === null ? "loading" : "noPending";
  renderQueueState();
  for (const item of items || []) {
    const row = $("#request-row").content.cloneNode(true);
    const name = [item.first_name, item.last_name].filter(Boolean).join(" ") || item.university_id;
    row.querySelector(".student-name").textContent = name;
    row.querySelector(".university-id").textContent = item.university_id;
    row.querySelector(".department").textContent = item.department;
    row.querySelector(".degree").textContent = degreeLabel(item.degree);
    row.querySelector(".national-id").textContent = item.national_id_masked;
    const button = row.querySelector(".approve");
    translate(row);
    labelApproval(button, name);
    button.addEventListener("click", () => run(() => approve(item.id, name, button)));
    rows.append(row);
  }
}

async function loadQueue() {
  try {
    renderQueue(await adminApi("approvals"));
  } catch (error) {
    if (registrations === null) {
      queueState = "retryQueue";
      renderQueueState();
    }
    throw error;
  }
}

async function approve(id, name, button) {
  const index = registrations.findIndex((item) => item.id === id);
  button.dataset.i18n = "approving";
  button.textContent = text("approving");
  labelApproval(button, name);
  try {
    await adminApi(`approvals/${encodeURIComponent(id)}`, { action: "approve" });
    renderQueue(registrations.filter((item) => item.id !== id));
    setFeedback("status", "approved", isolate(name));
  } catch (error) {
    if (error.code !== "approval_not_found") throw error;
    await loadQueue();
    setFeedback("status", "approvalReviewed");
  } finally {
    button.dataset.i18n = "approve";
    button.textContent = text("approve");
    labelApproval(button, name);
  }
  await refreshOverview();
  const remaining = $("#rows").querySelectorAll("th[scope=row]");
  return remaining[Math.min(index, remaining.length - 1)] ?? $("#refresh");
}

async function refreshOverview() {
  try {
    overview = await adminApi("overview");
    renderOverviewStats();
  } catch (error) {
    if (error.status === 401 || error.status === 403) throw error;
  }
}

function userRow(item) {
  const row = $("#user-row").content.cloneNode(true);
  row.querySelector(".user-name").textContent = displayName(item);
  const detail = [];
  if (item.handle) detail.push(`@${item.handle}`);
  if (item.university_id) detail.push(`${text("universityId")} ${item.university_id}`);
  else if (item.department) detail.push(item.department);
  row.querySelector(".user-account-detail").textContent = detail.join(" · ");
  row.querySelector(".user-phone").textContent = item.phone;
  row.querySelector(".user-role").textContent = roleLabel(item.role);
  const status = row.querySelector(".user-status");
  status.textContent = statusLabel(item.status);
  status.classList.add(`badge-${item.status}`);
  const joined = row.querySelector(".user-joined");
  joined.dateTime = item.created_at;
  joined.textContent = formatDate(item.created_at);
  setCellLabels(row, [null, "phone", "role", "status", "joined", null]);
  const button = row.querySelector(".view-user");
  translate(row);
  button.addEventListener("click", () => run(() => openUser(item.id)));
  return row;
}

function renderUsers() {
  const table = $("#users-table");
  const state = $("#users-state");
  const rows = $("#user-rows");
  rows.replaceChildren();
  $("#users-count").hidden = !userList.loaded;
  $("#users-count").textContent = userList.loaded ? formatNumber(userList.total) : "";
  let stateKey = null;
  if (userList.error) stateKey = "usersLoadError";
  else if (userList.loading && !userList.items.length) stateKey = "loadingUsers";
  else if (userList.loaded && !userList.items.length) stateKey = "noUsers";
  state.hidden = !stateKey;
  if (stateKey) state.textContent = text(stateKey);
  for (const item of userList.items) rows.append(userRow(item));
  table.hidden = userList.items.length === 0;
  const pagination = $("#users-pagination");
  pagination.hidden = !userList.loaded || userList.total === 0;
  $("#users-prev").disabled = userList.offset === 0;
  $("#users-next").disabled = userList.offset + userList.items.length >= userList.total;
  $("#users-range").textContent = userList.items.length
    ? text(
        "pageRange",
        formatNumber(userList.offset + 1),
        formatNumber(userList.offset + userList.items.length),
        formatNumber(userList.total),
      )
    : "";
}

async function loadUsers() {
  userList.loading = true;
  userList.error = false;
  renderUsers();
  try {
    const page = await adminApi(`users${queryString({
      search: $("#user-search").value.trim(),
      role: $("#user-role").value,
      status: $("#user-status").value,
      limit: pageSize,
      offset: userList.offset,
    })}`);
    userList.items = page.items;
    userList.total = page.total;
    userList.offset = page.offset;
    userList.loaded = true;
  } catch (error) {
    userList.error = true;
    userList.items = [];
    userList.total = 0;
    throw error;
  } finally {
    userList.loading = false;
    renderUsers();
  }
}

function reportRow(item) {
  const row = $("#report-row").content.cloneNode(true);
  row.querySelector(".report-reason").textContent = reasonLabel(item.reason);
  const target = [typeLabel(item.target_type), item.target_label, item.target_detail].filter(Boolean).join(" · ");
  row.querySelector(".report-target").textContent = target;
  row.querySelector(".report-reporter").textContent = item.reporter.name || item.reporter.phone;
  row.querySelector(".report-reporter-phone").textContent = item.reporter.phone;
  const status = row.querySelector(".report-status");
  status.textContent = reportStatusLabel(item.status);
  status.classList.add(`badge-${item.status}`);
  const filed = row.querySelector(".report-filed");
  filed.dateTime = item.created_at;
  filed.textContent = formatDate(item.created_at);
  setCellLabels(row, [null, "reporter", "status", "filed", null]);
  const button = row.querySelector(".review-report");
  translate(row);
  button.addEventListener("click", () => run(() => openReport(item.id)));
  return row;
}

function renderReports() {
  const table = $("#reports-table");
  const state = $("#reports-state");
  const rows = $("#report-rows");
  rows.replaceChildren();
  $("#reports-count").hidden = !reportList.loaded;
  $("#reports-count").textContent = reportList.loaded ? formatNumber(reportList.total) : "";
  let stateKey = null;
  if (reportList.error) stateKey = "reportsLoadError";
  else if (reportList.loading && !reportList.items.length) stateKey = "loadingReports";
  else if (reportList.loaded && !reportList.items.length) stateKey = "noReports";
  state.hidden = !stateKey;
  if (stateKey) state.textContent = text(stateKey);
  for (const item of reportList.items) rows.append(reportRow(item));
  table.hidden = reportList.items.length === 0;
  const pagination = $("#reports-pagination");
  pagination.hidden = !reportList.loaded || reportList.total === 0;
  $("#reports-prev").disabled = reportList.offset === 0;
  $("#reports-next").disabled = reportList.offset + reportList.items.length >= reportList.total;
  $("#reports-range").textContent = reportList.items.length
    ? text(
        "pageRange",
        formatNumber(reportList.offset + 1),
        formatNumber(reportList.offset + reportList.items.length),
        formatNumber(reportList.total),
      )
    : "";
}

async function loadReports() {
  reportList.loading = true;
  reportList.error = false;
  renderReports();
  try {
    const page = await adminApi(`reports${queryString({
      search: $("#report-search").value.trim(),
      status: $("#report-status").value,
      target_type: $("#report-type").value,
      limit: pageSize,
      offset: reportList.offset,
    })}`);
    reportList.items = page.items;
    reportList.total = page.total;
    reportList.offset = page.offset;
    reportList.loaded = true;
  } catch (error) {
    reportList.error = true;
    reportList.items = [];
    reportList.total = 0;
    throw error;
  } finally {
    reportList.loading = false;
    renderReports();
  }
}

async function openUser(id) {
  revealedNationalId = null;
  dialogStatus = [];
  detailUser = null;
  const dialog = $("#user-dialog");
  $("#user-title").textContent = text("userDetails");
  $("#user-subtitle").textContent = "";
  $("#user-dialog-state").textContent = text("loadingUser");
  $("#user-facts").replaceChildren();
  $("#user-access").hidden = true;
  if (!dialog.open) dialog.showModal();
  detailUser = await adminApi(`users/${encodeURIComponent(id)}`);
  $("#user-dialog-state").textContent = "";
  renderUserDialog();
}

function statusBlockedKey(user) {
  if (user.id === session?.user.id) return "selfStatusChange";
  if (user.role === "super_admin") return "protectedAccount";
  if (user.role === "admin" && session?.user.role !== "super_admin") return "adminProtected";
  if (["pending_profile", "pending_approval", "rejected"].includes(user.status)) {
    return "accountNotModeratable";
  }
  return "statusUnavailable";
}

function nationalIdValue(user) {
  const holder = document.createElement("span");
  const value = document.createElement("bdi");
  value.dir = "ltr";
  value.textContent = revealedNationalId || user.national_id_masked;
  const toggle = document.createElement("button");
  toggle.type = "button";
  toggle.className = "text-action national-toggle";
  toggle.textContent = text(revealedNationalId ? "hide" : "show");
  toggle.addEventListener("click", () => run(toggleNationalId));
  holder.append(value, " ", toggle);
  return holder;
}

async function toggleNationalId() {
  if (revealedNationalId) {
    revealedNationalId = null;
    renderUserDialog();
    return;
  }
  const result = await adminApi(`users/${encodeURIComponent(detailUser.id)}/national-id`);
  revealedNationalId = result.national_id;
  renderUserDialog();
}

function renderUserDialog() {
  const user = detailUser;
  if (!user) {
    $("#user-title").textContent = "";
    $("#user-subtitle").textContent = "";
    $("#user-facts").replaceChildren();
    $("#user-access").hidden = true;
    return;
  }
  $("#user-title").textContent = displayName(user);
  $("#user-subtitle").textContent = `${roleLabel(user.role)} · ${statusLabel(user.status)}`;
  const facts = [
    fact(text("phone"), user.phone),
    fact(text("accountId"), user.id),
  ];
  if (user.handle) facts.push(fact(text("handle"), `@${user.handle}`));
  facts.push(fact(text("role"), roleLabel(user.role)));
  facts.push(fact(text("status"), statusLabel(user.status)));
  facts.push(fact(text("joined"), formatDateTime(user.created_at)));
  facts.push(fact(text("lastSeen"), formatDateTime(user.last_seen)));
  if (user.birthday) facts.push(fact(text("birthday"), formatDate(user.birthday)));
  if (user.university_id) facts.push(fact(text("universityIdField"), user.university_id));
  if (user.degree) facts.push(fact(text("degree"), degreeLabel(user.degree)));
  if (user.department) facts.push(fact(text("department"), user.department));
  if (user.title) facts.push(fact(text("professorTitle"), user.title));
  if (user.national_id_masked) facts.push(fact(text("nationalIdMasked"), nationalIdValue(user)));
  if (user.bio) facts.push(fact(text("bio"), user.bio));
  if (user.correction_note) facts.push(fact(text("correctionRequest"), user.correction_note));
  if (user.staff_permissions && Object.keys(user.staff_permissions).length) {
    facts.push(fact(
      text("staffPermissions"),
      factList(Object.entries(user.staff_permissions).map(([key, value]) => `${key}: ${value}`)),
    ));
  }
  facts.push(fact(text("conversations"), formatNumber(user.conversations)));
  facts.push(fact(text("messagesSent"), formatNumber(user.messages)));
  facts.push(fact(text("reportsFiled"), formatNumber(user.reports_filed)));
  facts.push(fact(text("reportsAgainst"), formatNumber(user.reports_against)));
  const devices = user.devices.length
    ? factList(user.devices.map((device) => {
        const name = [device.platform, device.name].filter(Boolean).join(" · ");
        return `${name} · ${formatDateTime(device.last_seen)}`;
      }))
    : factList([text("noDevices")]);
  facts.push(fact(text("activeDevices"), devices));
  const activity = user.recent_audit.length
    ? factList(user.recent_audit.map((entry) => {
        const parts = [entry.action];
        if (entry.actor_name) parts.push(entry.actor_name);
        parts.push(formatDateTime(entry.created_at));
        return parts.join(" · ");
      }))
    : factList([text("noActivity")]);
  facts.push(fact(text("recentActivity"), activity));
  $("#user-facts").replaceChildren(...facts);

  const section = $("#user-access");
  const form = $("#user-status-form");
  const note = $("#user-status-note");
  section.hidden = false;
  if (user.can_change_status) {
    form.hidden = false;
    note.hidden = true;
    note.textContent = "";
    $("#status-select").value = user.status;
    $("#status-reason").value = "";
  } else {
    form.hidden = true;
    note.hidden = false;
    note.textContent = text(statusBlockedKey(user));
  }
}

async function openReport(id) {
  dialogStatus = [];
  detailReport = null;
  evidence = null;
  const dialog = $("#report-dialog");
  $("#report-title").textContent = text("reportDetails");
  $("#report-subtitle").textContent = "";
  $("#report-dialog-state").textContent = text("loadingReport");
  $("#report-facts").replaceChildren();
  $("#report-note-section").hidden = true;
  $("#report-resolve").hidden = true;
  $("#evidence-panel").hidden = true;
  $("#load-evidence").hidden = false;
  $("#report-resolve-form").reset();
  if (!dialog.open) dialog.showModal();
  detailReport = await adminApi(`reports/${encodeURIComponent(id)}`);
  $("#report-dialog-state").textContent = "";
  renderReportDialog();
}

function renderReportDialog() {
  const report = detailReport;
  if (!report) {
    $("#report-title").textContent = "";
    $("#report-subtitle").textContent = "";
    $("#report-facts").replaceChildren();
    $("#report-note-section").hidden = true;
    $("#report-resolve").hidden = true;
    $("#evidence-panel").hidden = true;
    return;
  }
  $("#report-title").textContent = reasonLabel(report.reason);
  $("#report-subtitle").textContent = `${typeLabel(report.target_type)} · ${reportStatusLabel(report.status)}`;
  const target = [typeLabel(report.target_type), report.target_label, report.target_detail]
    .filter(Boolean)
    .join(" · ");
  const facts = [
    fact(text("reportId"), report.id),
    fact(text("target"), target || "—"),
    fact(text("reporter"), personLine(report.reporter)),
    fact(text("filed"), formatDateTime(report.created_at)),
    fact(text("assignedTo"), report.assigned_to ? personLine(report.assigned_to) : text("unassigned")),
    fact(text("resolutionLabel"), resolutionText(report.resolution)),
    fact(text("resolvedBy"), report.resolved_by ? personLine(report.resolved_by) : "—"),
    fact(text("resolvedAt"), formatDateTime(report.resolved_at)),
  ];
  $("#report-facts").replaceChildren(...facts);
  $("#report-note-section").hidden = !report.note;
  $("#report-note").textContent = report.note || "";
  $("#report-resolve").hidden = !["open", "assigned"].includes(report.status);
}

function renderEvidence() {
  const panel = $("#evidence-panel");
  $("#load-evidence").hidden = Boolean(evidence);
  if (!evidence) {
    panel.hidden = true;
    return;
  }
  panel.hidden = false;
  const messages = evidence.messages;
  if (!messages.length) {
    $("#evidence-meta").textContent = text("evidenceEmpty");
  } else {
    const parts = [text("evidenceMeta", messages.length)];
    if (evidence.conversation_title) parts.push(evidence.conversation_title);
    if (evidence.captured_at) parts.push(formatDateTime(evidence.captured_at));
    $("#evidence-meta").textContent = parts.join(" · ");
  }
  $("#evidence-list").replaceChildren(...messages.map((message) => {
    const item = document.createElement("li");
    const meta = document.createElement("p");
    meta.className = "meta";
    const sender = document.createElement("bdi");
    sender.textContent = message.sender_name;
    const when = document.createElement("time");
    when.dateTime = message.created_at;
    when.textContent = formatDateTime(message.created_at);
    meta.append(sender, when);
    const body = document.createElement("p");
    body.dir = "auto";
    if (message.deleted_at) {
      body.className = "body deleted";
      body.textContent = text("deletedMessage");
    } else if (message.body) {
      body.className = "body";
      body.textContent = message.body;
    } else {
      body.className = "body";
      body.textContent = text("messageWithoutText", message.type);
    }
    item.append(meta, body);
    return item;
  }));
}

async function loadEvidence() {
  if (!detailReport) return;
  const button = $("#load-evidence");
  button.textContent = text("loadingEvidence");
  try {
    evidence = await adminApi(`reports/${encodeURIComponent(detailReport.id)}/evidence`);
    renderEvidence();
  } finally {
    button.textContent = text("viewEvidence");
  }
}

async function changeStatus() {
  const user = detailUser;
  if (!user) return;
  const status = $("#status-select").value;
  const reason = $("#status-reason").value.trim();
  if (status !== "active" && !reason) {
    dialogMessage("statusReasonRequired");
    $("#status-reason").focus();
    return;
  }
  await adminApi(`users/${encodeURIComponent(user.id)}/status`, {
    status,
    reason: reason || null,
  });
  detailUser = await adminApi(`users/${encodeURIComponent(user.id)}`);
  renderUserDialog();
  await loadUsers();
  await refreshOverview();
  dialogMessage("statusSaved", isolate(displayName(detailUser)), statusLabel(status));
}

async function resolveReport() {
  const report = detailReport;
  if (!report) return;
  const outcome = $("#outcome").value;
  const note = $("#resolution-note").value.trim();
  const updated = await adminApi(`reports/${encodeURIComponent(report.id)}/resolve`, {
    outcome,
    note: note || null,
  });
  detailReport = updated;
  renderReportDialog();
  await loadReports();
  await refreshOverview();
  dialogMessage("reportResolvedNotice", resolutionText(updated.resolution));
}

async function loadView(view) {
  if (view === "tv") await tv.load();
  else if (view === "approvals") await loadQueue();
  else if (view === "users" && !userList.loaded) await loadUsers();
  else if (view === "reports" && !reportList.loaded) await loadReports();
}

async function openView(view) {
  switchViewUI(view);
  if (location.hash !== `#${view}`) history.replaceState(null, "", `#${view}`);
  const heading = document.querySelector(`#view-${view} h1`);
  await loadView(view);
  await refreshOverview();
  heading?.focus();
}

function submit(form, input, invalidMessage, action) {
  form.noValidate = true;
  form.addEventListener("submit", (event) => {
    event.preventDefault();
    if (busy) return;
    if (!input.validity.valid || !input.value.trim()) {
      setFeedback("status");
      setFeedback("error", invalidMessage);
      input.focus();
      return;
    }
    run(action);
  });
}

submit($("#phone-form"), $("#phone"), "invalidPhone", sendCode);
$("#resend").addEventListener("click", () => run(sendCode));
$("#change-phone").addEventListener("click", () => run(() => showCodes(false)));
submit($("#code-form"), $("#sms"), "invalidCode", async () => {
  await acceptSession(await api("auth/otp/verify", { body: {
    phone, code: $("#sms").value,
    platform: "web", device_name: text("adminPanel"),
  } }));
  showCodes(false);
  $("#phone-form").reset();
  $("#sign-in").hidden = true;
  $("#panel").hidden = false;
  $("#sign-out").hidden = false;
  $("#panel-nav").hidden = false;
  const view = currentView();
  switchViewUI(view);
  await loadView(view);
  await refreshOverview();
  document.querySelector(`#view-${view} h1`)?.focus();
});
submit($("#add-admin-form"), $("#new-admin-phone"), "invalidPhone", async () => {
  const added = await adminApi("admins", { phone: $("#new-admin-phone").value.trim() });
  $("#add-admin-form").reset();
  setFeedback("status", "adminAdded", isolate(added.phone));
});
$("#refresh").addEventListener("click", () => run(async () => {
  await loadQueue();
  await refreshOverview();
  setFeedback("status", "refreshed");
}));
$("#sign-out").addEventListener("click", () => run(async () => {
  const old = session;
  signedOut();
  try {
    await revoke(old);
    setFeedback("status", "signedOut");
  } catch {
    setFeedback("error", "unconfirmedSignOut");
  }
}));

$("#panel-nav").addEventListener("click", (event) => {
  const button = event.target.closest("button[data-view]");
  if (!button || button.dataset.view === activeView) return;
  run(() => openView(button.dataset.view));
});

$("#users-filters").addEventListener("submit", (event) => {
  event.preventDefault();
  if (busy) return;
  run(async () => {
    userList.offset = 0;
    await loadUsers();
  });
});
$("#users-clear").addEventListener("click", () => run(async () => {
  $("#users-filters").reset();
  userList.offset = 0;
  await loadUsers();
}));
$("#users-refresh").addEventListener("click", () => run(async () => {
  await loadUsers();
  await refreshOverview();
}));
$("#users-prev").addEventListener("click", () => run(async () => {
  userList.offset = Math.max(0, userList.offset - pageSize);
  await loadUsers();
}));
$("#users-next").addEventListener("click", () => run(async () => {
  userList.offset += pageSize;
  await loadUsers();
}));

$("#reports-filters").addEventListener("submit", (event) => {
  event.preventDefault();
  if (busy) return;
  run(async () => {
    reportList.offset = 0;
    await loadReports();
  });
});
$("#reports-clear").addEventListener("click", () => run(async () => {
  $("#reports-filters").reset();
  reportList.offset = 0;
  await loadReports();
}));
$("#reports-refresh").addEventListener("click", () => run(async () => {
  await loadReports();
  await refreshOverview();
}));
$("#reports-prev").addEventListener("click", () => run(async () => {
  reportList.offset = Math.max(0, reportList.offset - pageSize);
  await loadReports();
}));
$("#reports-next").addEventListener("click", () => run(async () => {
  reportList.offset += pageSize;
  await loadReports();
}));

$("#user-status-form").addEventListener("submit", (event) => {
  event.preventDefault();
  if (busy) return;
  run(changeStatus);
});
$("#report-resolve-form").addEventListener("submit", (event) => {
  event.preventDefault();
  if (busy) return;
  run(resolveReport);
});
$("#load-evidence").addEventListener("click", () => {
  if (busy) return;
  run(loadEvidence);
});

document.querySelectorAll("dialog").forEach((dialog) => {
  dialog.querySelectorAll("[data-close]").forEach((button) => {
    button.addEventListener("click", () => dialog.close());
  });
  dialog.addEventListener("close", () => {
    dialogStatus = [];
    if (dialog.id === "user-dialog") {
      detailUser = null;
      revealedNationalId = null;
      renderUserDialog();
    } else {
      detailReport = null;
      evidence = null;
      renderReportDialog();
      renderEvidence();
    }
  });
});

window.addEventListener("pagehide", () => {
  if (session) void revoke(session, true).catch(() => {});
  signedOut();
  setFeedback("status");
  setFeedback("error");
});

// Accept Persian and Arabic numerals from mobile keyboards before HTML validation.
document.querySelectorAll("input").forEach((input) => input.addEventListener("input", () => {
  const ascii = input.value.replace(/[۰-۹٠-٩]/g, (digit) => String(digit.charCodeAt(0) & 15));
  if (ascii !== input.value) input.value = ascii;
}));

const tv = createTelevision({
  request: adminApi,
  text, formatDateTime, run, setFeedback,
  visible: () => !!session && activeView === "tv",
});

let savedLocale;
try { savedLocale = localStorage.getItem(languageKey); } catch { /* Storage may be disabled. */ }
applyLocale(savedLocale);
$("#language").hidden = false;
$("#language").addEventListener("change", (event) => {
  applyLocale(event.target.value);
  try { localStorage.setItem(languageKey, locale); } catch { /* Apply in this tab anyway. */ }
});
