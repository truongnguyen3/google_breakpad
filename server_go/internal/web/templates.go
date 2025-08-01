package web

// indexHTML is the main dashboard HTML
const indexHTML = `<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Breakpad Crash Reporter</title>
    <link rel="stylesheet" href="/static/css/style.css">
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
</head>
<body>
    <div class="container">
        <header>
            <h1>🔧 Breakpad Crash Reporter</h1>
            <nav>
                <a href="/" class="active">Dashboard</a>
                <a href="/reports">Reports</a>
                <a href="/api/health">Health</a>
            </nav>
        </header>

        <main id="dashboard">
            <div class="stats-grid">
                <div class="stat-card">
                    <h3>Total Crashes</h3>
                    <div class="stat-number" id="total-crashes">-</div>
                </div>
                <div class="stat-card">
                    <h3>Today</h3>
                    <div class="stat-number" id="crashes-today">-</div>
                </div>
                <div class="stat-card">
                    <h3>This Week</h3>
                    <div class="stat-number" id="crashes-week">-</div>
                </div>
                <div class="stat-card">
                    <h3>This Month</h3>
                    <div class="stat-number" id="crashes-month">-</div>
                </div>
            </div>

            <div class="charts-grid">
                <div class="chart-container">
                    <h3>Top Crash Reasons</h3>
                    <canvas id="crash-reasons-chart"></canvas>
                </div>
                <div class="chart-container">
                    <h3>Operating Systems</h3>
                    <canvas id="os-breakdown-chart"></canvas>
                </div>
            </div>

            <div class="recent-crashes">
                <h3>Recent Crashes</h3>
                <div class="table-container">
                    <table id="recent-crashes-table">
                        <thead>
                            <tr>
                                <th>ID</th>
                                <th>Time</th>
                                <th>OS</th>
                                <th>Reason</th>
                                <th>Status</th>
                                <th>Actions</th>
                            </tr>
                        </thead>
                        <tbody>
                            <tr>
                                <td colspan="6" class="loading">Loading...</td>
                            </tr>
                        </tbody>
                    </table>
                </div>
            </div>
        </main>
    </div>

    <script src="/static/js/app.js"></script>
    <script>
        // Initialize dashboard when page loads
        document.addEventListener('DOMContentLoaded', function() {
            initDashboard();
        });
    </script>
</body>
</html>`

// dashboardHTML is an alias for indexHTML
const dashboardHTML = indexHTML

// reportsHTML is the reports listing page
const reportsHTML = `<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Crash Reports - Breakpad</title>
    <link rel="stylesheet" href="/static/css/style.css">
</head>
<body>
    <div class="container">
        <header>
            <h1>🔧 Breakpad Crash Reporter</h1>
            <nav>
                <a href="/">Dashboard</a>
                <a href="/reports" class="active">Reports</a>
                <a href="/api/health">Health</a>
            </nav>
        </header>

        <main>
            <div class="page-header">
                <h2>Crash Reports</h2>
                <div class="filters">
                    <select id="os-filter">
                        <option value="">All Operating Systems</option>
                        <option value="Windows">Windows</option>
                        <option value="macOS">macOS</option>
                        <option value="Linux">Linux</option>
                        <option value="Android">Android</option>
                        <option value="iOS">iOS</option>
                    </select>
                    <input type="text" id="search" placeholder="Search reports...">
                </div>
            </div>

            <div class="table-container">
                <table id="reports-table">
                    <thead>
                        <tr>
                            <th>ID</th>
                            <th>Crash Time</th>
                            <th>OS</th>
                            <th>CPU</th>
                            <th>Crash Reason</th>
                            <th>Status</th>
                            <th>Actions</th>
                        </tr>
                    </thead>
                    <tbody>
                        <tr>
                            <td colspan="7" class="loading">Loading reports...</td>
                        </tr>
                    </tbody>
                </table>
            </div>

            <div class="pagination">
                <button id="prev-page" disabled>Previous</button>
                <span id="page-info">Page 1 of 1</span>
                <button id="next-page" disabled>Next</button>
            </div>
        </main>
    </div>

    <script src="/static/js/app.js"></script>
    <script>
        document.addEventListener('DOMContentLoaded', function() {
            initReportsPage();
        });
    </script>
</body>
</html>`

// reportDetailHTML is the individual report detail page
const reportDetailHTML = `<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Crash Report #{{.ReportID}} - Breakpad</title>
    <link rel="stylesheet" href="/static/css/style.css">
</head>
<body>
    <div class="container">
        <header>
            <h1>🔧 Breakpad Crash Reporter</h1>
            <nav>
                <a href="/">Dashboard</a>
                <a href="/reports">Reports</a>
                <a href="/api/health">Health</a>
            </nav>
        </header>

        <main>
            <div class="page-header">
                <h2>Crash Report #{{.ReportID}}</h2>
                <div class="actions">
                    <button id="reprocess-btn" class="btn btn-primary">Reprocess</button>
                    <button id="download-btn" class="btn btn-secondary">Download</button>
                    <button id="delete-btn" class="btn btn-danger">Delete</button>
                </div>
            </div>

            <div id="report-detail">
                <div class="loading">Loading report details...</div>
            </div>
        </main>
    </div>

    <script src="/static/js/app.js"></script>
    <script>
        document.addEventListener('DOMContentLoaded', function() {
            initReportDetail({{.ReportID}});
        });
    </script>
</body>
</html>`