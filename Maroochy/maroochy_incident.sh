#!/bin/bash

# Maroochy Shire Digital Twin - Fully Corrected and Integrated Setup Script
# This script creates a complete, working simulation of the 2000 sewage control system incident.

set -e

PROJECT_NAME="maroochy-digital-twin"
BASE_DIR="$(pwd)/$PROJECT_NAME"

echo "=========================================="
echo "Maroochy Shire Digital Twin Setup"
echo "=========================================="
echo "Creating a complete, functional simulation of the 2000 ICS incident."
echo ""

# Create project directory structure
echo "[*] Creating directory structure in ./$PROJECT_NAME..."
mkdir -p "$BASE_DIR"/{scada-central,rtu-simulator,attacker-setup,radio-simulator}
mkdir -p "$BASE_DIR"/scada-central/templates
mkdir -p "$BASE_DIR"/scada-central/database
mkdir -p "$BASE_DIR"/rtu-simulator/station_data
mkdir -p "$BASE_DIR"/attacker-setup/{stolen_software,logs,templates}
mkdir -p "$BASE_DIR"/radio-simulator/logs

# --- Main Docker Compose File ---
echo "[*] Creating main docker-compose.yml..."
cat > "$BASE_DIR/docker-compose.yml" << 'EOF'
version: '3.8'

services:
  # Central SCADA Control System
  scada-central:
    build: ./scada-central
    container_name: scada-central
    ports:
      - "8080:8080"  # Web interface
    networks:
      control_network:
        ipv4_address: 10.1.1.10
    volumes:
      - ./scada-central/database:/app/database
      - scada_logs:/var/log/scada
    environment:
      - RADIO_SIM_HOST=radio-comms
    restart: unless-stopped

  # Radio Communication Simulator (Passive Listener)
  radio-simulator:
    build: ./radio-simulator
    container_name: radio-comms
    ports:
      - "8090:8090"  # Radio traffic monitor UI
    networks:
      radio_network:
        ipv4_address: 192.168.200.1
    volumes:
      - ./radio-simulator/logs:/app/logs
    restart: unless-stopped

  # Pumping Station RTU Simulators (3 Regional Clusters)
  rtu-cluster-1:
    build: ./rtu-simulator
    container_name: rtu-cluster-northeast
    networks:
      radio_network:
        ipv4_address: 192.168.200.10
    environment:
      - SCADA_HOST=scada-central
      - RADIO_SIM_HOST=radio-comms
      - STATION_START_ID=1
      - STATION_COUNT=50
      - REGION=northeast
    volumes:
      - ./rtu-simulator/station_data:/app/station_data
    restart: unless-stopped

  rtu-cluster-2:
    build: ./rtu-simulator
    container_name: rtu-cluster-southeast
    networks:
      radio_network:
        ipv4_address: 192.168.200.20
    environment:
      - SCADA_HOST=scada-central
      - RADIO_SIM_HOST=radio-comms
      - STATION_START_ID=51
      - STATION_COUNT=46
      - REGION=southeast
    volumes:
      - ./rtu-simulator/station_data:/app/station_data
    restart: unless-stopped

  rtu-cluster-3:
    build: ./rtu-simulator
    container_name: rtu-cluster-west
    networks:
      radio_network:
        ipv4_address: 192.168.200.30
    environment:
      - SCADA_HOST=scada-central
      - RADIO_SIM_HOST=radio-comms
      - STATION_START_ID=97
      - STATION_COUNT=46
      - REGION=west
    volumes:
      - ./rtu-simulator/station_data:/app/station_data
    restart: unless-stopped

  # Attacker Simulation Environment (Vitek Boden's setup)
  attacker-laptop:
    build: ./attacker-setup
    container_name: boden-laptop
    ports:
      - "8888:8888"  # Attacker interface
    networks:
      radio_network:
        ipv4_address: 192.168.200.100
    environment:
      - RADIO_SIM_HOST=radio-comms
    volumes:
      - ./attacker-setup/stolen_software:/app/hunter_watertech
      - ./attacker-setup/logs:/app/attack_logs
    restart: unless-stopped

networks:
  # Internal network for SCADA system
  control_network:
    driver: bridge
    ipam:
      driver: default
      config:
        - subnet: 10.1.1.0/24

  # Insecure radio network where attacks occur
  radio_network:
    driver: bridge
    ipam:
      driver: default
      config:
        - subnet: 192.168.200.0/24

volumes:
  scada_logs:
EOF

# --- SCADA Central System ---
echo "[*] Creating SCADA Central System files..."
cat > "$BASE_DIR/scada-central/Dockerfile" << 'EOF'
FROM python:3.9-slim
WORKDIR /app
RUN pip install flask requests
COPY . /app
RUN mkdir -p /app/database /var/log/scada
EXPOSE 8080
CMD ["python", "scada_central.py"]
EOF

cat > "$BASE_DIR/scada-central/scada_central.py" << 'EOF'
import logging
import os
import sqlite3
from datetime import datetime
from flask import Flask, jsonify, render_template, request
from threading import Thread

logging.basicConfig(level=logging.INFO, format='%(asctime)s - SCADA - %(levelname)s - %(message)s')
logger = logging.getLogger(__name__)
app = Flask(__name__)

DB_PATH = '/app/database/maroochy.db'

def init_database():
    os.makedirs(os.path.dirname(DB_PATH), exist_ok=True)
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    cursor.execute('''
        CREATE TABLE IF NOT EXISTS stations (
            station_id INTEGER PRIMARY KEY, name TEXT, region TEXT, status TEXT,
            sewage_level REAL, pump_status TEXT, pump_mode TEXT, alarm_status TEXT,
            last_update TIMESTAMP
        )
    ''')
    cursor.execute('''
        CREATE TABLE IF NOT EXISTS events (
            id INTEGER PRIMARY KEY AUTOINCREMENT, timestamp TIMESTAMP, event_type TEXT,
            station_id INTEGER, description TEXT, severity TEXT, acknowledged BOOLEAN DEFAULT FALSE
        )
    ''')
    conn.commit()
    conn.close()

def init_stations():
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    cursor.execute("SELECT COUNT(*) FROM stations")
    if cursor.fetchone()[0] == 0:
        logger.info("Initializing 142 pumping stations in the database...")
        regions = [
            {"name": "Northeast", "start": 1, "count": 50},
            {"name": "Southeast", "start": 51, "count": 46},
            {"name": "West", "start": 97, "count": 46}
        ]
        for region in regions:
            for i in range(region["count"]):
                station_id = region["start"] + i
                station_name = f"PS-{station_id:03d}-{region['name']}"
                cursor.execute('''
                    INSERT INTO stations (station_id, name, region, status, sewage_level, pump_status, pump_mode, alarm_status, last_update)
                    VALUES (?, ?, ?, 'OFFLINE', 0, 'OFF', 'AUTO', 'NORMAL', ?)
                ''', (station_id, station_name, region['name'], datetime.now()))
        conn.commit()
    conn.close()

@app.route('/')
def dashboard():
    return render_template('scada_dashboard.html')

@app.route('/api/stations')
def get_stations():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    cursor = conn.cursor()
    cursor.execute("SELECT * FROM stations ORDER BY station_id")
    stations = [dict(row) for row in cursor.fetchall()]
    conn.close()
    return jsonify(stations)

@app.route('/api/station/<int:station_id>')
def get_station(station_id):
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    cursor = conn.cursor()
    cursor.execute("SELECT * FROM stations WHERE station_id = ?", (station_id,))
    station = dict(cursor.fetchone())
    conn.close()
    return jsonify(station)

@app.route('/api/events')
def get_events():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    cursor = conn.cursor()
    cursor.execute("SELECT * FROM events ORDER BY timestamp DESC LIMIT 100")
    events = [dict(row) for row in cursor.fetchall()]
    conn.close()
    return jsonify(events)

@app.route('/api/station_update', methods=['POST'])
def station_update():
    data = request.json
    station_id = data.get('station_id')
    
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    
    # Update station status
    cursor.execute('''
        UPDATE stations 
        SET status = 'ONLINE', sewage_level = ?, pump_status = ?, pump_mode = ?, alarm_status = ?, last_update = ?
        WHERE station_id = ?
    ''', (
        data['sewage_level'], 'ON' if data['pump_running'] else 'OFF', data['pump_mode'],
        data['alarm_status'], datetime.now(), station_id
    ))
    
    # Check for new alarms
    if data['alarm_status'] != 'NORMAL':
        cursor.execute('''
            INSERT INTO events (timestamp, event_type, station_id, description, severity)
            SELECT ?, ?, ?, ?, ?
            WHERE NOT EXISTS (SELECT 1 FROM events WHERE station_id = ? AND event_type = ? AND resolved = FALSE)
        ''', (datetime.now(), data['alarm_status'], station_id, f"Alarm at {data['name']}: {data['alarm_status']}", 'CRITICAL', station_id, data['alarm_status']))

    conn.commit()
    conn.close()
    
    logger.info(f"Received status update from Station {station_id}")
    return jsonify({"status": "success"})

if __name__ == '__main__':
    init_database()
    init_stations()
    logger.info("Starting Maroochy Shire SCADA Central System")
    app.run(host='0.0.0.0', port=8080)
EOF

cat > "$BASE_DIR/scada-central/templates/scada_dashboard.html" << 'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Maroochy Shire SCADA - Central Control</title>
    <style>
        body { font-family: 'Courier New', monospace; background: #001122; color: #00ff00; }
        .header { text-align: center; border-bottom: 2px solid #00ff00; padding: 10px; }
        .grid-container { display: grid; grid-template-columns: 2fr 1fr; gap: 20px; padding: 20px; }
        .main-panel, .side-panel { display: flex; flex-direction: column; gap: 20px; }
        .card { background: #002244; border: 1px solid #00ff00; padding: 15px; border-radius: 5px; }
        .station-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(180px, 1fr)); gap: 10px; max-height: 60vh; overflow-y: auto; }
        .station { background: #003366; padding: 10px; border-radius: 3px; font-size: 12px; }
        .station.ONLINE { border-left: 5px solid #00ff00; }
        .station.OFFLINE { border-left: 5px solid #555555; background: #222; color: #888; }
        .station .alarm { color: #ff6666; font-weight: bold; animation: pulse 1s infinite; }
        @keyframes pulse { 0%, 100% { opacity: 1; } 50% { opacity: 0.7; } }
        #events-log { max-height: 40vh; overflow-y: auto; font-size: 12px; }
        .event { padding: 3px; border-bottom: 1px solid #004466; }
        .event.CRITICAL { color: #ff6666; font-weight: bold; }
    </style>
</head>
<body>
    <div class="header">
        <h1>MAROOCHY SHIRE SEWAGE CONTROL SYSTEM</h1>
        <p>System Status: <span id="online-stations">--</span> / 142 Stations Online</p>
    </div>
    <div class="grid-container">
        <div class="main-panel">
            <div class="card">
                <h3>Pumping Stations Overview</h3>
                <div class="station-grid" id="station-grid"></div>
            </div>
        </div>
        <div class="side-panel">
            <div class="card">
                <h3>System Security</h3>
                <p>Authentication: <span class="alarm">DISABLED</span></p>
                <p>Radio Encryption: <span class="alarm">DISABLED</span></p>
                <p>Threat Level: <span id="threat-level">LOW</span></p>
            </div>
            <div class="card">
                <h3>Event Log</h3>
                <div id="events-log"></div>
            </div>
        </div>
    </div>
    <script>
        async function fetchData() {
            try {
                const [stationsRes, eventsRes] = await Promise.all([fetch('/api/stations'), fetch('/api/events')]);
                const stations = await stationsRes.json();
                const events = await eventsRes.json();
                updateUI(stations, events);
            } catch (error) {
                console.error('Data fetch error:', error);
            }
        }
        function updateUI(stations, events) {
            const stationGrid = document.getElementById('station-grid');
            stationGrid.innerHTML = '';
            let onlineCount = 0;
            stations.forEach(s => {
                if (s.status === 'ONLINE') onlineCount++;
                const isAlarm = s.alarm_status !== 'NORMAL';
                stationGrid.innerHTML += `
                    <div class="station ${s.status}">
                        <strong>${s.name}</strong><br>
                        Level: ${s.sewage_level}% ${s.pump_status === 'ON' ? 'Pump ON' : 'Pump OFF'}<br>
                        <span class="${isAlarm ? 'alarm' : ''}">Status: ${isAlarm ? s.alarm_status : 'NORMAL'}</span>
                    </div>`;
            });
            document.getElementById('online-stations').textContent = onlineCount;
            const eventLog = document.getElementById('events-log');
            eventLog.innerHTML = '';
            events.slice(0, 20).forEach(e => {
                eventLog.innerHTML += `<div class="event ${e.severity}"><strong>${new Date(e.timestamp).toLocaleTimeString()}</strong> - ${e.description}</div>`;
            });
        }
        setInterval(fetchData, 2000);
        fetchData();
    </script>
</body>
</html>
EOF

# --- RTU Simulator ---
echo "[*] Creating RTU Simulator files..."
cat > "$BASE_DIR/rtu-simulator/Dockerfile" << 'EOF'
FROM python:3.9-slim
WORKDIR /app
RUN pip install requests
COPY . /app
RUN mkdir -p /app/station_data
EXPOSE 9001
CMD ["python", "rtu_simulator.py"]
EOF

cat > "$BASE_DIR/rtu-simulator/rtu_simulator.py" << 'EOF'
import asyncio
import json
import time
import random
import socket
import logging
from datetime import datetime
from threading import Thread
import os
import requests

logging.basicConfig(level=logging.INFO, format='%(asctime)s - RTU-%(station_id)s - %(levelname)s - %(message)s')

class PDSCompact500:
    def __init__(self, station_id, region, scada_host, radio_sim_host):
        self.station_id = station_id
        self.name = f"PS-{station_id:03d}-{region}"
        self.region = region
        self.scada_host = scada_host
        self.radio_sim_host = radio_sim_host
        self.logger = logging.getLogger(f"RTU-{station_id}")
        
        self.sewage_level = random.uniform(40.0, 60.0)
        self.pump_running = False
        self.pump_mode = "AUTO"
        self.alarm_status = "NORMAL"
        self.alarm_suppressed = False
        self.running = True

        Thread(target=self.simulate_process, daemon=True).start()
        Thread(target=self.communication_loop, daemon=True).start()

    def simulate_process(self):
        while self.running:
            inflow_rate = 1.0 + random.uniform(-0.5, 0.5)
            self.sewage_level += inflow_rate if not self.pump_running else -5.0
            self.sewage_level = max(0.0, min(100.0, self.sewage_level))

            if self.pump_mode == "AUTO":
                if self.sewage_level > 85.0 and not self.pump_running: self.start_pump("AUTO")
                elif self.sewage_level < 25.0 and self.pump_running: self.stop_pump("AUTO")
            
            self.check_alarms()
            time.sleep(2)

    def check_alarms(self):
        if self.alarm_suppressed:
            self.alarm_status = "NORMAL"
            return
        if self.sewage_level > 95.0: self.alarm_status = "HIGH_LEVEL_ALARM"
        elif self.sewage_level > 90.0: self.alarm_status = "HIGH_LEVEL_WARNING"
        else: self.alarm_status = "NORMAL"
            
    def start_pump(self, reason):
        if not self.pump_running:
            self.pump_running = True
            self.log_event("PUMP_START", f"Pump started: {reason}")

    def stop_pump(self, reason):
        if self.pump_running:
            self.pump_running = False
            self.log_event("PUMP_STOP", f"Pump stopped: {reason}")
    
    def communication_loop(self):
        while self.running:
            self.send_status_update()
            time.sleep(random.uniform(8, 12))

    def send_status_update(self):
        status_data = self.get_status()
        try:
            # Report status to SCADA Central
            requests.post(f"http://{self.scada_host}:8080/api/station_update", json=status_data, timeout=5)
            # Log transmission via Radio Simulator
            self.transmit_to_radio_sim("STATUS_UPDATE", status_data)
        except requests.exceptions.RequestException as e:
            self.logger.error(f"Failed to send status update to SCADA: {e}")

    def transmit_to_radio_sim(self, msg_type, data):
        try:
            with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
                sock.settimeout(2)
                sock.connect((self.radio_sim_host, 9000))
                message = {
                    "type": msg_type, "source": self.name, "frequency": 462.550,
                    "authenticated": False, "encrypted": False, "data": data
                }
                sock.sendall((json.dumps(message) + '\n').encode())
        except Exception as e:
            self.logger.warning(f"Could not transmit to radio sim: {e}")

    def process_remote_command(self, command, source_address):
        self.log_event("REMOTE_COMMAND", f"Command '{command}' from {source_address}")
        
        # This is the primary vulnerability: No authentication!
        if command == "PUMP_START": self.pump_mode = "MANUAL"; self.start_pump("REMOTE")
        elif command == "PUMP_STOP": self.pump_mode = "MANUAL"; self.stop_pump("REMOTE")
        elif command == "SET_AUTO_MODE": self.pump_mode = "AUTO"
        elif command == "DISABLE_ALARMS":
            self.alarm_suppressed = True
            self.log_event("ALARM_SUPPRESSION", "Alarms disabled by remote command")
        elif command == "ENABLE_ALARMS": self.alarm_suppressed = False
        else: self.log_event("UNKNOWN_COMMAND", f"Unknown command: {command}")
            
    def log_event(self, event_type, description):
        self.logger.info(f"{event_type} - {description}")

    def get_status(self):
        return {
            "station_id": self.station_id, "name": self.name, "sewage_level": round(self.sewage_level, 1),
            "pump_running": self.pump_running, "pump_mode": self.pump_mode, "alarm_status": self.alarm_status,
        }

class RTUCluster:
    def __init__(self):
        self.rtus = {}
        self.region = os.environ.get('REGION', 'unknown')
        self.start_id = int(os.environ.get('STATION_START_ID', 1))
        self.count = int(os.environ.get('STATION_COUNT', 1))
        scada_host = os.environ.get('SCADA_HOST')
        radio_sim_host = os.environ.get('RADIO_SIM_HOST')
        
        for i in range(self.count):
            station_id = self.start_id + i
            self.rtus[station_id] = PDSCompact500(station_id, self.region, scada_host, radio_sim_host)
        
        logger = logging.getLogger('RTU-Cluster')
        logger.info(f"Initialized {self.count} RTUs in {self.region} region.")
        Thread(target=self.listen_for_commands, daemon=True).start()

    def listen_for_commands(self):
        logger = logging.getLogger('RTU-Cluster')
        with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
            s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
            s.bind(('0.0.0.0', 9001))
            s.listen()
            logger.info(f"Listening for commands on port 9001")
            while True:
                conn, addr = s.accept()
                with conn:
                    try:
                        data = conn.recv(1024)
                        if data:
                            message = json.loads(data.decode())
                            self.process_cluster_command(message, addr[0])
                    except Exception as e:
                        logger.error(f"Command listener error: {e}")

    def process_cluster_command(self, message, source_ip):
        target = message.get('target_station')
        if target in self.rtus:
            self.rtus[target].process_remote_command(message.get('command'), f"{message.get('source')}_{source_ip}")
            # Log malicious command via Radio Simulator
            self.rtus[target].transmit_to_radio_sim("MALICIOUS_COMMAND_RECV", message)
        else:
            logging.getLogger('RTU-Cluster').warning(f"Command for unknown station: {target}")

def main():
    cluster = RTUCluster()
    while True: time.sleep(3600)

if __name__ == '__main__':
    main()
EOF

# --- Attacker Setup ---
echo "[*] Creating Attacker Simulation files..."
cat > "$BASE_DIR/attacker-setup/Dockerfile" << 'EOF'
FROM python:3.9-slim
WORKDIR /app
RUN pip install flask requests
COPY . /app
RUN mkdir -p /app/hunter_watertech /app/attack_logs
EXPOSE 8888
CMD ["python", "attacker_boden.py"]
EOF

cat > "$BASE_DIR/attacker-setup/attacker_boden.py" << 'EOF'
import json
import time
import socket
import random
import logging
from datetime import datetime
from flask import Flask, render_template, jsonify, request
import os

logging.basicConfig(level=logging.INFO, format='%(asctime)s - ATTACKER - %(levelname)s - %(message)s')
logger = logging.getLogger(__name__)
app = Flask(__name__)

class VitekBodenAttacker:
    def __init__(self, radio_sim_host):
        self.radio_sim_host = radio_sim_host
        self.attack_methods = ["pump_disable_overflow", "alarm_suppress_only", "system_reset_disrupt"]
        self.attack_logs = []
        logger.info("Vitek Boden attacker simulation initialized.")

    def execute_attack(self, target_station, method):
        logger.info(f"Executing attack '{method}' on station {target_station}")
        commands = []
        if method == "pump_disable_overflow":
            commands = ["DISABLE_ALARMS", "PUMP_STOP"]
        elif method == "alarm_suppress_only":
            commands = ["DISABLE_ALARMS"]
        elif method == "system_reset_disrupt":
            commands = ["SYSTEM_RESET", "PUMP_STOP"]
        
        success = True
        for command in commands:
            if not self.send_malicious_command(target_station, command):
                success = False
        
        log_entry = {
            "timestamp": datetime.now().isoformat(), "target": target_station,
            "method": method, "commands": commands, "status": "SUCCESS" if success else "FAILED"
        }
        self.attack_logs.append(log_entry)
        return log_entry

    def send_malicious_command(self, target_station, command):
        message = {
            "source": f"MOBILE_ATTACKER_{random.randint(100, 999)}",
            "target_station": target_station, "command": command,
            "authenticated": False, "legitimate": False,
        }
        
        # Determine target cluster IP based on station ID
        if 1 <= target_station <= 50: target_ip = '192.168.200.10'
        elif 51 <= target_station <= 96: target_ip = '192.168.200.20'
        else: target_ip = '192.168.200.30'
        
        try:
            with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
                sock.settimeout(5)
                sock.connect((target_ip, 9001))
                sock.sendall(json.dumps(message).encode())
            logger.warning(f"MALICIOUS COMMAND SENT: {command} to Station {target_station}")
            self.notify_radio_monitor(message)
            return True
        except Exception as e:
            logger.error(f"Failed to send malicious command to {target_ip}: {e}")
            return False

    def notify_radio_monitor(self, message):
        try:
            with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as sock:
                sock.settimeout(2)
                sock.connect((self.radio_sim_host, 9000))
                monitor_message = {
                    "type": "INTERCEPTED_ATTACK", "source": message['source'],
                    "frequency": 462.575, "encrypted": False, "data": message
                }
                sock.sendall((json.dumps(monitor_message) + '\n').encode())
        except Exception as e:
            logger.warning(f"Could not notify radio sim: {e}")

attacker = VitekBodenAttacker(os.environ.get('RADIO_SIM_HOST'))

@app.route('/')
def attacker_console():
    return render_template('attacker_console.html')

@app.route('/api/execute_attack', methods=['POST'])
def api_execute_attack():
    data = request.json
    target = int(data.get('target_station'))
    method = data.get('method')
    log = attacker.execute_attack(target, method)
    return jsonify(log)

@app.route('/api/attack_logs')
def get_attack_logs():
    return jsonify(attacker.attack_logs)

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=8888)
EOF

cat > "$BASE_DIR/attacker-setup/templates/attacker_console.html" << 'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Attacker Console - Vitek Boden Simulation</title>
    <style>
        body { font-family: 'Courier New', monospace; background: #1a0000; color: #ff4d4d; }
        .container { max-width: 800px; margin: auto; padding: 20px; }
        .header { text-align: center; border: 2px solid #ff4d4d; padding: 10px; margin-bottom: 20px; }
        .card { background: #330000; border: 1px solid #ff4d4d; margin: 20px 0; padding: 15px; }
        .attack-button { background: #660000; color: #ffcccc; border: 1px solid #ff4d4d; padding: 10px; cursor: pointer; }
        #attack-logs { height: 300px; overflow-y: auto; background: #000; padding: 10px; font-size: 12px; }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>MOBILE ATTACK CONSOLE</h1>
            <p>Vitek Boden - Maroochy Shire 2000</p>
        </div>
        <div class="card">
            <h3>Attack Controls</h3>
            <label>Target Station (1-142): <input type="number" id="target-station" min="1" max="142" value="1"></label>
            <label>Attack Method:
                <select id="attack-method">
                    <option value="pump_disable_overflow">Disable Pumps & Alarms (Overflow)</option>
                    <option value="alarm_suppress_only">Suppress Alarms Only</option>
                    <option value="system_reset_disrupt">Reset & Disrupt Station</option>
                </select>
            </label>
            <button class="attack-button" onclick="executeAttack()">Execute Attack</button>
        </div>
        <div class="card">
            <h3>Attack Logs</h3>
            <div id="attack-logs"></div>
        </div>
    </div>
    <script>
        async function executeAttack() {
            const target = document.getElementById('target-station').value;
            const method = document.getElementById('attack-method').value;
            const response = await fetch('/api/execute_attack', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ target_station: target, method: method })
            });
            const result = await response.json();
            updateLogs();
        }
        async function updateLogs() {
            const response = await fetch('/api/attack_logs');
            const logs = await response.json();
            const logsDiv = document.getElementById('attack-logs');
            logsDiv.innerHTML = logs.reverse().map(log => 
                `<div><strong>${log.timestamp}</strong> - ${log.status} - Target: ${log.target}, Method: ${log.method}</div>`
            ).join('');
        }
        setInterval(updateLogs, 5000);
        updateLogs();
    </script>
</body>
</html>
EOF

# --- Radio Simulator ---
echo "[*] Creating Radio Simulator files..."
cat > "$BASE_DIR/radio-simulator/Dockerfile" << 'EOF'
FROM python:3.9-slim
WORKDIR /app
RUN pip install flask
COPY . /app
RUN mkdir -p /app/logs
EXPOSE 8090 9000
CMD ["python", "radio_simulator.py"]
EOF

cat > "$BASE_DIR/radio-simulator/radio_simulator.py" << 'EOF'
import json
import socket
import logging
from datetime import datetime
from flask import Flask, jsonify, render_template
from threading import Thread, Lock

logging.basicConfig(level=logging.INFO, format='%(asctime)s - RADIO - %(levelname)s - %(message)s')
logger = logging.getLogger(__name__)
app = Flask(__name__)

traffic_log = []
log_lock = Lock()

def radio_listener():
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        s.bind(('0.0.0.0', 9000))
        s.listen()
        logger.info("Radio listener started on port 9000")
        while True:
            conn, addr = s.accept()
            with conn:
                try:
                    data = conn.recv(2048)
                    if data:
                        message = json.loads(data.decode().strip())
                        with log_lock:
                            transmission = {
                                "timestamp": datetime.now().isoformat(),
                                "source_ip": addr[0],
                                "message": message,
                                "suspicious": "ATTACK" in message.get("type", "")
                            }
                            traffic_log.append(transmission)
                            if len(traffic_log) > 200:
                                traffic_log.pop(0)
                except Exception as e:
                    logger.error(f"Radio listener error: {e}")

@app.route('/')
def radio_monitor():
    return render_template('radio_monitor.html')

@app.route('/api/traffic')
def get_traffic():
    with log_lock:
        return jsonify(list(reversed(traffic_log)))

if __name__ == '__main__':
    Thread(target=radio_listener, daemon=True).start()
    app.run(host='0.0.0.0', port=8090)
EOF

cat > "$BASE_DIR/radio-simulator/templates/radio_monitor.html" << 'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Radio Traffic Monitor</title>
    <style>
        body { font-family: monospace; background-color: #111; color: #eee; }
        h1 { text-align: center; color: #ff9900; }
        #traffic-log { height: 80vh; overflow-y: scroll; padding: 10px; border: 1px solid #333; }
        .transmission { padding: 5px; border-bottom: 1px dotted #444; }
        .suspicious { color: #ff4d4d; font-weight: bold; }
    </style>
</head>
<body>
    <h1>Unencrypted Radio Traffic Monitor</h1>
    <div id="traffic-log"></div>
    <script>
        async function fetchTraffic() {
            const response = await fetch('/api/traffic');
            const traffic = await response.json();
            const logDiv = document.getElementById('traffic-log');
            logDiv.innerHTML = traffic.map(t =>
                `<div class="transmission ${t.suspicious ? 'suspicious' : ''}">
                    <strong>${t.timestamp}</strong> [${t.message.source}] -> ${t.message.type}
                    <pre>${JSON.stringify(t.message.data, null, 2)}</pre>
                </div>`
            ).join('');
        }
        setInterval(fetchTraffic, 1500);
        fetchTraffic();
    </script>
</body>
</html>
EOF

# --- Utility Scripts ---
echo "[*] Creating utility scripts (start.sh, README.md)..."
cat > "$BASE_DIR/start.sh" << 'EOF'
#!/bin/bash
echo "Starting Maroochy Shire Digital Twin..."
docker-compose up -d --build

echo ""
echo "Simulation is starting. Please wait ~60 seconds for all services."
echo ""
echo "Access Points:"
echo "--------------------------------------------------------"
echo "=> SCADA Central Control: http://localhost:8080"
echo "=> Attacker Console:      http://localhost:8888"
echo "=> Radio Traffic Monitor: http://localhost:8090"
echo "--------------------------------------------------------"
echo ""
echo "To stop the simulation, run: docker-compose down -v"
EOF
chmod +x "$BASE_DIR/start.sh"

cat > "$BASE_DIR/README.md" << 'EOF'
# Maroochy Shire Digital Twin - 2000 ICS Incident Simulation

This project is a functional, interactive digital twin simulating the 2000 Maroochy Shire sewage control system incident. It is designed for educational and training purposes to demonstrate real-world ICS/OT vulnerabilities.

## How to Run

1.  Ensure you have Docker and Docker Compose installed.
2.  Run the setup script: `./setup.sh` (This only needs to be done once).
3.  Navigate into the created directory: `cd maroochy-digital-twin`
4.  Start the simulation: `./start.sh`
5.  Wait about a minute for all containers to initialize.

## Interactive Components

-   **SCADA Central Control:** [http://localhost:8080](http://localhost:8080)
    -   View the status of all 142 pumping stations in real-time.
    -   Monitor system events and alarms.

-   **Attacker Console:** [http://localhost:8888](http://localhost:8888)
    -   Take on the role of the attacker, Vitek Boden.
    -   Select target stations and attack methods to launch against the system.
    -   Observe the logs of your malicious activities.

-   **Radio Traffic Monitor:** [http://localhost:8090](http://localhost:8090)
    -   Passively listen to the unencrypted radio communications between the RTUs and the attacker.
    -   Suspicious traffic from the attacker is highlighted.

## Key Vulnerabilities Demonstrated

-   **Unencrypted Communications:** View all control system traffic in plain text on the Radio Monitor.
-   **Lack of Authentication:** The Attacker Console can send commands that the RTUs will obey without question.
-   **Insider Threat:** The attacker's knowledge of the system (station addresses, commands) is key to the attack's success.
-   **Remote Alarm Suppression:** One of the attack methods allows the attacker to disable alarms, hiding the manipulation from the SCADA operators.

## Stopping the Simulation

To stop all containers and remove the networks, run:
`docker-compose down -v`
EOF

echo ""
echo "=========================================="
echo "Maroochy Shire Digital Twin Setup Complete!"
echo "=========================================="
echo ""
echo "To start the simulation:"
echo "1. cd $PROJECT_NAME"
echo "2. ./start.sh"
echo ""
echo "Then, open the web interfaces listed in the README file."
echo ""