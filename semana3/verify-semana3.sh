#!/bin/bash
# =============================================================================
#  verify-semana3.sh
#  Verificación completa del entorno Semana 3
#  Jaider Reyes Herazo
# =============================================================================

GREEN='\033[0;32m'; RED='\033[0;31m'; YELLOW='\033[1;33m'
CYAN='\033[0;36m'; BOLD='\033[1m'; NC='\033[0m'

PASS=0; FAIL=0

ok()   { echo -e "  ${GREEN}✓${NC} $1"; ((PASS++)); }
fail() { echo -e "  ${RED}✗${NC} $1 ${RED}← $2${NC}"; ((FAIL++)); }
warn() { echo -e "  ${YELLOW}⚠${NC} $1"; }
sec()  { echo -e "\n${BOLD}${CYAN}── $1 ──${NC}"; }

FABRIC_DIR="$HOME/fabric/fabric-samples"
NETWORK_DIR="$FABRIC_DIR/test-network"
CHANNEL="supplychannel"

echo ""
echo -e "${BOLD}╔══════════════════════════════════════════╗${NC}"
echo -e "${BOLD}║  Verificación Semana 3 — Hyperledger     ║${NC}"
echo -e "${BOLD}╚══════════════════════════════════════════╝${NC}"

# ── PREREQUISITOS ─────────────────────────────────────────────────────────────
sec "Prerequisitos"
command -v docker &>/dev/null && ok "Docker instalado: $(docker --version | cut -d' ' -f3 | tr -d ',')" || fail "Docker" "no encontrado"
docker info &>/dev/null       && ok "Docker daemon activo" || fail "Docker daemon" "no responde — abre Docker Desktop"
command -v go &>/dev/null     && ok "Go: $(go version | awk '{print $3}')" || fail "Go" "no encontrado"
command -v node &>/dev/null   && ok "Node.js: $(node --version)" || fail "Node.js" "no encontrado"
command -v peer &>/dev/null 2>&1 || export PATH="$FABRIC_DIR/bin:$PATH"
command -v peer &>/dev/null   && ok "Binario peer: $(peer version 2>/dev/null | head -1)" || fail "peer" "no encontrado en $FABRIC_DIR/bin"

# ── IMÁGENES DOCKER ───────────────────────────────────────────────────────────
sec "Imágenes Docker de Fabric"
for img in "fabric-peer:2.5" "fabric-orderer:2.5" "fabric-ca:1.5" "fabric-tools:2.5" "fabric-ccenv:2.5" "fabric-baseos:2.5"; do
    docker images "hyperledger/$img" --format "{{.Repository}}:{{.Tag}}" | grep -q "$img" \
        && ok "hyperledger/$img" \
        || fail "hyperledger/$img" "imagen no encontrada — ejecuta: docker pull hyperledger/$img"
done

# ── CONTENEDORES CORRIENDO ────────────────────────────────────────────────────
sec "Contenedores Fabric corriendo"
check_container() {
    local name="$1"; local port="$2"
    docker ps --filter "name=$name" --format "{{.Names}}" | grep -q "$name" \
        && ok "$name (puerto $port)" \
        || fail "$name" "no está corriendo — ejecuta setup-network.sh"
}
check_container "peer0.org1.example.com" "7051"
check_container "peer0.org2.example.com" "9051"
check_container "orderer.example.com"    "7050"
check_container "ca_org1"               "7054"
check_container "ca_org2"               "8054"
check_container "couchdb0"              "5984"
check_container "couchdb1"              "7984"

# ── CANAL SUPPLYCHANNEL ───────────────────────────────────────────────────────
sec "Canal supplychannel"

export FABRIC_CFG_PATH="$FABRIC_DIR/config/"
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_LOCALMSPID="Org1MSP"
export CORE_PEER_TLS_ROOTCERT_FILE="$NETWORK_DIR/organizations/peerOrganizations/org1.example.com/tlsca/tlsca.org1.example.com-cert.pem"
export CORE_PEER_MSPCONFIGPATH="$NETWORK_DIR/organizations/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp"
export CORE_PEER_ADDRESS="localhost:7051"

CHANNEL_LIST=$(peer channel list 2>/dev/null)
echo "$CHANNEL_LIST" | grep -q "$CHANNEL" \
    && ok "Canal '$CHANNEL' existe y peer0.org1 está unido" \
    || fail "Canal '$CHANNEL'" "no encontrado — ejecuta: ./network.sh createChannel -c supplychannel"

# ── COUCHDB ───────────────────────────────────────────────────────────────────
sec "CouchDB (World State)"
curl -s http://localhost:5984 | grep -q "couchdb" \
    && ok "CouchDB accesible en http://localhost:5984" \
    || fail "CouchDB" "no responde en puerto 5984"

# ── CONECTIVIDAD ENTRE PEERS ──────────────────────────────────────────────────
sec "Conectividad de red"
docker exec peer0.org1.example.com sh -c "peer version" &>/dev/null \
    && ok "peer0.org1 responde internamente" \
    || fail "peer0.org1" "no responde — contenedor puede estar iniciando"
docker exec peer0.org2.example.com sh -c "peer version" &>/dev/null \
    && ok "peer0.org2 responde internamente" \
    || fail "peer0.org2" "no responde"

# ── SCRIPTS DE ENTORNO ────────────────────────────────────────────────────────
sec "Scripts de entorno"
[ -f "$NETWORK_DIR/set-env-org1.sh" ] && ok "set-env-org1.sh presente" || warn "set-env-org1.sh no encontrado — ejecuta setup-network.sh"
[ -f "$NETWORK_DIR/set-env-org2.sh" ] && ok "set-env-org2.sh presente" || warn "set-env-org2.sh no encontrado"

# ── RESUMEN ───────────────────────────────────────────────────────────────────
echo ""
echo -e "${BOLD}══════════════════════════════════════════${NC}"
TOTAL=$((PASS + FAIL))
if [ "$FAIL" -eq 0 ]; then
    echo -e "${GREEN}${BOLD}  ✓ ENTORNO LISTO — $PASS/$TOTAL checks pasaron${NC}"
    echo -e "${GREEN}  Semana 3 completada. Listo para Semana 4.${NC}"
else
    echo -e "${RED}${BOLD}  ✗ $FAIL/$TOTAL checks fallaron${NC}"
    echo -e "${YELLOW}  Revisa los errores anteriores y vuelve a ejecutar.${NC}"
fi
echo -e "${BOLD}══════════════════════════════════════════${NC}"
echo ""
