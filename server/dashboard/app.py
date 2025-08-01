#!/usr/bin/env python3
"""
Breakpad crash reporting dashboard
Web interface for viewing and analyzing crash reports
"""

from flask import Flask, render_template, request, jsonify, send_file
import psycopg2
import psycopg2.extras
import os
from datetime import datetime, timedelta
import json

app = Flask(__name__)

# Database configuration
DATABASE_URL = os.getenv('DATABASE_URL', 'postgresql://breakpad:breakpad_pass@localhost:5432/breakpad_db')

def get_db_connection():
    """Get database connection"""
    return psycopg2.connect(DATABASE_URL, cursor_factory=psycopg2.extras.DictCursor)

@app.route('/')
def dashboard():
    """Main dashboard page"""
    conn = get_db_connection()
    cursor = conn.cursor()
    
    # Get crash statistics
    cursor.execute("""
        SELECT 
            COUNT(*) as total_crashes,
            COUNT(DISTINCT DATE(crash_time)) as days_with_crashes,
            MAX(crash_time) as latest_crash
        FROM crash_reports 
        WHERE crash_time >= NOW() - INTERVAL '30 days'
    """)
    stats = cursor.fetchone()
    
    # Get recent crashes
    cursor.execute("""
        SELECT id, minidump_file, crash_time, os_name, cpu_arch, crash_reason
        FROM crash_reports 
        ORDER BY crash_time DESC 
        LIMIT 10
    """)
    recent_crashes = cursor.fetchall()
    
    # Get crash count by day (last 7 days)
    cursor.execute("""
        SELECT 
            DATE(crash_time) as crash_date,
            COUNT(*) as crash_count
        FROM crash_reports 
        WHERE crash_time >= NOW() - INTERVAL '7 days'
        GROUP BY DATE(crash_time)
        ORDER BY crash_date
    """)
    daily_crashes = cursor.fetchall()
    
    # Get top crash reasons
    cursor.execute("""
        SELECT 
            crash_reason,
            COUNT(*) as count
        FROM crash_reports 
        WHERE crash_time >= NOW() - INTERVAL '30 days'
        GROUP BY crash_reason
        ORDER BY count DESC
        LIMIT 10
    """)
    top_crashes = cursor.fetchall()
    
    cursor.close()
    conn.close()
    
    return render_template('dashboard.html', 
                         stats=stats, 
                         recent_crashes=recent_crashes,
                         daily_crashes=daily_crashes,
                         top_crashes=top_crashes)

@app.route('/crash/<int:crash_id>')
def view_crash(crash_id):
    """View detailed crash report"""
    conn = get_db_connection()
    cursor = conn.cursor()
    
    cursor.execute("""
        SELECT * FROM crash_reports WHERE id = %s
    """, (crash_id,))
    crash = cursor.fetchone()
    
    cursor.close()
    conn.close()
    
    if not crash:
        return "Crash not found", 404
    
    return render_template('crash_detail.html', crash=crash)

@app.route('/api/crashes')
def api_crashes():
    """API endpoint for crash data"""
    page = request.args.get('page', 1, type=int)
    per_page = request.args.get('per_page', 20, type=int)
    
    conn = get_db_connection()
    cursor = conn.cursor()
    
    offset = (page - 1) * per_page
    
    cursor.execute("""
        SELECT id, minidump_file, crash_time, os_name, cpu_arch, crash_reason
        FROM crash_reports 
        ORDER BY crash_time DESC 
        LIMIT %s OFFSET %s
    """, (per_page, offset))
    crashes = cursor.fetchall()
    
    cursor.execute("SELECT COUNT(*) FROM crash_reports")
    total = cursor.fetchone()[0]
    
    cursor.close()
    conn.close()
    
    return jsonify({
        'crashes': [dict(crash) for crash in crashes],
        'total': total,
        'page': page,
        'per_page': per_page,
        'has_next': total > page * per_page
    })

@app.route('/upload', methods=['POST'])
def upload_crash():
    """Endpoint for receiving crash reports from mobile apps"""
    if 'upload_file_minidump' not in request.files:
        return jsonify({'error': 'No minidump file'}), 400
    
    file = request.files['upload_file_minidump']
    if file.filename == '':
        return jsonify({'error': 'No file selected'}), 400
    
    if file and file.filename.endswith('.dmp'):
        # Save to crashes directory where the processor will pick it up
        crashes_dir = '/app/crashes'
        os.makedirs(crashes_dir, exist_ok=True)
        
        timestamp = datetime.now().strftime('%Y%m%d_%H%M%S')
        filename = f"{timestamp}_{file.filename}"
        filepath = os.path.join(crashes_dir, filename)
        
        file.save(filepath)
        
        return jsonify({'message': 'Crash report uploaded successfully', 'filename': filename})
    
    return jsonify({'error': 'Invalid file type'}), 400

@app.route('/upload-symbol', methods=['POST'])
def upload_symbol():
    """Endpoint for receiving symbol files"""
    if 'symbol_file' not in request.files:
        return jsonify({'error': 'No symbol file'}), 400
    
    file = request.files['symbol_file']
    if file.filename == '':
        return jsonify({'error': 'No file selected'}), 400
    
    if file and file.filename.endswith('.sym'):
        # Parse MODULE line to determine storage path
        content = file.read().decode('utf-8')
        file.seek(0)  # Reset file pointer
        
        lines = content.split('\n')
        module_line = None
        for line in lines:
            if line.startswith('MODULE '):
                module_line = line
                break
        
        if not module_line:
            return jsonify({'error': 'Invalid symbol file - no MODULE line found'}), 400
        
        # MODULE os cpu debug_id module_name
        parts = module_line.split()
        if len(parts) < 5:
            return jsonify({'error': 'Invalid MODULE line format'}), 400
        
        debug_id = parts[3]
        module_name = parts[4]
        
        # Create symbol directory structure
        symbol_dir = f"/app/symbols/{module_name}/{debug_id}"
        os.makedirs(symbol_dir, exist_ok=True)
        
        symbol_path = os.path.join(symbol_dir, f"{module_name}.sym")
        file.save(symbol_path)
        
        return jsonify({'message': 'Symbol file uploaded successfully', 'path': symbol_path})
    
    return jsonify({'error': 'Invalid file type'}), 400

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000, debug=True)