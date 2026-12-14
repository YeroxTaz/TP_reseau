# TP SMARTTECH : intégration des services réseaux et partage SMB/Samba

Domaine : glsi.lan. Réseau du TP : 192.168.56.0/24.

## Machines
- srv (192.168.56.10) : Kea, BIND9, SSH, xrdp, noVNC, Samba
- cli-linux (192.168.56.50, réservation Kea) : client et machine de tests
- PC-WIN (192.168.56.1) : partage Direction

## Contenu
- config/ : kea-dhcp4.conf (sans mot de passe), zones DNS, smb.conf, sshd_config
- spec/matrice-droits.yaml : qui accède à quoi
- scripts/provision.sh : crée ou met à jour utilisateurs, groupes, comptes Samba, dossiers
- scripts/windows/ : setup-direction.ps1 et reset-direction.ps1
- tests/run-tests.sh : tests automatisés, à lancer depuis cli-linux

## Utilisation
1. Sur srv : sudo scripts/provision.sh
2. Sur PC-WIN (PowerShell administrateur) : scripts\windows\setup-direction.ps1
3. Sur cli-linux : tests/run-tests.sh

Aucun mot de passe n'est stocké dans ce dépôt : ils sont saisis à l'exécution.
