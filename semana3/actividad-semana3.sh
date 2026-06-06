#!/bin/bash
# =============================================================================
#  actividad-semana3.sh
#  Guía interactiva de exploración de la red Hyperledger Fabric
#  Los estudiantes ejecutan este script para ver cómo funciona la red
#  Jaider Reyes Herazo
# =============================================================================

FABRIC_DIR="$HOME/fabric/fabric-samples"
NETWORK_DIR="$FABRIC_DIR/test-network"
CHANNEL="supplychannel"

GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'
BOLD='\033[1m'; NC='\033[0m'; BLUE='\033[0;34m'

banner() { echo -e "\n${BOLD}${BLUE}▶ $1${NC}\n"; }
cmd()    { echo -e "${CYAN}$ $1${NC}"; }
note()   { echo -e "${YELLOW}  ℹ $1${NC}"; }
pause()  { echo -e "\n${BOLD}  Presiona ENTER para continuar...${NC}"; read -r; }

export PATH="$FABRIC_DIR/bin:$PATH"
export FABRIC_CFG_PATH="$FABRIC_DIR/config/"
export CORE_PEER_TLS_ENABLED=true
export ORDERER_CA="$NETWORK_DIR/organizations/ordererOrganizations/example.com/tlsca/tlsca.example.com-cert.pem"
export PEER1_TLS="$NETWORK_DIR/organizations/peerOrganizations/org1.example.com/tlsca/tlsca.org1.example.com-cert.pem"
export PEER2_TLS="$NETWORK_DIR/organizations/peerOrganizations/org2.example.com/tlsca/tlsca.org2.example.com-cert.pem"

# ── ORG1 por defecto ──────────────────────────────────────────────────────────
export CORE_PEER_LOCALMSPID="Org1MSP"
export CORE_PEER_TLS_ROOTCERT_FILE="$PEER1_TLS"
export CORE_PEER_MSPCONFIGPATH="$NETWORK_DIR/organizations/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp"
export CORE_PEER_ADDRESS="localhost:7051"

clear
echo ""
echo -e "${BOLD}╔═══════════════════════════════════════════════════╗${NC}"
echo -e "${BOLD}║  Semana 3 · Actividad de Exploración              ║${NC}"
echo -e "${BOLD}║  Hyperledger Fabric — test-network + supplychannel║${NC}"
echo -e "${BOLD}╚═══════════════════════════════════════════════════╝${NC}"
echo ""
echo "  Esta actividad te guía a explorar la red Fabric"
echo "  usando el CLI del peer. Ejecuta cada comando y"
echo "  observa el output antes de continuar."
echo ""
pause

# ══════════════════════════════════════════════════════════════════════════════
# EJERCICIO 1 — Ver contenedores
# ══════════════════════════════════════════════════════════════════════════════
clear
banner "EJERCICIO 1 — Los contenedores de la red"
echo "  Primero veamos qué contenedores Docker forman la red Fabric."
echo ""
cmd "docker ps --filter 'name=peer0.org1' --filter 'name=peer0.org2' --filter 'name=orderer' --filter 'name=ca_org' --filter 'name=couchdb' --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'"
echo ""
docker ps \
  --filter "name=peer0.org1" \
  --filter "name=peer0.org2" \
  --filter "name=orderer" \
  --filter "name=ca_org" \
  --filter "name=couchdb" \
  --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

echo ""
note "peer0.org1:7051 = Proveedor (Org1MSP)"
note "peer0.org2:9051 = Distribuidor (Org2MSP)"
note "orderer:7050    = Ordena transacciones (Raft)"
note "couchdb0:5984   = World State de Org1"
note "couchdb1:7984   = World State de Org2"
pause

# ══════════════════════════════════════════════════════════════════════════════
# EJERCICIO 2 — Versión del peer y canal
# ══════════════════════════════════════════════════════════════════════════════
clear
banner "EJERCICIO 2 — Información del peer y el canal"
echo "  Consultamos la versión del peer y los canales a los que pertenece."
echo ""
cmd "peer version"
peer version 2>/dev/null | head -5
echo ""
pause

cmd "peer channel list"
note "Debería aparecer: supplychannel"
echo ""
peer channel list
pause

# ══════════════════════════════════════════════════════════════════════════════
# EJERCICIO 3 — Info del canal
# ══════════════════════════════════════════════════════════════════════════════
clear
banner "EJERCICIO 3 — Información del bloque génesis del canal"
echo "  Consultamos el estado actual del ledger en el canal."
echo ""
cmd "peer channel getinfo -c supplychannel"
note "Muestra: altura del blockchain, hash del bloque actual y del anterior"
echo ""
peer channel getinfo -c "$CHANNEL" 2>/dev/null | python3 -m json.tool 2>/dev/null || peer channel getinfo -c "$CHANNEL"
echo ""
note "height: 1 significa que solo existe el bloque génesis (ninguna transacción aún)"
note "currentBlockHash: el hash SHA-256 del bloque actual"
note "previousBlockHash: 'null' porque el génesis no tiene bloque anterior"
pause

# ══════════════════════════════════════════════════════════════════════════════
# EJERCICIO 4 — Cambiar a Org2 y verificar
# ══════════════════════════════════════════════════════════════════════════════
clear
banner "EJERCICIO 4 — Cambiar de Org1 a Org2"
echo "  En Fabric el CLI actúa como UNA organización a la vez."
echo "  Cambiamos las variables de entorno para actuar como Org2."
echo ""
cmd "export CORE_PEER_LOCALMSPID='Org2MSP'"
cmd "export CORE_PEER_ADDRESS='localhost:9051'"
cmd "export CORE_PEER_TLS_ROOTCERT_FILE=\$PEER2_TLS"
cmd "export CORE_PEER_MSPCONFIGPATH=.../org2.../Admin@org2.example.com/msp"
echo ""

export CORE_PEER_LOCALMSPID="Org2MSP"
export CORE_PEER_ADDRESS="localhost:9051"
export CORE_PEER_TLS_ROOTCERT_FILE="$PEER2_TLS"
export CORE_PEER_MSPCONFIGPATH="$NETWORK_DIR/organizations/peerOrganizations/org2.example.com/users/Admin@org2.example.com/msp"

note "Ahora somos Org2MSP (Distribuidor)"
echo ""
cmd "peer channel list"
peer channel list
echo ""
note "Org2 también está en supplychannel — ambas orgs comparten el ledger"
pause

# ══════════════════════════════════════════════════════════════════════════════
# EJERCICIO 5 — Volver a Org1 y explorar certificados MSP
# ══════════════════════════════════════════════════════════════════════════════
clear
banner "EJERCICIO 5 — Explorar las identidades MSP"
echo "  El MSP gestiona los certificados X.509 de cada organización."
echo ""

# Volver a Org1
export CORE_PEER_LOCALMSPID="Org1MSP"
export CORE_PEER_ADDRESS="localhost:7051"
export CORE_PEER_TLS_ROOTCERT_FILE="$PEER1_TLS"
export CORE_PEER_MSPCONFIGPATH="$NETWORK_DIR/organizations/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp"

cmd "ls $NETWORK_DIR/organizations/peerOrganizations/org1.example.com/msp/"
echo ""
ls "$NETWORK_DIR/organizations/peerOrganizations/org1.example.com/msp/" 2>/dev/null
echo ""
note "cacerts/   = Certificado raíz de la CA de Org1"
note "keystore/  = Clave privada del Admin"
note "signcerts/ = Certificado del Admin (X.509)"
note "tlscacerts/ = Certificado TLS para comunicación segura"
echo ""
cmd "ls $NETWORK_DIR/organizations/peerOrganizations/org1.example.com/users/"
ls "$NETWORK_DIR/organizations/peerOrganizations/org1.example.com/users/" 2>/dev/null
pause

# ══════════════════════════════════════════════════════════════════════════════
# EJERCICIO 6 — Ver el bloque génesis
# ══════════════════════════════════════════════════════════════════════════════
clear
banner "EJERCICIO 6 — Descargar y leer el bloque génesis"
echo "  Descargamos el bloque 0 (génesis) del canal para inspeccionarlo."
echo ""
cmd "peer channel fetch oldest $CHANNEL/genesis.block -c supplychannel -o localhost:7050 --tls --cafile \$ORDERER_CA"
echo ""

mkdir -p /tmp/semana3-blocks
peer channel fetch oldest /tmp/semana3-blocks/genesis.block \
    -c "$CHANNEL" \
    -o localhost:7050 \
    --tls --cafile "$ORDERER_CA" 2>/dev/null

if [ -f "/tmp/semana3-blocks/genesis.block" ]; then
    SIZE=$(ls -lh /tmp/semana3-blocks/genesis.block | awk '{print $5}')
    echo -e "  ${GREEN}✓ Bloque génesis descargado ($SIZE)${NC}"
    echo ""
    note "El bloque génesis contiene: configuración del canal, políticas de endorsement,"
    note "certificados de las organizaciones y anchor peers."
    note "Guardado en: /tmp/semana3-blocks/genesis.block"
else
    echo "  No se pudo descargar el bloque — verifica que la red esté corriendo"
fi
pause

# ══════════════════════════════════════════════════════════════════════════════
# EJERCICIO 7 — CouchDB web UI
# ══════════════════════════════════════════════════════════════════════════════
clear
banner "EJERCICIO 7 — CouchDB: el World State en el navegador"
echo "  CouchDB almacena el estado actual (World State) de cada peer."
echo "  Es una base de datos JSON que permite rich queries."
echo ""
echo "  Abre en tu navegador:"
echo ""
echo -e "  ${BOLD}  http://localhost:5984/_utils${NC}  → CouchDB de Org1 (peer0.org1)"
echo -e "  ${BOLD}  http://localhost:7984/_utils${NC}  → CouchDB de Org2 (peer0.org2)"
echo ""
echo "  Usuario: admin   Contraseña: adminpw"
echo ""
note "Actualmente verás las bases de datos del sistema."
note "Cuando despleguemos el chaincode (Semana 4) aparecerá"
note "una base de datos 'supplychannel_supplycc' con los productos."
echo ""
# Intentar abrir automáticamente
open "http://localhost:5984/_utils" 2>/dev/null || echo "  (Abre manualmente en el navegador)"
pause

# ══════════════════════════════════════════════════════════════════════════════
# EJERCICIO 8 — Preguntas de reflexión
# ══════════════════════════════════════════════════════════════════════════════
clear
banner "EJERCICIO 8 — Preguntas de reflexión (en parejas)"
echo ""
echo -e "  ${BOLD}Responde en tu cuaderno o documento:${NC}"
echo ""
echo "  1. ¿Por qué hay DOS instancias de CouchDB (couchdb0 y couchdb1)"
echo "     en lugar de una sola compartida?"
echo ""
echo "  2. ¿Qué diferencia hay entre el 'canal' y la 'red'?"
echo "     ¿Podría haber otro canal en la misma red?"
echo ""
echo "  3. El bloque génesis tiene height=1 y no hay transacciones."
echo "     ¿Qué evento haría que height=2?"
echo ""
echo "  4. Si cambias CORE_PEER_ADDRESS a localhost:9051 pero dejas"
echo "     CORE_PEER_LOCALMSPID=Org1MSP, ¿qué pasaría al consultar el canal?"
echo ""
echo "  5. ¿Dónde están físicamente las claves privadas de cada peer?"
echo "     Encuentra la ruta en el filesystem."
echo ""
pause

# ══════════════════════════════════════════════════════════════════════════════
# RESUMEN
# ══════════════════════════════════════════════════════════════════════════════
clear
echo ""
echo -e "${GREEN}${BOLD}╔════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}${BOLD}║  ✓ Actividad Semana 3 completada           ║${NC}"
echo -e "${GREEN}${BOLD}╚════════════════════════════════════════════╝${NC}"
echo ""
echo -e "  ${BOLD}Lo que exploraste hoy:${NC}"
echo "  ✓ 8 contenedores Docker de Fabric corriendo"
echo "  ✓ Canal supplychannel unido por Org1 y Org2"
echo "  ✓ Cambio de contexto entre organizaciones (MSP)"
echo "  ✓ Bloque génesis descargado e inspeccionado"
echo "  ✓ CouchDB como World State accesible en el navegador"
echo "  ✓ Estructura de certificados X.509 del MSP"
echo ""
echo -e "  ${YELLOW}Para limpiar la red cuando termines:${NC}"
echo -e "  ${CYAN}cd ~/fabric/fabric-samples/test-network && ./network.sh down${NC}"
echo ""
echo -e "  ${BOLD}Semana 4: Chaincode supplycc en Go — ¡viene lo bueno!${NC}"
echo ""
