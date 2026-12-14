const $ = (id) => document.getElementById(id);
let currentSettings = {};
let toastTimer;
let settingsInitialized = false;

function toast(message, error = false) {
  const el = $("toast");
  el.textContent = message;
  el.classList.toggle("error", error);
  el.classList.add("show");
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => el.classList.remove("show"), 4200);
}

async function api(path, options = {}) {
  const response = await fetch(path, {
    ...options,
    headers: { "Content-Type": "application/json", ...(options.headers || {}) },
  });
  const data = await response.json();
  if (!response.ok) throw new Error(data.error || "The request could not be completed.");
  return data;
}

function setText(id, value) { $(id).textContent = value; }

function renderStatus(data) {
  currentSettings = data.settings || {};
  const running = data.status === "running";
  setText("vmStatus", ({running:"Running",stopped:"Stopped",not_created:"Not created",unavailable:"Unavailable"})[data.status] || "Unknown");
  setText("vmDetail", data.container?.Status || data.message || "Container state from Docker Compose");
  const accelerated = data.runtimeMode === "kvm";
  setText("kvmStatus", accelerated ? "Accelerated" : "Software mode");
  setText("kvmDetail", accelerated ? "/dev/kvm hardware acceleration" : "QEMU software emulation · slower performance");
  setText("dockerStatus", data.dockerAvailable ? "Connected" : "Offline");
  setText("dockerDetail", data.dockerAvailable ? "Docker CLI detected" : "Install or start Docker");
  setText("ramStatus", currentSettings.WINDOWS_RAM || "—");
  const windowsNames = {"10":"Windows 10 Pro","10l":"Windows 10 LTSC","10e":"Windows 10 Enterprise","11":"Windows 11 Pro","11l":"Windows 11 LTSC","11e":"Windows 11 Enterprise"};
  setText("profileVersion", windowsNames[currentSettings.WINDOWS_VERSION] || "Windows " + (currentSettings.WINDOWS_VERSION || "—"));
  setText("profileCpu", (currentSettings.WINDOWS_CPU_CORES || "—") + " cores");
  setText("profileDisk", currentSettings.WINDOWS_DISK_SIZE || "—");
  setText("profilePort", ":" + (currentSettings.WEB_PORT || "8006"));
  setText("profileUser", currentSettings.WINDOWS_USERNAME || "—");
  setText("hostLabel", data.dockerAvailable ? (accelerated ? "Host ready" : "Software mode") : "Docker unavailable");
  setText("hostSub", data.dockerAvailable ? (accelerated ? "Docker + KVM detected" : "Docker connected · no KVM") : "Check Docker daemon");
  $("hostPulse").className = "pulse " + (data.dockerAvailable ? "good" : "bad");
  $("lastUpdated").textContent = "Synced " + new Date().toLocaleTimeString();
  const logs = data.logs || data.message || "No container logs are available yet.";
  $("logPreview").textContent = logs.slice(-2600);
  $("fullLogs").textContent = logs;
  $("openDesktop").disabled = false;
  $("openDesktop").onclick = () => {
    const port = currentSettings.WEB_PORT || "8006";
    if (data.runtimeMode === "codespaces-software" && location.hostname.endsWith(".app.github.dev")) {
      const desktopHost = location.hostname.replace(/-\d+\.app\.github\.dev$/, "-" + port + ".app.github.dev");
      window.open("https://" + desktopHost, "_blank", "noopener");
      return;
    }
    const remoteHost = currentSettings.WEB_BIND_ADDRESS === "0.0.0.0";
    window.open("http://" + (remoteHost ? location.hostname : "localhost") + ":" + port, "_blank", "noopener");
  };
  if (!settingsInitialized || !$("settingsForm").dataset.edited) fillSettings(currentSettings);
}

function fillSettings(settings) {
  const form = $("settingsForm");
  settingsInitialized = true;
  form.dataset.edited = "";
  for (const [key, value] of Object.entries(settings)) {
    const field = form.elements.namedItem(key);
    if (field && key !== "WINDOWS_PASSWORD") field.value = value;
  }
  form.elements.WINDOWS_PASSWORD.value = "";
}

async function refresh() {
  try { renderStatus(await api("/api/status")); }
  catch (error) { toast(error.message, true); }
}

async function performAction(action) {
  const button = document.querySelector('[data-action="' + action + '"]');
  if (button) { button.disabled = true; button.textContent = "Working…"; }
  try {
    const result = await api("/api/action", {method:"POST",body:JSON.stringify({action})});
    toast(result.message);
    await refresh();
  } catch (error) { toast(error.message, true); }
  finally {
    if (button) { button.disabled = false; button.textContent = ({start:"Start",stop:"Stop",restart:"Restart"})[action]; }
  }
}

function showView(name) {
  document.querySelectorAll(".view").forEach(view => view.classList.toggle("active", view.id === "view-" + name));
  document.querySelectorAll(".nav-item").forEach(button => button.classList.toggle("active", button.dataset.view === name));
  setText("pageTitle", ({overview:"Overview",settings:"VM Settings",activity:"Activity & Logs"})[name] || "Overview");
}

document.querySelectorAll("[data-view]").forEach(button => button.addEventListener("click", () => showView(button.dataset.view)));
document.querySelectorAll("[data-go]").forEach(button => button.addEventListener("click", () => showView(button.dataset.go)));
document.querySelectorAll("[data-action]").forEach(button => button.addEventListener("click", () => performAction(button.dataset.action)));
$("refreshBtn").addEventListener("click", refresh);
$("logsRefresh").addEventListener("click", refresh);
$("settingsForm").addEventListener("input", () => { $("settingsForm").dataset.edited = "true"; });
$("settingsForm").addEventListener("change", () => { $("settingsForm").dataset.edited = "true"; });
$("settingsForm").addEventListener("submit", async event => {
  event.preventDefault();
  const form = event.currentTarget;
  const payload = Object.fromEntries(new FormData(form).entries());
  if (!payload.WINDOWS_PASSWORD) delete payload.WINDOWS_PASSWORD;
  const message = $("settingsMessage");
  message.textContent = "Saving…";
  try {
    const result = await api("/api/settings", {method:"POST",body:JSON.stringify(payload)});
    message.textContent = result.message;
    toast("Configuration saved successfully.");
    $("settingsForm").dataset.edited = "";
    await refresh();
  } catch (error) {
    message.textContent = error.message;
    toast(error.message, true);
  }
});
refresh();
setInterval(refresh, 15000);
