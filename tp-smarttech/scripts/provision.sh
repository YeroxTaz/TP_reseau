#!/usr/bin/env bash
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
YAML="${1:-$REPO/spec/matrice-droits.yaml}"
log() { echo "[provision] $*"; }

[[ $EUID -eq 0 ]] || { echo "Lance ce script avec sudo." >&2; exit 1; }
command -v yq >/dev/null || { echo "yq est requis." >&2; exit 1; }

install -m 644 "$REPO/config/samba/smb.conf" /etc/samba/smb.conf
testparm -s /etc/samba/smb.conf >/dev/null 2>&1 || { echo "smb.conf invalide" >&2; exit 1; }

while read -r g; do
  if getent group "$g" >/dev/null; then
    log "groupe $g : present"
  else
    groupadd "$g"
    log "groupe $g : cree"
  fi
done < <(yq '.groupes[]' "$YAML")

comptes_samba="$(pdbedit -L | cut -d: -f1 || true)"
while read -r u; do
  if ! id "$u" >/dev/null 2>&1; then
    useradd -m -s /usr/sbin/nologin "$u"
    log "utilisateur $u : cree"
  fi
  chmod 700 "/home/$u"
  g="$(yq ".utilisateurs[] | select(.nom == \"$u\") | .groupes | join(\",\")" "$YAML")"
  usermod -aG "$g" "$u"
  if ! grep -qx "$u" <<< "$comptes_samba"; then
    pw="${GLSI_TEST_PASSWORD:-}"
    if [[ -z "$pw" ]]; then
      read -r -s -p "Mot de passe Samba de $u : " pw </dev/tty
      echo
    fi
    printf '%s\n%s\n' "$pw" "$pw" | smbpasswd -s -a "$u" >/dev/null
    log "compte Samba $u : cree"
  fi
  smbpasswd -e "$u" >/dev/null
done < <(yq '.utilisateurs[].nom' "$YAML")

while read -r s; do
  [[ "$s" == "homes" ]] && continue
  chemin="$(yq ".partages.\"$s\".chemin" "$YAML")"
  mkdir -p "$chemin"
  chown root:root "$chemin"
  chmod 2770 "$chemin"
  setfacl -b -k "$chemin"
  while read -r grp; do
    a="$(yq ".partages.\"$s\".acces.\"$grp\"" "$YAML")"
    case "$a" in
      rw) p="rwx" ;;
      r) p="r-x" ;;
      *) continue ;;
    esac
    setfacl -m "g:$grp:$p" -m "d:g:$grp:$p" "$chemin"
  done < <(yq ".partages.\"$s\".acces | keys | .[]" "$YAML")
  log "partage $s : dossier $chemin et ACL a jour"
done < <(yq '.partages | keys | .[]' "$YAML")

systemctl enable --now smbd >/dev/null 2>&1
systemctl restart smbd
log "termine"
