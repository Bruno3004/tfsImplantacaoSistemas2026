const API = window.API_URL || "http://localhost:5000";
const REFRESH_MS = 15000;

const COLORS = ["#6366f1","#22c55e","#f59e0b","#ef4444","#06b6d4","#a855f7"];

function dotClass(status) {
    return `dot-${status || "unknown"}`;
}

function renderServices(services) {
    const grid = document.getElementById("services-grid");
    grid.innerHTML = services.map(s => `
        <div class="service-card ${s.status}">
            <h3>${s.name}</h3>
            <div class="metrics">
                <span class="metric">
                    <label>Tipo</label><span>${s.type}</span>
                </span>
                <span class="metric">
                    <label>Response Time</label>
                    <span>${s.response_time_ms != null ? s.response_time_ms + " ms" : "—"}</span>
                </span>
                <span class="metric">
                    <label>Última verificação</label>
                    <span>${s.last_checked ? new Date(s.last_checked).toLocaleTimeString("pt-BR") : "—"}</span>
                </span>
            </div>
            <span class="badge ${s.status}">${s.status}</span>
        </div>
    `).join("");
}

function renderAlerts(alerts) {
    const list = document.getElementById("alerts-list");
    if (!alerts.length) {
        list.innerHTML = '<p class="empty-msg">Nenhum alerta recente.</p>';
        return;
    }
    list.innerHTML = alerts.slice(0, 10).map(a => `
        <div class="alert-item ${a.severity}">
            <span class="alert-service">${a.service}</span>
            <span class="alert-msg">${a.message}</span>
            <span class="alert-time">${new Date(a.created_at).toLocaleString("pt-BR")}</span>
        </div>
    `).join("");
}

async function fetchJSON(path) {
    const r = await fetch(API + path);
    if (!r.ok) throw new Error(r.statusText);
    return r.json();
}

async function updateDashboard() {
    try {
        const [status, uptime, metrics, alerts] = await Promise.all([
            fetchJSON("/health/status"),
            fetchJSON("/metrics/uptime"),
            fetchJSON("/metrics?hours=24"),
            fetchJSON("/alerts")
        ]);

        // Overall status
        const dot = document.getElementById("overall-dot");
        const txt = document.getElementById("overall-text");
        dot.className = `status-indicator ${dotClass(status.overall)}`;
        txt.textContent = status.overall === "healthy" ? "Saudável" :
                          status.overall === "degraded" ? "Degradado" : "Crítico";

        renderServices(status.services);
        renderAlerts(alerts);

        // Response time chart — group by service, last 20 points each
        const byService = {};
        metrics.forEach(m => {
            if (!byService[m.service]) byService[m.service] = [];
            byService[m.service].push({ t: m.checked_at, v: m.response_time_ms });
        });

        const allTimes = [...new Set(metrics.map(m => m.checked_at))].sort().slice(-20);
        const rtDatasets = Object.keys(byService).map((svc, i) => {
            const map = Object.fromEntries(byService[svc].map(p => [p.t, p.v]));
            return {
                label: svc,
                data: allTimes.map(t => map[t] ?? null),
                borderColor: COLORS[i % COLORS.length],
                backgroundColor: "transparent",
                tension: 0.3,
                spanGaps: true
            };
        });
        buildResponseTimeChart(allTimes.map(t => new Date(t).toLocaleTimeString("pt-BR")), rtDatasets);

        // Uptime chart
        buildUptimeChart(uptime.map(u => u.service), uptime.map(u => u.uptime_percent));

        document.getElementById("last-update").textContent =
            "Atualizado: " + new Date().toLocaleTimeString("pt-BR");

    } catch (e) {
        console.error("Erro ao atualizar dashboard:", e);
        document.getElementById("last-update").textContent = "Erro ao conectar à API";
    }
}

updateDashboard();
setInterval(updateDashboard, REFRESH_MS);
