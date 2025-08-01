#!/usr/bin/env python3
"""
Breakpad crash processor service
Processes incoming minidump files and generates stack traces
"""

import os
import sys
import time
import json
import subprocess
import logging
from pathlib import Path
from datetime import datetime
from watchdog.observers import Observer
from watchdog.events import FileSystemEventHandler
import psycopg2
import redis

# Configure logging
logging.basicConfig(level=logging.INFO, format='%(asctime)s - %(levelname)s - %(message)s')
logger = logging.getLogger(__name__)

class MinidumpProcessor:
    def __init__(self):
        self.crashes_dir = Path("/app/crashes")
        self.symbols_dir = Path("/app/symbols")
        self.processed_dir = Path("/app/processed")
        
        # Create directories if they don't exist
        self.crashes_dir.mkdir(exist_ok=True)
        self.symbols_dir.mkdir(exist_ok=True)
        self.processed_dir.mkdir(exist_ok=True)
        
        # Database connection
        self.db_url = os.getenv('DATABASE_URL', 'postgresql://breakpad:breakpad_pass@localhost:5432/breakpad_db')
        
        # Redis connection for job queuing
        redis_url = os.getenv('REDIS_URL', 'redis://localhost:6379/0')
        self.redis_client = redis.from_url(redis_url)

    def connect_db(self):
        """Connect to PostgreSQL database"""
        try:
            return psycopg2.connect(self.db_url)
        except psycopg2.Error as e:
            logger.error(f"Database connection failed: {e}")
            return None

    def process_minidump(self, minidump_path):
        """Process a single minidump file"""
        logger.info(f"Processing minidump: {minidump_path}")
        
        try:
            # Run minidump_stackwalk
            result = subprocess.run([
                'minidump_stackwalk',
                str(minidump_path),
                str(self.symbols_dir)
            ], capture_output=True, text=True, timeout=300)
            
            if result.returncode != 0:
                logger.error(f"minidump_stackwalk failed for {minidump_path}: {result.stderr}")
                return None
            
            # Save processed output
            timestamp = datetime.now().isoformat()
            output_file = self.processed_dir / f"{minidump_path.stem}_{timestamp}.txt"
            
            with open(output_file, 'w') as f:
                f.write(result.stdout)
            
            # Store in database
            self.store_crash_report(minidump_path, output_file, result.stdout)
            
            logger.info(f"Successfully processed {minidump_path}")
            return output_file
            
        except subprocess.TimeoutExpired:
            logger.error(f"Timeout processing {minidump_path}")
        except Exception as e:
            logger.error(f"Error processing {minidump_path}: {e}")
        
        return None

    def store_crash_report(self, minidump_path, processed_path, stack_trace):
        """Store crash report information in database"""
        conn = self.connect_db()
        if not conn:
            return
        
        try:
            cursor = conn.cursor()
            
            # Extract basic information from stack trace
            crash_info = self.parse_stack_trace(stack_trace)
            
            cursor.execute("""
                INSERT INTO crash_reports (
                    minidump_file, processed_file, crash_time, 
                    os_name, cpu_arch, crash_reason, crash_address,
                    stack_trace
                ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s)
            """, (
                str(minidump_path.name),
                str(processed_path.name),
                datetime.now(),
                crash_info.get('os', 'Unknown'),
                crash_info.get('cpu', 'Unknown'),
                crash_info.get('crash_reason', 'Unknown'),
                crash_info.get('crash_address', '0x0'),
                stack_trace
            ))
            
            conn.commit()
            logger.info("Crash report stored in database")
            
        except psycopg2.Error as e:
            logger.error(f"Database error: {e}")
            conn.rollback()
        finally:
            cursor.close()
            conn.close()

    def parse_stack_trace(self, stack_trace):
        """Parse basic information from stack trace"""
        info = {}
        lines = stack_trace.split('\n')
        
        for line in lines:
            if line.startswith('Operating system:'):
                info['os'] = line.split(':', 1)[1].strip()
            elif line.startswith('CPU:'):
                info['cpu'] = line.split(':', 1)[1].strip()
            elif line.startswith('Crash reason:'):
                info['crash_reason'] = line.split(':', 1)[1].strip()
            elif line.startswith('Crash address:'):
                info['crash_address'] = line.split(':', 1)[1].strip()
        
        return info

class CrashHandler(FileSystemEventHandler):
    def __init__(self, processor):
        self.processor = processor

    def on_created(self, event):
        if event.is_file and event.src_path.endswith('.dmp'):
            # Add some delay to ensure file is fully written
            time.sleep(1)
            self.processor.process_minidump(Path(event.src_path))

def main():
    logger.info("Starting Breakpad crash processor service")
    
    processor = MinidumpProcessor()
    
    # Process any existing minidump files
    for minidump_file in processor.crashes_dir.glob("*.dmp"):
        processor.process_minidump(minidump_file)
    
    # Set up file system watcher
    event_handler = CrashHandler(processor)
    observer = Observer()
    observer.schedule(event_handler, str(processor.crashes_dir), recursive=False)
    observer.start()
    
    logger.info(f"Watching for minidump files in {processor.crashes_dir}")
    
    try:
        while True:
            time.sleep(10)
    except KeyboardInterrupt:
        observer.stop()
        logger.info("Shutting down crash processor service")
    
    observer.join()

if __name__ == "__main__":
    main()