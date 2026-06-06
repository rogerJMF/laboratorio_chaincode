#!/bin/bash
# =============================================================================
#  setup-network.sh
#  Semana 3 — Laboratorio Blockchain Empresarial
#  Hyperledger Fabric 2.5 · Canal supplychannel · Org1 + Org2
#  Jaider Reyes Herazo
# =============================================================================

set -e

# ── COLORES ───────────────────────────────────────────────────────────────────
GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'
BLUE='\033[0;34m'; CYAN='\033[0;36m'; NC='\033[0m'
BOLD='\033[1m'

ok()   { echo -e "${GREEN}✓ $1${NC}"; }
warn() { echo -e "${YELLOW}⚠ $1${NC}"; }
err()  { echo -e "${RED}✗ ERROR: $1${NC}"; exit 1; }
step() { echo -e "\n${BOLD}${BLUE}══════════════════════════════════════════${NC}"; echo -e "${BOLD}${CYAN}  $1${NC}"; echo -e "${BOLD}${BLUE}══════════════════════════════════════════${NC}"; }
info() { echo -e "${CYAN}  → $1${NC}"; }

# ── CONFIGURACIÓN ─────────────────────────────────────────────────────────────
FABRIC_DIR="$HOME/fabric/fabric-samples"
NETWORK_DIR="$FABRIC_DIR/test-network"
CHANNEL_NAME="supplychannel"
CC_NAME="supplycc"
CC_VERSION="1.0"
CC_SRC_PATH="$(cd "$(dirname "$0")" && pwd)/../semana4"

echo ""
echo -e "${BOLD}╔════════════════════════════════════════════╗${NC}"
echo -e "${BOLD}║  Laboratorio Blockchain Empresarial        ║${NC}"
echo -e "${BOLD}║  Semana 3 — test-network + supplychannel   ║${NC}"
echo -e "${BOLD}║  Jaider Reyes Herazo                       ║${NC}"
echo -e "${BOLD}╚════════════════════════════════════════════╝${NC}"
echo ""

# ── PASO 0: VERIFICAR PREREQUISITOS ──────────────────────────────────────────
step "PASO 0 · Verificando prerequisitos"

command -v docker   &>/dev/null || err "Docker no encontrado. Instálalo primero."
command -v go       &>/dev/null || err "Go no encontrado. Instálalo con: brew install go@1.21"
command -v node     &>/dev/null || err "Node.js no encontrado. Instálalo con: brew install node@18"
docker info         &>/dev/null || err "Docker daemon no responde. Abre Docker Desktop."
[ -d "$FABRIC_DIR" ]            || err "fabric-samples no encontrado en $FABRIC_DIR"
[ -f "$FABRIC_DIR/bin/peer" ]   || err "Binarios Fabric no encontrados. Ejecuta el script de instalación de la Semana 2."

ok "Docker: $(docker --version | cut -d' ' -f3 | tr -d ',')"
ok "Go: $(go version | awk '{print $3}')"
ok "Node.js: $(node --version)"
ok "fabric-samples encontrado"
ok "Binario peer encontrado"

# Verificar imágenes Docker
MISSING_IMAGES=0
for img in "fabric-peer:2.5" "fabric-orderer:2.5" "fabric-ca:1.5" "fabric-tools:2.5" "fabric-ccenv:2.5" "fabric-baseos:2.5"; do
    docker images "hyperledger/$img" --format "{{.Repository}}" | grep -q "hyperledger" || {
        warn "Imagen faltante: hyperledger/$img"
        MISSING_IMAGES=1
    }
done
[ "$MISSING_IMAGES" -eq 0 ] && ok "Todas las imágenes Docker de Fabric presentes" || err "Faltan imágenes. Ejecuta primero los docker pull de la Semana 2."

# ── PASO 1: LIMPIAR RED PREVIA ────────────────────────────────────────────────
step "PASO 1 · Limpiando red previa"
cd "$NETWORK_DIR"
./network.sh down 2>/dev/null && ok "Red previa limpiada" || info "No había red previa activa"

# ── PASO 2: LEVANTAR RED CON CA Y COUCHDB ────────────────────────────────────
step "PASO 2 · Levantando red Fabric (Org1 + Org2 + CouchDB)"
info "Org1 = Proveedor (peer0.org1:7051)"
info "Org2 = Distribuidor (peer0.org2:9051)"
info "CouchDB habilitado para rich queries"
echo ""

./network.sh up -ca -s couchdb

echo ""
ok "Red levantada"
info "Contenedores activos:"
docker ps --filter "name=peer0.org1" \
          --filter "name=peer0.org2" \
          --filter "name=orderer" \
          --filter "name=ca_org1" \
          --filter "name=ca_org2" \
          --filter "name=couchdb" \
          --format "  {{.Names}}\t{{.Status}}" | column -t

# ── PASO 3: CREAR CANAL ───────────────────────────────────────────────────────
step "PASO 3 · Creando canal: $CHANNEL_NAME"
./network.sh createChannel -c "$CHANNEL_NAME"
ok "Canal '$CHANNEL_NAME' creado y unido por Org1 y Org2"

# ── PASO 4: EXPORTAR VARIABLES DE ENTORNO ────────────────────────────────────
step "PASO 4 · Configurando variables de entorno"

export PATH="$FABRIC_DIR/bin:$PATH"
export FABRIC_CFG_PATH="$FABRIC_DIR/config/"
export CORE_PEER_TLS_ENABLED=true
export ORDERER_CA="$NETWORK_DIR/organizations/ordererOrganizations/example.com/tlsca/tlsca.example.com-cert.pem"
export PEER1_TLS="$NETWORK_DIR/organizations/peerOrganizations/org1.example.com/tlsca/tlsca.org1.example.com-cert.pem"
export PEER2_TLS="$NETWORK_DIR/organizations/peerOrganizations/org2.example.com/tlsca/tlsca.org2.example.com-cert.pem"

# Variables Org1 (Proveedor)
export CORE_PEER_LOCALMSPID="Org1MSP"
export CORE_PEER_TLS_ROOTCERT_FILE="$PEER1_TLS"
export CORE_PEER_MSPCONFIGPATH="$NETWORK_DIR/organizations/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp"
export CORE_PEER_ADDRESS="localhost:7051"

ok "Variables de entorno configuradas (Org1MSP activo)"
info "Para cambiar a Org2 usa: source set-env-org2.sh"

# Guardar variables en archivos source-able
cat > "$NETWORK_DIR/set-env-org1.sh" << ENVEOF
#!/bin/bash
export PATH="$FABRIC_DIR/bin:\$PATH"
export FABRIC_CFG_PATH="$FABRIC_DIR/config/"
export CORE_PEER_TLS_ENABLED=true
export ORDERER_CA="$NETWORK_DIR/organizations/ordererOrganizations/example.com/tlsca/tlsca.example.com-cert.pem"
export PEER1_TLS="$NETWORK_DIR/organizations/peerOrganizations/org1.example.com/tlsca/tlsca.org1.example.com-cert.pem"
export PEER2_TLS="$NETWORK_DIR/organizations/peerOrganizations/org2.example.com/tlsca/tlsca.org2.example.com-cert.pem"
export CORE_PEER_LOCALMSPID="Org1MSP"
export CORE_PEER_TLS_ROOTCERT_FILE="$PEER1_TLS"
export CORE_PEER_MSPCONFIGPATH="$NETWORK_DIR/organizations/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp"
export CORE_PEER_ADDRESS="localhost:7051"
echo "✓ Ambiente configurado: Org1MSP (Proveedor) — peer0.org1:7051"
ENVEOF

cat > "$NETWORK_DIR/set-env-org2.sh" << ENVEOF
#!/bin/bash
export PATH="$FABRIC_DIR/bin:\$PATH"
export FABRIC_CFG_PATH="$FABRIC_DIR/config/"
export CORE_PEER_TLS_ENABLED=true
export ORDERER_CA="$NETWORK_DIR/organizations/ordererOrganizations/example.com/tlsca/tlsca.example.com-cert.pem"
export PEER1_TLS="$NETWORK_DIR/organizations/peerOrganizations/org1.example.com/tlsca/tlsca.org1.example.com-cert.pem"
export PEER2_TLS="$NETWORK_DIR/organizations/peerOrganizations/org2.example.com/tlsca/tlsca.org2.example.com-cert.pem"
export CORE_PEER_LOCALMSPID="Org2MSP"
export CORE_PEER_TLS_ROOTCERT_FILE="$PEER2_TLS"
export CORE_PEER_MSPCONFIGPATH="$NETWORK_DIR/organizations/peerOrganizations/org2.example.com/users/Admin@org2.example.com/msp"
export CORE_PEER_ADDRESS="localhost:9051"
echo "✓ Ambiente configurado: Org2MSP (Distribuidor) — peer0.org2:9051"
ENVEOF

chmod +x "$NETWORK_DIR/set-env-org1.sh" "$NETWORK_DIR/set-env-org2.sh"
ok "Scripts set-env-org1.sh y set-env-org2.sh creados"

# ── PASO 5: RESUMEN FINAL ─────────────────────────────────────────────────────
step "RESUMEN FINAL"
echo ""
echo -e "${GREEN}${BOLD}  ✓ Red Hyperledger Fabric lista${NC}"
echo ""
echo -e "  Canal:      ${CYAN}$CHANNEL_NAME${NC}"
echo -e "  Org1:       ${GREEN}peer0.org1.example.com:7051${NC} (Proveedor)"
echo -e "  Org2:       ${CYAN}peer0.org2.example.com:9051${NC} (Distribuidor)"
echo -e "  Orderer:    orderer.example.com:7050 (Raft)"
echo -e "  CouchDB:    http://localhost:5984/_utils  (admin/adminpw)"
echo ""
echo -e "${YELLOW}  Próximos pasos (Semana 4):${NC}"
echo -e "  1. Copiar supplycc.go a chaincode/supplycc/"
echo -e "  2. Empaquetar: peer lifecycle chaincode package supplycc.tar.gz ..."
echo -e "  3. Instalar, aprobar y hacer commit del chaincode"
echo ""
echo -e "${BOLD}  Para limpiar la red: ./network.sh down${NC}"
echo ""
