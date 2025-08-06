
# 🏭 Maroochy Shire Digital Twin - Complete ICS Incident Simulation

This project is a high-fidelity digital twin that recreates the 2000 Maroochy Shire sewage control system incident. It provides a safe, interactive, and educational environment to explore the vulnerabilities, attack vectors, and detection methods associated with one of history's most significant industrial control system (ICS) cyberattacks.

## Synopsis of the Incident

In 2000, a disgruntled former contractor, Vitek Boden, launched a series of cyberattacks against the Maroochy Shire's sewage system in Queensland, Australia. Over two months, he used his insider knowledge to wirelessly hijack the SCADA network, causing the deliberate release of over a million liters of raw sewage into local parks, waterways, and hotel grounds. The incident was a landmark case of a cyberattack causing significant, real-world physical and environmental damage, serving as a critical wake-up call for the security of all operational technology (OT).

## Historical Accuracy

This simulation meticulously recreates the exact environment, vulnerabilities, and attack methods used by Vitek Boden, providing a realistic learning experience.

#### ✅ System Components (As Documented)
*   **142 sewage pumping stations** with emulated **PDS Compact 500 RTUs**.
*   A central **SCADA control system** for monitoring and management.
*   A **3-frequency radio network** (simulated via insecure networking).
*   Emulation of **Hunter Watertech proprietary software** concepts.
*   Insecure, unencrypted communications mimicking the behavior of protocols like **DNP3**.

#### ✅ Attack Methodology
*   A **mobile attacker** console emulating Boden's setup with stolen software knowledge.
*   **Radio-based command injection** over the insecure network.
*   **Alarm suppression** to hide malicious activity from operators.
*   **Pump disabling** and manipulation to cause system failure and overflows.

#### ✅ Key Vulnerabilities
*   **No authentication** on commands sent to RTUs.
*   **Unencrypted radio communications** that are easily intercepted and spoofed.
*   The built-in capability for **remote alarm suppression**.
*   Exploitation of **insider knowledge** regarding system architecture and commands.
*   **No validation** of the command source.

## Educational Components

The digital twin is composed of three interactive web interfaces:

#### 🎛️ SCADA Central Control (Port 8080)
*   **Real-time monitoring** of all 142 pumping stations.
*   **Historical alarm management** and event logging.
*   An authentic **2000-era interface style** for immersive learning.
*   View system status, sewage levels, and pump activity at a glance.

#### 🏴‍☠️ Attacker Console (Port 8888)
*   Step into the role of the attacker with the **Vitek Boden simulation interface**.
*   **Plan and execute** a variety of malicious attacks against the live system.
*   Observe **real-time logs** of your successful and failed attack commands.
*   Experience firsthand how the system's vulnerabilities can be exploited.

#### 📻 Radio Monitor (Port 8090)
*   **Passively intercept all traffic** on the insecure radio network.
*   **Identify suspicious transmissions** from the attacker, highlighted for clarity.
*   See the raw, unencrypted data and commands as they are sent.

## Getting Started

### Prerequisites
*   [Docker](https://www.docker.com/get-started)
*   [Docker Compose](https://docs.docker.com/compose/install/)

### Installation
1.  Save the setup script provided in the previous step as `setup.sh`.
2.  Make the script executable:
    ```bash
    chmod +x setup.sh
    ```
3.  Run the script to create the project directory and all necessary files:
    ```bash
    ./setup.sh
    ```
4.  Navigate into the newly created project directory:
    ```bash
    cd maroochy-digital-twin
    ```

### Launching the Simulation
1.  From inside the `maroochy-digital-twin` directory, run the start script:
    ```bash
    ./start.sh
    ```
2.  Allow 60-90 seconds for all containers to build and initialize.
3.  Access the web interfaces in your browser:
    *   **SCADA Control Room:** `http://localhost:8080`
    *   **Attacker Console:** `http://localhost:8888`
    *   **Radio Monitor:** `http://localhost:8090`

## Learning Scenarios

### 🎯 Attack Scenarios (Using the Attacker Console)
*   **Single Station Attack:** Target a single station (e.g., Station 42) and use the `pump_disable_overflow` method. Observe the sewage level rise and an alarm trigger (or not, if you suppress it) on the SCADA dashboard.
*   **Multi-Station Campaign:** Launch attacks on several stations in different regions to simulate a sustained campaign and stretch the operator's ability to respond.
*   **Disruption Attack:** Use the `system_reset_disrupt` method to cause operational confusion and service disruption, forcing manual intervention.

### 🔍 Detection & Defense Scenarios (Using SCADA & Radio Monitor)
*   **Monitor for Unauthenticated Commands:** Watch the Radio Monitor. Any traffic originating from the attacker is inherently unauthenticated and malicious.
*   **Identify Suspicious Patterns:** Look for commands like `DISABLE_ALARMS` followed by `PUMP_STOP`. This two-step process is a key indicator of the Maroochy attack pattern.
*   **Practice Incident Response:** Use the SCADA dashboard to identify a station that is not responding or has a critical alarm. Use the Radio Monitor to confirm if malicious commands were sent to it. Formulate a response plan.

## Key Learning Objectives

#### For Security Professionals:
*   Understand practical ICS/OT attack methodologies.
*   Learn to recognize insider threat detection patterns.
*   Practice industrial incident response in a safe environment.
*   Analyze attack indicators (IoCs) and attribution techniques.

#### For Engineers & Operators:
*   Recognize critical, real-world system vulnerabilities.
*   Grasp the fundamental importance of authentication and encryption.
*   Learn the principles of secure industrial communication.
*   Practice emergency response procedures in the face of a cyber-physical attack.

#### For Students & Researchers:
*   Study a landmark cybersecurity incident in a hands-on lab.
*   Understand SCADA/RTU architectures and their weaknesses.
*   Analyze a real-world attack case study from both attacker and defender perspectives.

## Stopping the Simulation

To stop all containers and remove the created networks, navigate to the `maroochy-digital-twin` directory and run:
```bash
docker-compose down -v
```

## Disclaimer
This simulation is created for **educational and research purposes only**. It is a recreation of a historical event that caused real environmental damage and posed a public health risk. It should serve as a powerful reminder of the importance of securing our critical infrastructure.