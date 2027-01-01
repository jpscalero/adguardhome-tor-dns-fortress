#!/usr/bin/env bash
# ==============================================================================
# Reglas anti-fuga para el perfil Linux (nftables) - Fortaleza DNS
# ==============================================================================
# Equivalentes a las reglas de Windows:
#
#   AdGuard_Block_Outbound_DNS_UDP   udp/53   salvo loopback
#   AdGuard_Block_Outbound_DNS_TCP   tcp/53   salvo loopback
#   AdGuard_Block_Outbound_DOT_853   tcp/853  salvo loopback
#   AdGuard_Block_Outbound_DOQ_853   udp/853  salvo loopback
#   AdGuard_Block_Outbound_DOH_IPs   tcp+udp/443 hacia IPs DoH publicas conocidas
#   AdGuard_Block_Outbound_MDNS      udp/5353 salvo loopback
#
# Ademas permite el trafico propio de Tor hacia relays (80/443/9001/9030) solo
# para el UID numerico de Tor, de modo que el DNS no puede salir en claro aunque
# el equipo se conecte a otra red.
#
# Uso:
#   ./nftables-fortress.sh --dry-run [--tor-uid N] [--unbound-uid M]  # imprime el ruleset sin tocar nada
#   ./nftables-fortress.sh --check   [--tor-uid N] [--unbound-uid M]  # valida sintaxis con nft --check -f
#   sudo ./nftables-fortress.sh --apply [--tor-uid N] [--unbound-uid M]  # carga table inet fortress
#   sudo ./nftables-fortress.sh --remove                              # elimina la tabla
#   sudo ./nftables-fortress.sh --status                              # muestra si la tabla esta cargada
#
# Variables opcionales:
#   FORTRESS_TOR_USER      Usuario del sistema que ejecuta Tor (por defecto: debian-tor)
#   FORTRESS_TOR_UID       UID numerico explicito de Tor (equivale a --tor-uid N)
#   FORTRESS_UNBOUND_USER  Usuario opcional de Unbound si se usa perfil privacy
#   FORTRESS_UNBOUND_UID   UID numerico opcional de Unbound (equivale a --unbound-uid M)
#
# Persistencia (no se editan archivos del sistema automaticamente):
#   Anade manualmente esta linea en /etc/nftables.conf:
#     include "/etc/nftables.d/fortress.nft"
#   y habilita el servicio:
#     sudo systemctl enable --now nftables
# ==============================================================================

set -euo pipefail

TABLE="fortress"
NFT_FILE="/etc/nftables.d/fortress.nft"
TOR_USER="${FORTRESS_TOR_USER:-debian-tor}"
TOR_UID="${FORTRESS_TOR_UID:-}"
UNBOUND_USER="${FORTRESS_UNBOUND_USER:-}"
UNBOUND_UID="${FORTRESS_UNBOUND_UID:-}"
DNS_PORTS="53"
DOT_PORTS="853"
MDNS_PORTS="5353"
DOH_IPS="1.1.1.1, 1.0.0.1, 8.8.8.8, 8.8.4.4, 9.9.9.9, 149.112.112.112, 94.140.14.14, 94.140.14.15, 208.67.222.222, 208.67.220.220"
DOH_IPS_V6="2606:4700:4700::1111, 2606:4700:4700::1001, 2001:4860:4860::8888, 2001:4860:4860::8844, 2620:fe::fe, 2620:fe::9, 2a10:50c0::ad1:ff, 2a10:50c0::ad2:ff, 2620:119:35::35, 2620:119:53::53"
ACTION=""

usage() {
    sed -n '2,32p' "$0" | sed 's/^# \{0,1\}//'
}

validate_nonzero_uid() {
    local label="$1"
    local value="$2"
    if ! [[ "$value" =~ ^[1-9][0-9]*$ ]]; then
        echo "ERROR: ${label} rechazado ('${value}'): debe ser un UID numerico distinto de 0 (root nunca es Tor/Unbound)." >&2
        exit 2
    fi
    if [ "${#value}" -gt 10 ] || [ "$value" -gt 4294967294 ]; then
        echo "ERROR: ${label} fuera de rango ('${value}')." >&2
        exit 2
    fi
    printf '%s\n' "$value"
}

assert_distinct_uids() {
    local tor_uid="$1"
    local ub_uid="${2:-}"
    if [ -n "$ub_uid" ] && [ "$ub_uid" = "$tor_uid" ]; then
        echo "ERROR: Unbound y Tor no pueden compartir UID (${tor_uid}); revisa --tor-uid/--unbound-uid." >&2
        exit 2
    fi
}

resolve_tor_uid() {
    local allow_example="${1:-0}"
    if [ -n "$TOR_UID" ]; then
        validate_nonzero_uid "--tor-uid" "$TOR_UID"
        return 0
    fi

    local resolved=""
    if resolved="$(id -u "$TOR_USER" 2>/dev/null)"; then
        validate_nonzero_uid "UID de '${TOR_USER}'" "$resolved"
        return 0
    fi

    if [ "$allow_example" -eq 1 ]; then
        echo "# AVISO: usuario '${TOR_USER}' no encontrado en este equipo; pasa --tor-uid <UID> o FORTRESS_TOR_USER=<usuario>." >&2
        echo "ERROR: no se pudo resolver el UID de '${TOR_USER}'. Usa --tor-uid N (ejemplo: --tor-uid 109) o instala Tor." >&2
        exit 1
    fi

    echo "ERROR: el usuario Tor '${TOR_USER}' no existe en este sistema. Instala Tor o indica --tor-uid <UID>." >&2
    exit 1
}

resolve_unbound_uid() {
    if [ -n "$UNBOUND_UID" ]; then
        validate_nonzero_uid "--unbound-uid" "$UNBOUND_UID"
        return 0
    fi
    if [ -n "$UNBOUND_USER" ]; then
        local resolved=""
        if resolved="$(id -u "$UNBOUND_USER" 2>/dev/null)"; then
            validate_nonzero_uid "UID de Unbound '${UNBOUND_USER}'" "$resolved"
            return 0
        fi
        echo "ERROR: el usuario Unbound '${UNBOUND_USER}' no existe en este sistema." >&2
        exit 1
    fi
    printf ''
}

build_ruleset() {
    local uid="$1"
    local ub_uid="${2:-}"
    local unbound_rule=""
    if [ -n "$ub_uid" ]; then
        unbound_rule="
        # Perfil privacy: solo Unbound (UID ${ub_uid}) puede resolver raiz por 53.
        meta skuid ${ub_uid} udp dport ${DNS_PORTS} accept
        meta skuid ${ub_uid} tcp dport ${DNS_PORTS} accept"
    fi
    cat <<EOF
# Generado por nftables-fortress.sh - no editar a mano.
# Tabla aislada: si se elimina, el cortafuegos vuelve a su estado anterior.
# Persistencia: incluye 'include "${NFT_FILE}"' en /etc/nftables.conf.
table inet ${TABLE} {
    chain output {
        type filter hook output priority 0; policy accept;

        # Loopback: AdGuard (53), Tor SOCKS/DNS (9050/5350) y puente DoH (5336).
        oifname "lo" accept
        ip daddr 127.0.0.0/8 accept
        ip6 daddr ::1 accept

        # El propio Tor (UID ${uid}) necesita alcanzar relays y directorios.
        meta skuid ${uid} tcp dport { 80, 443, 9001, 9030 } accept
        meta skuid ${uid} udp dport 443 accept${unbound_rule}

        # Anti-fuga: DNS/DoT/DoQ/mDNS en claro solo se permiten hacia loopback.
        udp dport { ${DNS_PORTS}, ${DOT_PORTS}, ${MDNS_PORTS} } drop
        tcp dport { ${DNS_PORTS}, ${DOT_PORTS} } drop
        # Anti-fuga DoH directo: bloquea TCP/UDP 443 hacia resolutores publicos conocidos.
        ip daddr { ${DOH_IPS} } tcp dport 443 drop
        ip daddr { ${DOH_IPS} } udp dport 443 drop
        ip6 daddr { ${DOH_IPS_V6} } tcp dport 443 drop
        ip6 daddr { ${DOH_IPS_V6} } udp dport 443 drop
    }
}
EOF
}

check_rules() {
    local uid ub_uid tmp
    uid="$(resolve_tor_uid 0)"
    ub_uid="$(resolve_unbound_uid)"
    if ! command -v nft >/dev/null 2>&1; then
        echo "ERROR: nft no esta instalado (apt install nftables); no se puede ejecutar --check." >&2
        exit 2
    fi
    assert_distinct_uids "$uid" "$ub_uid"
    tmp="$(mktemp)"
    trap 'rm -f "$tmp"' EXIT
    build_ruleset "$uid" "$ub_uid" >"$tmp"
    if nft --check -f "$tmp"; then
        rm -f "$tmp"
        trap - EXIT
        echo "OK: ruleset validado con nft --check (UID Tor=${uid})."
    else
        echo "ERROR: nft --check rechazo el ruleset." >&2
        exit 1
    fi
}

apply_rules() {
    if [ "$(id -u)" -ne 0 ]; then
        echo "ERROR: --apply necesita root (sudo)." >&2
        exit 1
    fi
    if ! command -v nft >/dev/null 2>&1; then
        echo "ERROR: nft no esta instalado (apt install nftables)." >&2
        exit 1
    fi

    local uid ub_uid tmp txn
    uid="$(resolve_tor_uid 0)"
    ub_uid="$(resolve_unbound_uid)"
    assert_distinct_uids "$uid" "$ub_uid"
    tmp="$(mktemp)"
    txn="$(mktemp)"
    trap 'rm -f "$tmp" "$txn"' EXIT
    build_ruleset "$uid" "$ub_uid" >"$tmp"

    # Transaccion atomica unica: se declara/borra la tabla en el mismo lote y
    # se recrea completa. nft procesa el fichero como un solo batch: si falla,
    # la tabla activa anterior queda intacta (no hay ventana sin reglas).
    {
        printf 'table inet %s\ndelete table inet %s\n' "${TABLE}" "${TABLE}"
        cat "$tmp"
    } >"$txn"

    if ! nft --check -f "$txn"; then
        echo "ERROR: el ruleset transaccional no valida; no se aplico ningun cambio." >&2
        exit 1
    fi

    mkdir -p "$(dirname "$NFT_FILE")"
    local persistTmp="${NFT_FILE}.tmp.$$"
    install -m 0600 "$tmp" "$persistTmp"
    mv -f "$persistTmp" "$NFT_FILE"

    if ! nft -f "$txn"; then
        echo "ERROR: nft rechazo la transaccion atomica; la tabla activa anterior sigue vigente." >&2
        exit 1
    fi
    rm -f "$tmp" "$txn"
    trap - EXIT
    echo "OK: tabla inet ${TABLE} actualizada atomicamente desde ${NFT_FILE} (UID Tor=${uid})."
    echo "Persistencia: anade manualmente 'include \"${NFT_FILE}\"' en /etc/nftables.conf"
    echo "y habilita el servicio con 'sudo systemctl enable --now nftables'."
}

remove_rules() {
    if [ "$(id -u)" -ne 0 ]; then
        echo "ERROR: --remove necesita root (sudo)." >&2
        exit 1
    fi
    if nft list table inet "${TABLE}" >/dev/null 2>&1; then
        nft delete table inet "${TABLE}"
        echo "OK: tabla inet ${TABLE} eliminada."
    else
        echo "La tabla inet ${TABLE} no estaba cargada."
    fi
    if [ -f "$NFT_FILE" ]; then
        rm -f "$NFT_FILE"
        echo "Eliminado ${NFT_FILE}."
    fi
}

status_rules() {
    if ! command -v nft >/dev/null 2>&1; then
        echo "nft no esta instalado."
        exit 2
    fi
    if nft list table inet "${TABLE}" >/dev/null 2>&1; then
        echo "Tabla inet ${TABLE}: ACTIVA"
        nft list table inet "${TABLE}"
    else
        echo "Tabla inet ${TABLE}: ausente"
        exit 1
    fi
}

while [ $# -gt 0 ]; do
    case "$1" in
        --dry-run|--check|--apply|--remove|--status)
            if [ -n "$ACTION" ]; then
                echo "ERROR: especifica una sola accion." >&2
                exit 2
            fi
            ACTION="$1"
            shift
            ;;
        --tor-uid)
            if [ $# -lt 2 ]; then
                echo "ERROR: --tor-uid requiere un valor numerico." >&2
                exit 2
            fi
            TOR_UID="$2"
            shift 2
            ;;
        --tor-uid=*)
            TOR_UID="${1#*=}"
            shift
            ;;
        --tor-user)
            if [ $# -lt 2 ]; then
                echo "ERROR: --tor-user requiere un nombre de usuario." >&2
                exit 2
            fi
            TOR_USER="$2"
            shift 2
            ;;
        --tor-user=*)
            TOR_USER="${1#*=}"
            shift
            ;;
        --unbound-uid)
            if [ $# -lt 2 ]; then
                echo "ERROR: --unbound-uid requiere un valor numerico." >&2
                exit 2
            fi
            UNBOUND_UID="$2"
            shift 2
            ;;
        --unbound-uid=*)
            UNBOUND_UID="${1#*=}"
            shift
            ;;
        --unbound-user)
            if [ $# -lt 2 ]; then
                echo "ERROR: --unbound-user requiere un nombre de usuario." >&2
                exit 2
            fi
            UNBOUND_USER="$2"
            shift 2
            ;;
        --unbound-user=*)
            UNBOUND_USER="${1#*=}"
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Opcion desconocida: $1" >&2
            usage >&2
            exit 2
            ;;
    esac
done

case "$ACTION" in
    --dry-run)
        uid="$(resolve_tor_uid 1)"
        ub_uid="$(resolve_unbound_uid)"
        assert_distinct_uids "$uid" "$ub_uid"
        echo "# DRY-RUN: no se modifica el sistema (UID Tor=${uid})."
        build_ruleset "$uid" "$ub_uid"
        ;;
    --check)
        check_rules
        ;;
    --apply)
        apply_rules
        ;;
    --remove)
        remove_rules
        ;;
    --status)
        status_rules
        ;;
    "")
        usage
        ;;
esac
