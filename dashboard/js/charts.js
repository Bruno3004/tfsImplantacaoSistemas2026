const CHART_DEFAULTS = {
    responsive: true,
    maintainAspectRatio: true,
    plugins: { legend: { labels: { color: "#94a3b8" } } },
    scales: {
        x: { ticks: { color: "#64748b" }, grid: { color: "#1e293b" } },
        y: { ticks: { color: "#64748b" }, grid: { color: "#334155" } }
    }
};

function buildResponseTimeChart(labels, datasets) {
    const ctx = document.getElementById("responseTimeChart").getContext("2d");
    if (window._rtChart) window._rtChart.destroy();
    window._rtChart = new Chart(ctx, {
        type: "line",
        data: { labels, datasets },
        options: { ...CHART_DEFAULTS }
    });
}

function buildUptimeChart(labels, data) {
    const ctx = document.getElementById("uptimeChart").getContext("2d");
    if (window._upChart) window._upChart.destroy();
    window._upChart = new Chart(ctx, {
        type: "bar",
        data: {
            labels,
            datasets: [{
                label: "Uptime %",
                data,
                backgroundColor: data.map(v => v >= 99 ? "#22c55e" : v >= 95 ? "#f59e0b" : "#ef4444"),
                borderRadius: 6
            }]
        },
        options: {
            ...CHART_DEFAULTS,
            scales: {
                ...CHART_DEFAULTS.scales,
                y: { ...CHART_DEFAULTS.scales.y, min: 0, max: 100 }
            }
        }
    });
}
