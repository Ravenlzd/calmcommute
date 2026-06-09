const http = require("http");
const fs = require("fs");
const os = require("os");
const path = require("path");
const { spawn } = require("child_process");

const port = Number(process.env.PORT || 8080);
const storagePath = process.env.UPLOADS_PATH || path.join(__dirname, "uploads.json");
const uploads = loadUploads();

function sendJson(response, statusCode, payload) {
  response.writeHead(statusCode, {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Methods": "GET,POST,DELETE,OPTIONS",
    "Access-Control-Allow-Headers": "Content-Type",
  });
  response.end(JSON.stringify(payload, null, 2));
}

function readBody(request) {
  return new Promise((resolve, reject) => {
    let body = "";
    request.on("data", (chunk) => {
      body += chunk;
      if (body.length > 1_000_000) {
        request.destroy();
        reject(new Error("Payload too large"));
      }
    });
    request.on("end", () => resolve(body));
    request.on("error", reject);
  });
}

function dashboardHtml() {
  const rows = uploads
    .map((item, index) => {
      const time = escapeHtml(item.timestamp || item.receivedAt || "");
      const route = escapeHtml(item.routeName || "Unknown route");
      const destination = escapeHtml(item.destinationName || "");
      const eta = escapeHtml(String(item.eta ?? "-"));
      const stress = escapeHtml(String(normalizeStress(item.stressLevel) ?? "-"));
      const mode = escapeHtml(item.mode || "-");
      const heartRate = escapeHtml(item.heartRate ? `${item.heartRate} bpm` : "Not shared");
      const bluetooth = escapeHtml(item.bluetoothStatus || "Not shared");
      const health = escapeHtml(item.healthStatus || "Not shared");
      const signals = escapeHtml((item.enabledSignals || []).join(", ") || "None");
      const json = escapeHtml(JSON.stringify(item, null, 2));
      return `<tr>
        <td>${uploads.length - index}</td>
        <td>${time}</td>
        <td><strong>${route}</strong><small>${destination}</small></td>
        <td>${eta} min</td>
        <td>${stress}/6</td>
        <td>${mode}</td>
        <td>${heartRate}</td>
        <td>${bluetooth}<small>${health}</small></td>
        <td>${signals}</td>
        <td><details><summary>JSON</summary><pre>${json}</pre></details></td>
      </tr>`;
    })
    .join("");

  return `<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <meta http-equiv="refresh" content="5" />
  <title>CalmCommute Dashboard</title>
  <style>
    :root {
      --ink: #050505;
      --muted: #5f5f5f;
      --panel: #ffffff;
      --line: #d7d7d7;
      --forest: #050505;
      --clay: #3a3a3a;
      --wash: #f3f3f3;
    }
    * { box-sizing: border-box; }
    body {
      margin: 0;
      font-family: ui-sans-serif, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
      color: var(--ink);
      background: #f5f5f5;
    }
    main {
      width: min(1280px, calc(100vw - 32px));
      margin: 0 auto;
      padding: 32px 0;
    }
    header {
      display: flex;
      justify-content: space-between;
      gap: 20px;
      align-items: flex-end;
      margin-bottom: 22px;
    }
    h1 { margin: 0; font-size: clamp(28px, 5vw, 48px); letter-spacing: 0; }
    p { color: var(--muted); margin: 8px 0 0; }
    .status {
      padding: 10px 14px;
      border: 1px solid var(--line);
      border-radius: 8px;
      background: white;
      font-weight: 700;
    }
    .grid {
      display: grid;
      grid-template-columns: minmax(0, 1.4fr) minmax(280px, 0.8fr);
      gap: 18px;
    }
    section {
      background: white;
      border: 1px solid var(--line);
      border-radius: 8px;
      padding: 18px;
    }
    h2 { margin: 0 0 14px; font-size: 20px; }
    table { width: 100%; border-collapse: collapse; }
    th, td {
      text-align: left;
      vertical-align: top;
      border-top: 1px solid var(--line);
      padding: 11px 8px;
      font-size: 14px;
    }
    th { color: var(--muted); font-weight: 800; }
    td small { display: block; color: var(--muted); margin-top: 4px; }
    pre {
      margin: 0;
      white-space: pre-wrap;
      font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
      font-size: 13px;
    }
    ul { list-style: none; margin: 0; padding: 0; display: grid; gap: 10px; }
    li {
      display: grid;
      gap: 4px;
      padding: 12px;
      border-radius: 8px;
      background: var(--wash);
      border: 1px solid var(--line);
    }
    li span, li small { color: var(--muted); }
    .actions {
      display: flex;
      gap: 10px;
      flex-wrap: wrap;
      margin-top: 14px;
    }
    button, a.button {
      appearance: none;
      border: 0;
      border-radius: 8px;
      padding: 11px 14px;
      background: var(--forest);
      color: white;
      font-weight: 800;
      text-decoration: none;
      cursor: pointer;
    }
    button.secondary { background: var(--clay); }
    .table-wrap { overflow-x: auto; }
    .empty {
      padding: 32px;
      border: 1px dashed var(--line);
      border-radius: 8px;
      color: var(--muted);
      background: var(--wash);
    }
    @media (max-width: 760px) {
      header { display: block; }
      .grid { grid-template-columns: 1fr; }
      .status { margin-top: 14px; display: inline-block; }
      section { margin-top: 16px; }
    }
  </style>
</head>
<body>
  <main>
    <header>
      <div>
        <h1>CalmCommute Dashboard</h1>
        <p>Live developer view of the consented data sent from the iPhone app.</p>
      </div>
      <div class="status">${uploads.length} upload${uploads.length === 1 ? "" : "s"} received</div>
    </header>
    <div class="grid">
      <section>
        <h2>Uploads by Time</h2>
        ${rows ? `<div class="table-wrap"><table>
          <thead>
            <tr>
              <th>#</th>
              <th>Time</th>
              <th>Route</th>
              <th>ETA</th>
              <th>Stress</th>
              <th>Mode</th>
              <th>Heart</th>
              <th>Signals</th>
              <th>Shared</th>
              <th>Raw</th>
            </tr>
          </thead>
          <tbody>${rows}</tbody>
        </table></div>` : `<div class="empty">No phone data received yet. Keep this server running and open the app on the same Wi-Fi network.</div>`}
        <div class="actions">
          <a class="button" href="/api/latest">Open JSON</a>
          <form method="post" action="/clear"><button class="secondary" type="submit">Clear dashboard</button></form>
        </div>
      </section>
      <section>
        <h2>Connection</h2>
        <ul>
          <li><strong>Automatic discovery</strong><span>Backend advertises _calmcommute._tcp on the local network.</span><small>Leave this process running on the laptop.</small></li>
          <li><strong>Stored uploads</strong><span>${uploads.length} total in memory</span><small>Newest uploads appear at the top.</small></li>
        </ul>
      </section>
    </div>
  </main>
</body>
</html>`;
}

function escapeHtml(value) {
  return value
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#039;");
}

const server = http.createServer(async (request, response) => {
  if (request.method === "OPTIONS") {
    sendJson(response, 204, {});
    return;
  }

  if (request.method === "GET" && request.url === "/") {
    response.writeHead(200, { "Content-Type": "text/html; charset=utf-8" });
    response.end(dashboardHtml());
    return;
  }

  if (request.method === "GET" && request.url === "/api/latest") {
    sendJson(response, 200, uploads[0] || null);
    return;
  }

  if (request.method === "GET" && request.url === "/api/uploads") {
    sendJson(response, 200, uploads);
    return;
  }

  if (request.method === "DELETE" && request.url === "/api/uploads") {
    uploads.length = 0;
    saveUploads();
    sendJson(response, 200, { ok: true, uploads: uploads.length });
    return;
  }

  if (request.method === "GET" && request.url === "/api/health") {
    sendJson(response, 200, {
      ok: true,
      uploads: uploads.length,
      service: "_calmcommute._tcp",
      receivedAt: new Date().toISOString(),
    });
    return;
  }

  if (request.method === "POST" && request.url === "/api/commutes") {
    try {
      const body = await readBody(request);
      const payload = JSON.parse(body || "{}");
      const entry = normalizeUpload({ ...payload, receivedAt: new Date().toISOString() });
      uploads.unshift(entry);
      uploads.splice(25);
      saveUploads();
      console.log(`[upload] ${entry.routeName || "Unknown route"} ${entry.eta || "-"} min`);
      sendJson(response, 201, { ok: true, received: entry });
    } catch (error) {
      sendJson(response, 400, { ok: false, error: error.message });
    }
    return;
  }

  if (request.method === "POST" && request.url === "/clear") {
    uploads.length = 0;
    saveUploads();
    response.writeHead(303, { Location: "/" });
    response.end();
    return;
  }

  sendJson(response, 404, { ok: false, error: "Not found" });
});

server.listen(port, "0.0.0.0", () => {
  const addresses = Object.values(os.networkInterfaces())
    .flat()
    .filter((item) => item && item.family === "IPv4" && !item.internal)
    .map((item) => item.address);

  console.log(`CalmCommute backend running on http://localhost:${port}`);
  if (process.env.HIDE_PHONE_URLS !== "1") {
    for (const address of addresses) {
      console.log(`Phone URL: http://${address}:${port}`);
    }
  }
  advertiseBonjour();
});

function advertiseBonjour() {
  if (process.env.DISABLE_BONJOUR === "1") {
    return;
  }

  const advertiser = spawn("dns-sd", ["-R", "CalmCommute", "_calmcommute._tcp", "local", String(port)], {
    stdio: "ignore",
  });

  advertiser.on("error", () => {
    console.log("Bonjour advertisement unavailable; simulator fallback still works.");
  });

  const stop = () => {
    advertiser.kill();
    server.close(() => process.exit(0));
    setTimeout(() => process.exit(0), 250).unref();
  };
  process.once("SIGINT", stop);
  process.once("SIGTERM", stop);
}

function loadUploads() {
  try {
    const data = fs.readFileSync(storagePath, "utf8");
    return JSON.parse(data).map(normalizeUpload);
  } catch {
    return [];
  }
}

function saveUploads() {
  fs.mkdirSync(path.dirname(storagePath), { recursive: true });
  fs.writeFileSync(storagePath, JSON.stringify(uploads, null, 2));
}

function normalizeUpload(upload) {
  return {
    ...upload,
    stressLevel: normalizeStress(upload.stressLevel),
  };
}

function normalizeStress(value) {
  const stress = Number(value);
  if (!Number.isFinite(stress)) {
    return null;
  }

  return Math.max(1, Math.min(6, Math.round(stress)));
}
