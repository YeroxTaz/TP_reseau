#!/usr/bin/env bash
set -uo pipefail

SRV="srv.glsi.lan"
SRV_IP="192.168.56.10"
CLI_IP="192.168.56.50"
WIN="pc-win.glsi.lan"
YAML="${YAML:-$(dirname "$0")/../spec/matrice-droits.yaml}"
SSH_USER="${SSH_USER:-tj1no}"
NB_OK=0
NB_KO=0

if [[ -z "${GLSI_TEST_PASSWORD:-}" ]]; then
  read -r -s -p "Mot de passe des comptes de test : " GLSI_TEST_PASSWORD
  echo
fi
export PASSWD="$GLSI_TEST_PASSWORD"

check() {
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then
    echo "PASS  $desc"; NB_OK=$((NB_OK + 1))
  else
    echo "FAIL  $desc"; NB_KO=$((NB_KO + 1))
  fi
}

check_not() {
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then
    echo "FAIL  $desc"; NB_KO=$((NB_KO + 1))
  else
    echo "PASS  $desc"; NB_OK=$((NB_OK + 1))
  fi
}

smb_ok() {
  local out
  out="$("$@" 2>&1)" || return 1
  [[ "$out" != *NT_STATUS_* ]]
}

dns_egal() { [[ "$(dig +short +time=2 +tries=1 "$1" | tail -n1)" == "$2" ]]; }
ptr_egal() { [[ "$(dig +short +time=2 +tries=1 -x "$1" | tail -n1)" == "$2" ]]; }
port_ouvert() { nc -z -w2 "$1" "$2"; }

chiffrement_exige() {
  local v
  v="$(ssh "${OPTS[@]}" "$SSH_USER@$SRV" \
    "testparm -s --section-name=direction --parameter-name='server smb encrypt'" 2>/dev/null | tail -n1)"
  [[ "$v" == "required" ]]
}

echo "== 1. DHCP"
check "adresse $CLI_IP recue" bash -c "ip -4 -o addr show | grep -q '$CLI_IP/24'"
check "adresse obtenue en DHCP" bash -c "ip -4 -o addr show | grep '$CLI_IP' | grep -q dynamic"
check "DNS $SRV_IP recu par DHCP" bash -c "resolvectl dns | grep -q '$SRV_IP'"
check "domaine glsi.lan recu par DHCP" bash -c "resolvectl domain | grep -q 'glsi.lan'"

echo "== 2. DNS"
check "srv.glsi.lan = 192.168.56.10" dns_egal srv.glsi.lan 192.168.56.10
check "pc-win.glsi.lan = 192.168.56.1" dns_egal pc-win.glsi.lan 192.168.56.1
check "cli-linux.glsi.lan = $CLI_IP" dns_egal cli-linux.glsi.lan "$CLI_IP"
check "alias fichiers vers srv" dns_egal fichiers.glsi.lan 192.168.56.10
check "alias bureau vers srv" dns_egal bureau.glsi.lan 192.168.56.10
check "inverse 192.168.56.10 = srv" ptr_egal 192.168.56.10 srv.glsi.lan.
check "inverse 192.168.56.1 = pc-win" ptr_egal 192.168.56.1 pc-win.glsi.lan.
check "inverse $CLI_IP = cli-linux" ptr_egal "$CLI_IP" cli-linux.glsi.lan.

echo "== 3. SSH"
OPTS=(-o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new)
check "SSH par cle vers $SRV" ssh "${OPTS[@]}" -o PasswordAuthentication=no "$SSH_USER@$SRV" true
check_not "SSH par mot de passe refuse" ssh "${OPTS[@]}" -o PubkeyAuthentication=no \
    -o PreferredAuthentications=password "$SSH_USER@$SRV" true

echo "== 4. Ports"
for p in 22 53 445 3389 6080; do
  check "port $p ouvert sur srv" port_ouvert "$SRV" "$p"
done
check_not "port 139 ferme sur srv" port_ouvert "$SRV" 139
check "port 445 ouvert sur pc-win" port_ouvert "$WIN" 445

echo "== 5. Matrice des droits"
droit_attendu() {
  local meilleur="none" g a
  for g in $(yq ".utilisateurs[] | select(.nom == \"$1\") | .groupes[]" "$YAML"); do
    a="$(yq ".partages.\"$2\".acces.\"$g\"" "$YAML")"
    [[ "$a" == "rw" ]] && { echo rw; return; }
    [[ "$a" == "r" ]] && meilleur="r"
  done
  echo "$meilleur"
}

SONDE="/tmp/sonde.$$"
echo sonde > "$SONDE"

droit_reel() {
  local u="$1" s="$2" f="sonde-$1-$$.txt" out
  out="$(smbclient "//$SRV/$s" -U "$u" -c ls 2>&1)"
  if [[ "$out" == *NT_STATUS_* ]] || [[ -z "$out" ]]; then echo none; return; fi
  out="$(smbclient "//$SRV/$s" -U "$u" -c "put $SONDE $f; rm $f" 2>&1)"
  if [[ "$out" == *NT_STATUS_* ]]; then echo r; else echo rw; fi
}

mapfile -t UTILISATEURS < <(yq '.utilisateurs[].nom' "$YAML")
for u in "${UTILISATEURS[@]}"; do
  for s in $(yq '.partages | keys | .[]' "$YAML"); do
    [[ "$s" == "homes" ]] && continue
    att="$(droit_attendu "$u" "$s")"
    reel="$(droit_reel "$u" "$s")"
    check "$u sur $s : attendu $att, obtenu $reel" [ "$att" = "$reel" ]
  done
  check "$u : son dossier personnel en rw" [ "$(droit_reel "$u" homes)" = "rw" ]
  for autre in "${UTILISATEURS[@]}"; do
    [[ "$autre" == "$u" ]] && continue
    check "$u : dossier de $autre refuse" [ "$(droit_reel "$u" "$autre")" = "none" ]
  done
done
rm -f "$SONDE"

echo "== 6. Acces invite"
check_not "invite refuse (liste des partages)" smb_ok smbclient -L "//$SRV" -N
check_not "invite refuse sur projets" smb_ok smbclient "//$SRV/projets" -N -c ls

echo "== 7. Chiffrement"
check "direction accessible par dg (chiffrement negocie)" \
    smb_ok smbclient "//$SRV/direction" -U dg -c ls
check "chiffrement exige dans la config de direction" chiffrement_exige
check_not "client limite a SMB2 refuse" smb_ok smbclient "//$SRV/projets" -U dg -m SMB2 -c ls

echo
echo "Resultat : $NB_OK reussis, $NB_KO echoues"
[[ "$NB_KO" -eq 0 ]]
