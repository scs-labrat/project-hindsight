# Project Hindsight: Historical OT Breach Digital Twins

## Vision

**Project Hindsight** is an open-source initiative dedicated to preserving the lessons of the past to secure the future of industrial control systems (ICS) and operational technology (OT). By creating high-fidelity, interactive digital twins of historical OT security breaches, we provide a safe, hands-on lab environment for security professionals, engineers, and researchers to:

*   **Explore** the vulnerabilities that led to real-world incidents.
*   **Analyze** the tactics, techniques, and procedures (TTPs) of attackers.
*   **Practice** detection, response, and forensic methodologies.

We believe that the most effective way to prevent future catastrophes is to deeply understand the failures of the past.

---

## The Simulation Collection

This project will grow to include a series of digital twins. Each simulation is a self-contained environment recreating a specific historical event.

### 1. The Maroochy Shire Sewage Spill (2000)
*   **Focus:** Insider Threat, Wireless/RF Attack, Lack of Authentication.
*   **Description:** Recreates the two-month-long attack campaign by a disgruntled contractor who used stolen software and a radio to spill over a million liters of raw sewage into the community of Maroochy Shire, Australia.
*   **Status:** ✅ **Available Now**

### 2. The German Steel Mill Attack (2014)
*   **Focus:** Spear Phishing, IT-to-OT Network Traversal, Physical Damage.
*   **Description:** A planned simulation of the attack where adversaries gained access to a German steel mill's office network and pivoted into the production network, causing massive, uncontrolled damage to a blast furnace.
*   **Status:** 📅 **Planned**

### 3. The Stuxnet Worm (2010)
*   **Focus:** Advanced Persistent Threat (APT), Removable Media Vector, PLC Rootkit.
*   **Description:** A future goal to simulate the behavior of the Stuxnet worm, which physically destroyed Iranian nuclear centrifuges by subtly manipulating their Programmable Logic Controllers (PLCs).
*   **Status:** 📅 **Planned**

---

## Core Design Philosophy

Every digital twin in this project adheres to the following principles:

*   **Historical Accuracy:** We meticulously research each incident to model the system components, network architecture, and specific vulnerabilities as accurately as possible based on public documentation.
*   **Interactive Learning:** Each simulation includes separate, interactive interfaces for the defender (e.g., a SCADA HMI) and the attacker (e.g., an attack console), allowing users to experience the event from both perspectives.
*   **Key Vulnerability Focus:** We highlight the core security failures that enabled the breach, such as a lack of encryption, poor authentication, or unsecure network segmentation.
*   **Safe, Isolated Environment:** All simulations are containerized using Docker, ensuring they run in a completely isolated environment that cannot impact the host machine or any external networks.

---

## Featured Simulation: The Maroochy Shire (2000) Incident

This repository contains the complete source code and setup script for the first simulation in the series.

### Educational Components
*   **🎛️ SCADA Central Control (Port 8080):** Real-time monitoring of all 142 stations, event logging, and an authentic 2000-era interface.
*   **🏴‍☠️ Attacker Console (Port 8888):** A Vitek Boden simulation interface to plan and execute radio-based attacks.
*   **📻 Radio Monitor (Port 8090):** A passive listener to intercept and analyze all (unencrypted) radio traffic.

### How to Run the Maroochy Shire Simulation

#### Prerequisites
*   [Docker](https://www.docker.com/get-started)
*   [Docker Compose](https://docs.docker.com/compose/install/)

#### Installation & Launch
1.  Ensure you have saved the `setup.sh` script provided previously.
2.  Make the script executable:
    ```bash
    chmod +x setup.sh
    ```
3.  Run the script to create the `maroochy-digital-twin` project directory:
    ```bash
    ./setup.sh
    ```
4.  Navigate into the project directory:
    ```bash
    cd maroochy-digital-twin
    ```5.  Launch the simulation environment:
    ```bash
    ./start.sh
    ```
6.  Wait 60-90 seconds, then access the interfaces in your browser:
    *   **SCADA Control:** `http://localhost:8080`
    *   **Attacker Console:** `http://localhost:8888`
    *   **Radio Monitor:** `http://localhost:8090`

### Stopping the Simulation
From the `maroochy-digital-twin` directory, run:
```bash
docker-compose down -v
```

## Project-Wide Learning Objectives

Across all simulations, the goals are to empower:
*   **Security Professionals** to understand OT attack methodologies, practice incident response, and learn insider threat patterns.
*   **Engineers & Operators** to recognize critical vulnerabilities, understand the importance of authentication, and practice emergency procedures.
*   **Students & Researchers** to study landmark cybersecurity incidents, understand SCADA/OT architectures, and analyze real-world case studies.

## Contributing

**Project Hindsight** is a community-driven effort. We welcome contributions of all kinds:
*   **Suggest New Breaches:** Have an idea for the next digital twin? Open an issue and share the public research.
*   **Report Issues:** Find a bug or inaccuracy in a simulation? Let us know.
*   **Improve Documentation:** Help us make our guides and explanations clearer.
*   **Develop a Simulation:** If you have the skills and interest, help us build the next digital twin in the collection.

## Disclaimer

This project and its simulations are for **educational and research purposes only**. They recreate historical events that caused real-world harm. They should be used responsibly in controlled lab environments to promote learning and improve the security of modern industrial systems.