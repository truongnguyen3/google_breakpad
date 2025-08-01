package web

// cssContent contains the embedded CSS
const cssContent = `
/* Reset and base styles */
* {
    margin: 0;
    padding: 0;
    box-sizing: border-box;
}

body {
    font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', 'Roboto', sans-serif;
    line-height: 1.6;
    color: #333;
    background: #f5f5f5;
}

.container {
    max-width: 1200px;
    margin: 0 auto;
    padding: 0 20px;
}

/* Header */
header {
    background: #2c3e50;
    color: white;
    padding: 1rem 0;
    margin-bottom: 2rem;
    box-shadow: 0 2px 4px rgba(0,0,0,0.1);
}

header h1 {
    margin-bottom: 0.5rem;
    font-size: 1.8rem;
}

nav {
    display: flex;
    gap: 1rem;
}

nav a {
    color: #ecf0f1;
    text-decoration: none;
    padding: 0.5rem 1rem;
    border-radius: 4px;
    transition: background-color 0.3s;
}

nav a:hover, nav a.active {
    background: #34495e;
}

/* Dashboard stats */
.stats-grid {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
    gap: 1rem;
    margin-bottom: 2rem;
}

.stat-card {
    background: white;
    padding: 1.5rem;
    border-radius: 8px;
    box-shadow: 0 2px 4px rgba(0,0,0,0.1);
    text-align: center;
}

.stat-card h3 {
    color: #7f8c8d;
    font-size: 0.9rem;
    margin-bottom: 0.5rem;
    text-transform: uppercase;
    letter-spacing: 0.5px;
}

.stat-number {
    font-size: 2rem;
    font-weight: bold;
    color: #2c3e50;
}

/* Charts */
.charts-grid {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(400px, 1fr));
    gap: 2rem;
    margin-bottom: 2rem;
}

.chart-container {
    background: white;
    padding: 1.5rem;
    border-radius: 8px;
    box-shadow: 0 2px 4px rgba(0,0,0,0.1);
}

.chart-container h3 {
    margin-bottom: 1rem;
    color: #2c3e50;
}

/* Tables */
.table-container {
    background: white;
    border-radius: 8px;
    overflow: hidden;
    box-shadow: 0 2px 4px rgba(0,0,0,0.1);
    margin-bottom: 1rem;
}

table {
    width: 100%;
    border-collapse: collapse;
}

th, td {
    padding: 1rem;
    text-align: left;
    border-bottom: 1px solid #ecf0f1;
}

th {
    background: #34495e;
    color: white;
    font-weight: 600;
    text-transform: uppercase;
    font-size: 0.85rem;
    letter-spacing: 0.5px;
}

tr:hover {
    background: #f8f9fa;
}

.loading {
    text-align: center;
    padding: 2rem;
    color: #7f8c8d;
}

/* Status badges */
.status {
    padding: 0.25rem 0.5rem;
    border-radius: 12px;
    font-size: 0.75rem;
    font-weight: 600;
    text-transform: uppercase;
}

.status.pending {
    background: #f39c12;
    color: white;
}

.status.processing {
    background: #3498db;
    color: white;
}

.status.completed {
    background: #27ae60;
    color: white;
}

.status.failed {
    background: #e74c3c;
    color: white;
}

/* Buttons */
.btn {
    padding: 0.5rem 1rem;
    border: none;
    border-radius: 4px;
    cursor: pointer;
    font-size: 0.9rem;
    text-decoration: none;
    display: inline-block;
    transition: all 0.3s;
}

.btn-primary {
    background: #3498db;
    color: white;
}

.btn-primary:hover {
    background: #2980b9;
}

.btn-secondary {
    background: #95a5a6;
    color: white;
}

.btn-secondary:hover {
    background: #7f8c8d;
}

.btn-danger {
    background: #e74c3c;
    color: white;
}

.btn-danger:hover {
    background: #c0392b;
}

/* Page header */
.page-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    margin-bottom: 2rem;
}

.page-header h2 {
    color: #2c3e50;
}

.actions {
    display: flex;
    gap: 0.5rem;
}

/* Filters */
.filters {
    display: flex;
    gap: 1rem;
    align-items: center;
}

.filters select,
.filters input {
    padding: 0.5rem;
    border: 1px solid #bdc3c7;
    border-radius: 4px;
    font-size: 0.9rem;
}

/* Pagination */
.pagination {
    display: flex;
    justify-content: center;
    align-items: center;
    gap: 1rem;
    margin-top: 2rem;
}

.pagination button {
    padding: 0.5rem 1rem;
    border: 1px solid #bdc3c7;
    background: white;
    border-radius: 4px;
    cursor: pointer;
}

.pagination button:disabled {
    opacity: 0.5;
    cursor: not-allowed;
}

.pagination button:hover:not(:disabled) {
    background: #ecf0f1;
}

/* Recent crashes section */
.recent-crashes {
    background: white;
    padding: 1.5rem;
    border-radius: 8px;
    box-shadow: 0 2px 4px rgba(0,0,0,0.1);
}

.recent-crashes h3 {
    margin-bottom: 1rem;
    color: #2c3e50;
}

/* Report detail */
#report-detail {
    background: white;
    padding: 2rem;
    border-radius: 8px;
    box-shadow: 0 2px 4px rgba(0,0,0,0.1);
}

.detail-section {
    margin-bottom: 2rem;
}

.detail-section h3 {
    color: #2c3e50;
    margin-bottom: 1rem;
    border-bottom: 2px solid #ecf0f1;
    padding-bottom: 0.5rem;
}

.detail-grid {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
    gap: 1rem;
    margin-bottom: 1rem;
}

.detail-item {
    display: flex;
    flex-direction: column;
}

.detail-label {
    font-weight: 600;
    color: #7f8c8d;
    font-size: 0.9rem;
    margin-bottom: 0.25rem;
}

.detail-value {
    color: #2c3e50;
}

.stack-trace {
    background: #2c3e50;
    color: #ecf0f1;
    padding: 1rem;
    border-radius: 4px;
    font-family: 'Monaco', 'Menlo', 'Ubuntu Mono', monospace;
    font-size: 0.9rem;
    line-height: 1.4;
    overflow-x: auto;
    white-space: pre-wrap;
}

/* Responsive design */
@media (max-width: 768px) {
    .page-header {
        flex-direction: column;
        align-items: flex-start;
        gap: 1rem;
    }

    .filters {
        flex-direction: column;
        align-items: flex-start;
        width: 100%;
    }

    .filters select,
    .filters input {
        width: 100%;
    }

    .stats-grid {
        grid-template-columns: repeat(auto-fit, minmax(150px, 1fr));
    }

    .charts-grid {
        grid-template-columns: 1fr;
    }

    table {
        font-size: 0.9rem;
    }

    th, td {
        padding: 0.75rem 0.5rem;
    }
}
`

// jsContent contains the embedded JavaScript
const jsContent = `
// API base URL
const API_BASE = '/api';

// Utility functions
function formatDate(dateString) {
    const date = new Date(dateString);
    return date.toLocaleString();
}

function formatNumber(num) {
    return new Intl.NumberFormat().format(num);
}

function showLoading(element) {
    element.innerHTML = '<div class="loading">Loading...</div>';
}

function showError(element, message) {
    element.innerHTML = '<div class="error">Error: ' + message + '</div>';
}

// Dashboard functions
async function loadDashboardStats() {
    try {
        const response = await fetch(API_BASE + '/stats');
        if (!response.ok) throw new Error('Failed to load stats');
        
        const stats = await response.json();
        
        document.getElementById('total-crashes').textContent = formatNumber(stats.total_crashes);
        document.getElementById('crashes-today').textContent = formatNumber(stats.crashes_today);
        document.getElementById('crashes-week').textContent = formatNumber(stats.crashes_this_week);
        document.getElementById('crashes-month').textContent = formatNumber(stats.crashes_this_month);
        
        // Update charts
        updateCrashReasonsChart(stats.top_crash_reasons);
        updateOSBreakdownChart(stats.os_breakdown);
        updateRecentCrashesTable(stats.recent_crashes);
        
    } catch (error) {
        console.error('Error loading dashboard stats:', error);
    }
}

function updateCrashReasonsChart(data) {
    const ctx = document.getElementById('crash-reasons-chart');
    if (!ctx) return;
    
    new Chart(ctx, {
        type: 'bar',
        data: {
            labels: data.map(item => item.reason || 'Unknown'),
            datasets: [{
                label: 'Crashes',
                data: data.map(item => item.count),
                backgroundColor: '#3498db',
                borderColor: '#2980b9',
                borderWidth: 1
            }]
        },
        options: {
            responsive: true,
            plugins: {
                legend: {
                    display: false
                }
            },
            scales: {
                y: {
                    beginAtZero: true
                }
            }
        }
    });
}

function updateOSBreakdownChart(data) {
    const ctx = document.getElementById('os-breakdown-chart');
    if (!ctx) return;
    
    const colors = ['#e74c3c', '#3498db', '#2ecc71', '#f39c12', '#9b59b6'];
    
    new Chart(ctx, {
        type: 'doughnut',
        data: {
            labels: data.map(item => item.os_name || 'Unknown'),
            datasets: [{
                data: data.map(item => item.count),
                backgroundColor: colors.slice(0, data.length),
                borderWidth: 2,
                borderColor: '#fff'
            }]
        },
        options: {
            responsive: true,
            plugins: {
                legend: {
                    position: 'bottom'
                }
            }
        }
    });
}

function updateRecentCrashesTable(crashes) {
    const tbody = document.querySelector('#recent-crashes-table tbody');
    if (!tbody) return;
    
    if (!crashes || crashes.length === 0) {
        tbody.innerHTML = '<tr><td colspan="6" class="loading">No recent crashes</td></tr>';
        return;
    }
    
    tbody.innerHTML = crashes.map(crash => `
        <tr>
            <td><a href="/report/${crash.id}">#${crash.id}</a></td>
            <td>${formatDate(crash.crash_time)}</td>
            <td>${crash.os_name || '-'}</td>
            <td>${crash.crash_reason || '-'}</td>
            <td><span class="status ${crash.processing_status}">${crash.processing_status}</span></td>
            <td>
                <a href="/report/${crash.id}" class="btn btn-primary">View</a>
            </td>
        </tr>
    `).join('');
}

// Reports page functions
let currentPage = 1;
let currentFilter = '';

async function loadReports(page = 1, osFilter = '') {
    try {
        const params = new URLSearchParams({
            page: page.toString(),
            page_size: '20'
        });
        
        if (osFilter) {
            params.append('os', osFilter);
        }
        
        const response = await fetch(API_BASE + '/reports?' + params);
        if (!response.ok) throw new Error('Failed to load reports');
        
        const data = await response.json();
        updateReportsTable(data.reports);
        updatePagination(data.page, data.total_pages);
        
        currentPage = page;
        currentFilter = osFilter;
        
    } catch (error) {
        console.error('Error loading reports:', error);
        const tbody = document.querySelector('#reports-table tbody');
        if (tbody) {
            showError(tbody, 'Failed to load reports');
        }
    }
}

function updateReportsTable(reports) {
    const tbody = document.querySelector('#reports-table tbody');
    if (!tbody) return;
    
    if (!reports || reports.length === 0) {
        tbody.innerHTML = '<tr><td colspan="7" class="loading">No reports found</td></tr>';
        return;
    }
    
    tbody.innerHTML = reports.map(report => `
        <tr>
            <td><a href="/report/${report.id}">#${report.id}</a></td>
            <td>${formatDate(report.crash_time)}</td>
            <td>${report.os_name || '-'}</td>
            <td>${report.cpu_arch || '-'}</td>
            <td>${report.crash_reason || '-'}</td>
            <td><span class="status ${report.processing_status}">${report.processing_status}</span></td>
            <td>
                <a href="/report/${report.id}" class="btn btn-primary">View</a>
                <button onclick="reprocessReport(${report.id})" class="btn btn-secondary">Reprocess</button>
            </td>
        </tr>
    `).join('');
}

function updatePagination(page, totalPages) {
    const pageInfo = document.getElementById('page-info');
    const prevBtn = document.getElementById('prev-page');
    const nextBtn = document.getElementById('next-page');
    
    if (pageInfo) pageInfo.textContent = 'Page ' + page + ' of ' + totalPages;
    if (prevBtn) prevBtn.disabled = page <= 1;
    if (nextBtn) nextBtn.disabled = page >= totalPages;
}

async function reprocessReport(reportId) {
    try {
        const response = await fetch(API_BASE + '/reports/' + reportId + '/reprocess', {
            method: 'POST'
        });
        
        if (!response.ok) throw new Error('Failed to reprocess report');
        
        alert('Report reprocessing started');
        loadReports(currentPage, currentFilter);
        
    } catch (error) {
        console.error('Error reprocessing report:', error);
        alert('Failed to reprocess report');
    }
}

// Report detail functions
async function loadReportDetail(reportId) {
    try {
        const response = await fetch(API_BASE + '/reports/' + reportId);
        if (!response.ok) throw new Error('Failed to load report');
        
        const report = await response.json();
        displayReportDetail(report);
        
    } catch (error) {
        console.error('Error loading report detail:', error);
        const container = document.getElementById('report-detail');
        if (container) {
            showError(container, 'Failed to load report details');
        }
    }
}

function displayReportDetail(report) {
    const container = document.getElementById('report-detail');
    if (!container) return;
    
    container.innerHTML = `
        <div class="detail-section">
            <h3>Basic Information</h3>
            <div class="detail-grid">
                <div class="detail-item">
                    <div class="detail-label">Report ID</div>
                    <div class="detail-value">#${report.id}</div>
                </div>
                <div class="detail-item">
                    <div class="detail-label">Crash Time</div>
                    <div class="detail-value">${formatDate(report.crash_time)}</div>
                </div>
                <div class="detail-item">
                    <div class="detail-label">Processing Status</div>
                    <div class="detail-value"><span class="status ${report.processing_status}">${report.processing_status}</span></div>
                </div>
                <div class="detail-item">
                    <div class="detail-label">Minidump File</div>
                    <div class="detail-value">${report.minidump_file}</div>
                </div>
            </div>
        </div>
        
        <div class="detail-section">
            <h3>System Information</h3>
            <div class="detail-grid">
                <div class="detail-item">
                    <div class="detail-label">Operating System</div>
                    <div class="detail-value">${report.os_name || 'Unknown'}</div>
                </div>
                <div class="detail-item">
                    <div class="detail-label">CPU Architecture</div>
                    <div class="detail-value">${report.cpu_arch || 'Unknown'}</div>
                </div>
                <div class="detail-item">
                    <div class="detail-label">Crash Reason</div>
                    <div class="detail-value">${report.crash_reason || 'Unknown'}</div>
                </div>
                <div class="detail-item">
                    <div class="detail-label">Crash Address</div>
                    <div class="detail-value">${report.crash_address || 'Unknown'}</div>
                </div>
            </div>
        </div>
        
        ${report.stack_trace ? `
        <div class="detail-section">
            <h3>Stack Trace</h3>
            <div class="stack-trace">${report.stack_trace}</div>
        </div>
        ` : ''}
        
        ${report.metadata ? `
        <div class="detail-section">
            <h3>Metadata</h3>
            <pre class="stack-trace">${JSON.stringify(JSON.parse(report.metadata), null, 2)}</pre>
        </div>
        ` : ''}
    `;
}

// Page initialization functions
function initDashboard() {
    loadDashboardStats();
    // Refresh every 30 seconds
    setInterval(loadDashboardStats, 30000);
}

function initReportsPage() {
    loadReports();
    
    // Set up event listeners
    const osFilter = document.getElementById('os-filter');
    if (osFilter) {
        osFilter.addEventListener('change', (e) => {
            loadReports(1, e.target.value);
        });
    }
    
    const prevBtn = document.getElementById('prev-page');
    if (prevBtn) {
        prevBtn.addEventListener('click', () => {
            if (currentPage > 1) {
                loadReports(currentPage - 1, currentFilter);
            }
        });
    }
    
    const nextBtn = document.getElementById('next-page');
    if (nextBtn) {
        nextBtn.addEventListener('click', () => {
            loadReports(currentPage + 1, currentFilter);
        });
    }
}

function initReportDetail(reportId) {
    loadReportDetail(reportId);
    
    // Set up event listeners
    const reprocessBtn = document.getElementById('reprocess-btn');
    if (reprocessBtn) {
        reprocessBtn.addEventListener('click', () => {
            reprocessReport(reportId);
        });
    }
    
    const deleteBtn = document.getElementById('delete-btn');
    if (deleteBtn) {
        deleteBtn.addEventListener('click', () => {
            if (confirm('Are you sure you want to delete this report?')) {
                deleteReport(reportId);
            }
        });
    }
}

async function deleteReport(reportId) {
    try {
        const response = await fetch(API_BASE + '/reports/' + reportId, {
            method: 'DELETE'
        });
        
        if (!response.ok) throw new Error('Failed to delete report');
        
        alert('Report deleted successfully');
        window.location.href = '/reports';
        
    } catch (error) {
        console.error('Error deleting report:', error);
        alert('Failed to delete report');
    }
}
`