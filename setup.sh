#!/bin/bash
# ============================================================
#  Intel Ultra 9 - Ubuntu 24.04 Full Setup Script
#  Reformmed Machine Setup
#  Usage: sudo bash setup.sh
# ============================================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log()    { echo -e "${GREEN}[INFO]${NC} $1"; }
warn()   { echo -e "${YELLOW}[WARN]${NC} $1"; }
section(){ echo -e "\n${BLUE}========== $1 ==========${NC}\n"; }
error()  { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }

if [ "$EUID" -ne 0 ]; then
  error "Please run as root: sudo bash setup.sh"
fi

REAL_USER=${SUDO_USER:-$USER}
REAL_HOME=$(eval echo "~$REAL_USER")

# ============================================================
section "1. SYSTEM UPDATE & BASE PACKAGES"
# ============================================================
apt update && apt upgrade -y

apt install -y \
  build-essential git curl wget unzip zip \
  cmake clang gdb valgrind \
  python3 python3-pip python3-venv python3-dev \
  nodejs npm default-jdk \
  libssl-dev libffi-dev libreadline-dev zlib1g-dev \
  libbz2-dev libsqlite3-dev libncurses-dev libgdbm-dev \
  liblzma-dev tk-dev uuid-dev pkg-config \
  wget gpg ca-certificates gnupg lsb-release \
  libncursesw5-dev libgdbm-compat-dev

log "Base packages installed."

# ============================================================
section "2. PYTHON 3.10.0 (from source)"
# ============================================================
PYTHON_VERSION="3.10.0"
PYTHON_TAR="Python-${PYTHON_VERSION}.tgz"
PYTHON_URL="https://www.python.org/ftp/python/${PYTHON_VERSION}/${PYTHON_TAR}"
PYTHON_SRC="/tmp/Python-${PYTHON_VERSION}"

if ! python3.10 --version 2>/dev/null | grep -q "3.10.0"; then
  log "Downloading Python ${PYTHON_VERSION}..."
  wget -q "$PYTHON_URL" -O "/tmp/$PYTHON_TAR"

  log "Extracting Python ${PYTHON_VERSION}..."
  tar -xzf "/tmp/$PYTHON_TAR" -C /tmp

  log "Building Python ${PYTHON_VERSION} from source (this takes 5-10 mins)..."
  cd "$PYTHON_SRC"
  ./configure --enable-optimizations --with-ensurepip=install
  make -j$(nproc)
  make altinstall   # altinstall keeps system python3 safe

  log "Python ${PYTHON_VERSION} installed!"
  python3.10 --version

  # Update pip for 3.10
  python3.10 -m pip install --upgrade pip
  cd ~
  rm -rf /tmp/Python-${PYTHON_VERSION} /tmp/$PYTHON_TAR
else
  log "Python 3.10.0 already installed — skipping."
fi

# ============================================================
section "3. GOOGLE CHROME"
# ============================================================
if ! command -v google-chrome &>/dev/null; then
  wget -q https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb -O /tmp/chrome.deb
  apt install -y /tmp/chrome.deb
  rm /tmp/chrome.deb
  log "Google Chrome installed."
else
  log "Google Chrome already installed — skipping."
fi

# ============================================================
section "4. SSH SERVER"
# ============================================================
apt install -y openssh-server
systemctl enable ssh
systemctl start ssh
log "SSH server enabled and started."

# ============================================================
section "5. VS CODE"
# ============================================================
if ! command -v code &>/dev/null; then
  wget -qO- https://packages.microsoft.com/keys/microsoft.asc | \
    gpg --dearmor > /etc/apt/keyrings/packages.microsoft.gpg

  echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/packages.microsoft.gpg] \
https://packages.microsoft.com/repos/code stable main" \
    > /etc/apt/sources.list.d/vscode.list

  apt update
  apt install -y code
  log "VS Code installed."
else
  log "VS Code already installed — skipping."
fi

# ============================================================
section "6. PYCHARM COMMUNITY"
# ============================================================
if ! snap list pycharm-community &>/dev/null 2>&1; then
  snap install pycharm-community --classic
  log "PyCharm Community installed."
else
  log "PyCharm already installed — skipping."
fi

# ============================================================
section "7. ANYDESK"
# ============================================================
if ! command -v anydesk &>/dev/null; then
  wget -qO - https://keys.anydesk.com/repos/DEB-GPG-KEY | \
    gpg --dearmor -o /etc/apt/keyrings/anydesk.gpg

  echo "deb [signed-by=/etc/apt/keyrings/anydesk.gpg] http://deb.anydesk.com/ all main" \
    > /etc/apt/sources.list.d/anydesk.list

  apt update
  apt install -y anydesk
  systemctl enable anydesk
  systemctl start anydesk
  log "AnyDesk installed and started."
else
  log "AnyDesk already installed — skipping."
fi

# ============================================================
section "8. DISABLE WAYLAND — ENABLE X11"
# ============================================================
GDMCONF_PATH="/etc/gdm3/custom.conf"
if grep -q "#WaylandEnable=false" "$GDMCONF_PATH" 2>/dev/null; then
  sed -i 's/#WaylandEnable=false/WaylandEnable=false/' "$GDMCONF_PATH"
  log "Wayland disabled in GDM config."
elif ! grep -q "WaylandEnable=false" "$GDMCONF_PATH" 2>/dev/null; then
  echo "WaylandEnable=false" >> "$GDMCONF_PATH"
  log "WaylandEnable=false added to GDM config."
else
  log "Wayland already disabled — skipping."
fi

# ============================================================
section "9. DOCKER"
# ============================================================
if ! command -v docker &>/dev/null; then
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg | \
    gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  chmod a+r /etc/apt/keyrings/docker.gpg

  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
    > /etc/apt/sources.list.d/docker.list

  apt update
  apt install -y docker-ce docker-ce-cli containerd.io \
                 docker-buildx-plugin docker-compose-plugin

  systemctl start docker
  systemctl enable docker
  usermod -aG docker "$REAL_USER"
  log "Docker installed. User '$REAL_USER' added to docker group."
else
  log "Docker already installed — skipping."
fi

# ============================================================
section "10. NODE.JS (v20)"
# ============================================================
NODE_VER=$(node -v 2>/dev/null | grep -oP '\d+' | head -1 || echo 0)
if [ "$NODE_VER" -lt 20 ]; then
  curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
  apt install -y nodejs
  log "Node.js $(node -v) installed."
else
  log "Node.js $(node -v) already installed — skipping."
fi

# ============================================================
section "11. PM2 (Process Manager)"
# ============================================================
if ! command -v pm2 &>/dev/null; then
  npm install -g pm2
  log "PM2 installed."
else
  log "PM2 already installed — skipping."
fi

# ============================================================
section "12. INTEL GPU DRIVERS"
# ============================================================
if ! dpkg -l | grep -q intel-level-zero-gpu; then
  wget -qO - https://repositories.intel.com/gpu/intel-graphics.key | \
    gpg --dearmor --output /usr/share/keyrings/intel-graphics.gpg

  echo "deb [arch=amd64 signed-by=/usr/share/keyrings/intel-graphics.gpg] \
https://repositories.intel.com/gpu/ubuntu noble client" \
    > /etc/apt/sources.list.d/intel-gpu.list

  apt update
  apt install -y \
    intel-opencl-icd \
    intel-level-zero-gpu \
    level-zero \
    intel-media-va-driver-non-free \
    libmfx1 libmfxgen1 libvpl2
  log "Intel GPU drivers installed."
else
  log "Intel GPU drivers already installed — skipping."
fi

# ============================================================
section "13. INTEL NPU DRIVERS (v1.28.0)"
# ============================================================
NPU_VER="1.28.0.20251218-20347000698"
NPU_DIR="$REAL_HOME/Downloads"
NPU_TAR="linux-npu-driver-v1.28.0.20251218-20347000698-ubuntu2404.tar.gz"
NPU_URL="https://github.com/intel/linux-npu-driver/releases/download/v1.28.0/$NPU_TAR"

mkdir -p "$NPU_DIR"

if ! dpkg -l | grep -q intel-level-zero-npu; then
  log "Downloading Intel NPU driver..."
  wget -q "$NPU_URL" -O "$NPU_DIR/$NPU_TAR"
  tar -xzf "$NPU_DIR/$NPU_TAR" -C "$NPU_DIR"

  dpkg -i "$NPU_DIR/intel-fw-npu_${NPU_VER}_ubuntu24.04_amd64.deb"              || true
  dpkg -i "$NPU_DIR/intel-level-zero-npu_${NPU_VER}_ubuntu24.04_amd64.deb"      || true
  dpkg -i "$NPU_DIR/intel-driver-compiler-npu_${NPU_VER}_ubuntu24.04_amd64.deb" || true
  apt-get install -f -y
  log "Intel NPU drivers installed."
else
  log "Intel NPU drivers already installed — skipping."
fi

# ============================================================
section "14. USER PERMISSIONS (render group)"
# ============================================================
usermod -a -G render "$REAL_USER"
log "User '$REAL_USER' added to render group."

# ============================================================
section "15. PYTHON 3.10 VIRTUAL ENV + OPENVINO"
# ============================================================
PROJ_DIR="$REAL_HOME/PycharmProjects/PythonProject"
mkdir -p "$PROJ_DIR"

sudo -u "$REAL_USER" bash <<EOF
cd "$PROJ_DIR"

if [ ! -d ".venv" ]; then
  python3.10 -m venv .venv
  echo "Virtual environment created with Python 3.10."
fi

source .venv/bin/activate
pip install --upgrade pip -q
pip install openvino openvino-dev -q
echo "OpenVINO installed in venv."
EOF

cat > "$PROJ_DIR/test_openvino.py" <<'PYEOF'
from openvino import Core

def detect_openvino_devices():
    core = Core()
    print("\n OpenVINO Device Detection")
    print("=" * 40)
    devices = core.available_devices
    if not devices:
        print(" No OpenVINO-compatible devices found.")
        return
    print(f"Detected {len(devices)} device(s):\n")
    for device in devices:
        print(f"Device ID : {device}")
        try:
            print(f"   Name      : {core.get_property(device, 'FULL_DEVICE_NAME')}")
        except Exception:
            print("   Name      : (Not available)")
        try:
            print(f"   Type      : {core.get_property(device, 'DEVICE_TYPE')}")
        except Exception:
            print("   Type      : (Not available)")
        print("-" * 40)

if __name__ == "__main__":
    detect_openvino_devices()
PYEOF

chown -R "$REAL_USER:$REAL_USER" "$PROJ_DIR"
log "OpenVINO test script saved at $PROJ_DIR/test_openvino.py"

# ============================================================
section "16. QDRANT (via Docker)"
# ============================================================
if docker ps -a --format '{{.Names}}' 2>/dev/null | grep -q '^qdrant$'; then
  log "Qdrant container already exists — starting it."
  docker start qdrant
else
  docker run -d \
    --name qdrant \
    --restart unless-stopped \
    -p 6333:6333 \
    -p 6334:6334 \
    qdrant/qdrant
  log "Qdrant container created and started."
fi

# ============================================================
section "17. INTEL GPU TOOLS & HTOP"
# ============================================================
apt install -y intel-gpu-tools htop
log "intel-gpu-tools and htop installed."

# ============================================================
section "18. NPUTOP"
# ============================================================
if ! command -v nputop &>/dev/null; then
  log "Installing Rust (required for nputop)..."
  sudo -u "$REAL_USER" bash <<'RUSTEOF'
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
source "$HOME/.cargo/env"
git clone https://github.com/ZoLArk173/nputop.git /tmp/nputop_build
cd /tmp/nputop_build
cargo install --path .
RUSTEOF
  log "nputop installed."
else
  log "nputop already installed — skipping."
fi

# ============================================================
section "19. DISABLE GNOME ANIMATIONS"
# ============================================================
sudo -u "$REAL_USER" gsettings set org.gnome.desktop.interface enable-animations false 2>/dev/null || \
  warn "Could not disable GNOME animations (may need a desktop session)."

# ============================================================
section "20. NVTOP (GPU Monitor)"
# ============================================================
if ! command -v nvtop &>/dev/null; then
  apt install -y nvtop
  log "nvtop installed."
else
  log "nvtop already installed — skipping."
fi

# ============================================================
echo ""
echo -e "${GREEN}╔══════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║   SETUP COMPLETE — Intel Ultra 9 Ready!      ║${NC}"
echo -e "${GREEN}╠══════════════════════════════════════════════╣${NC}"
echo -e "${GREEN}║  ✅ System packages & build tools            ║${NC}"
echo -e "${GREEN}║  ✅ Python 3.10.0 (from source)              ║${NC}"
echo -e "${GREEN}║  ✅ Google Chrome                            ║${NC}"
echo -e "${GREEN}║  ✅ SSH Server                               ║${NC}"
echo -e "${GREEN}║  ✅ VS Code                                  ║${NC}"
echo -e "${GREEN}║  ✅ PyCharm Community                        ║${NC}"
echo -e "${GREEN}║  ✅ AnyDesk                                  ║${NC}"
echo -e "${GREEN}║  ✅ X11 (Wayland disabled)                   ║${NC}"
echo -e "${GREEN}║  ✅ Docker + Compose                         ║${NC}"
echo -e "${GREEN}║  ✅ Node.js v20 + PM2                        ║${NC}"
echo -e "${GREEN}║  ✅ Intel GPU Drivers                        ║${NC}"
echo -e "${GREEN}║  ✅ Intel NPU Drivers v1.28.0                ║${NC}"
echo -e "${GREEN}║  ✅ OpenVINO (CPU + GPU + NPU)               ║${NC}"
echo -e "${GREEN}║  ✅ Qdrant (Docker container)                ║${NC}"
echo -e "${GREEN}║  ✅ Intel GPU Tools                          ║${NC}"
echo -e "${GREEN}║  ✅ htop                                     ║${NC}"
echo -e "${GREEN}║  ✅ nputop                                   ║${NC}"
echo -e "${GREEN}║  ✅ nvtop                                    ║${NC}"
echo -e "${GREEN}╠══════════════════════════════════════════════╣${NC}"
echo -e "${YELLOW}║  ⚠  REBOOT REQUIRED for:                    ║${NC}"
echo -e "${YELLOW}║     • render group (GPU/NPU access)          ║${NC}"
echo -e "${YELLOW}║     • docker group                           ║${NC}"
echo -e "${YELLOW}║     • X11 (Wayland disabled)                 ║${NC}"
echo -e "${GREEN}╠══════════════════════════════════════════════╣${NC}"
echo -e "${GREEN}║  Verify Python 3.10:                         ║${NC}"
echo -e "${GREEN}║  python3.10 --version                        ║${NC}"
echo -e "${GREEN}║                                              ║${NC}"
echo -e "${GREEN}║  After reboot, test OpenVINO:                ║${NC}"
echo -e "${GREEN}║  cd ~/PycharmProjects/PythonProject          ║${NC}"
echo -e "${GREEN}║  source .venv/bin/activate                   ║${NC}"
echo -e "${GREEN}║  python test_openvino.py                     ║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════════════╝${NC}"
echo ""

read -p "Reboot now? (recommended) [y/N]: " REBOOT
if [[ "$REBOOT" =~ ^[Yy]$ ]]; then
  reboot
fi