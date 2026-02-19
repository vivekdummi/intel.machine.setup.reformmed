\# Intel Ultra 9 — Ubuntu 24.04 Machine Setup (Reformmed)



One-command setup for a fresh Ubuntu 24.04 install on Intel Core Ultra 9.



\## What Gets Installed



| Component | Details |

|---|---|

| System packages | build-essential, git, cmake, clang, python3, nodejs, JDK, etc. |

| Google Chrome | Latest stable |

| SSH Server | Auto-enabled on boot |

| VS Code | Microsoft repo |

| PyCharm Community | via Snap |

| AnyDesk | Remote desktop |

| X11 | Wayland disabled in GDM |

| Docker + Compose | Latest CE |

| Node.js v20 + PM2 | Process manager included |

| Intel GPU Drivers | opencl-icd, level-zero-gpu |

| Intel NPU Drivers | v1.28.0 (Intel AI Boost) |

| OpenVINO | CPU + GPU + NPU support |

| Qdrant | Vector DB via Docker |

| nvtop | GPU monitor |



\## Usage



\### Fresh Ubuntu 24.04 machine — run these 3 commands:



```bash

sudo apt install -y git

git clone https://github.com/vivekdummi/intel.machine.setup.reformmed.git

cd intel.machine.setup.reformmed

sudo bash setup.sh

```



> \\\*\\\*Reboot when prompted\\\*\\\* — required for GPU/NPU access and X11 to activate.



---



\## After Reboot — Verify OpenVINO



```bash

cd ~/PycharmProjects/PythonProject

source .venv/bin/activate

python test\\\_openvino.py

```



Expected output:

```

\&nbsp;OpenVINO Device Detection

========================================

Detected 3 device(s):



Device ID : CPU

\&nbsp;  Name      : Intel(R) Core(TM) Ultra 9 285K

\&nbsp;  Type      : Type.INTEGRATED

----------------------------------------

Device ID : GPU

\&nbsp;  Name      : Intel(R) Graphics \\\[0x7d67] (iGPU)

\&nbsp;  Type      : Type.INTEGRATED

----------------------------------------

Device ID : NPU

\&nbsp;  Name      : Intel(R) AI Boost

\&nbsp;  Type      : Type.INTEGRATED

----------------------------------------

```



\## Quick Reference (after setup)



```bash

\\# Activate Python venv

source ~/PycharmProjects/PythonProject/.venv/bin/activate



\\# Check OpenVINO devices

python -c "from openvino import Core; print(Core().available\\\_devices)"



\\# Start Qdrant

docker start qdrant



\\# GPU monitor

nvtop



\\# Check NPU

ls -la /dev/accel0

groups | grep render

```



---



\*\*System:\*\* Ubuntu 24.04 LTS | \*\*CPU:\*\* Intel Core Ultra 9 285K | \*\*NPU Driver:\*\* v1.28.0



