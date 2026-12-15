# Intégration des services réseaux autour d'un partage SMB/Samba

PME SMARTTECH, domaine glsi.lan. Travaux pratiques, Services Réseaux Avancés.

**Yéro So**, Licence 3 GLSI (Génie Logiciel et Systèmes d'Information), École Supérieure Polytechnique, Université Cheikh Anta Diop, Dakar.


## Sommaire

- I. Introduction
- II. Architecture et environnement
- III. Travail réalisé
  - III.1. Méthode
  - III.2. Problèmes rencontrés
  - III.3. Résolution des problèmes
- IV. Conclusion


## Sigles utilisés

- **ACL** : Access Control List, droits fins sur les fichiers
- **AES** : Advanced Encryption Standard, algorithme de chiffrement
- **ARM** : Advanced RISC Machines, architecture des processeurs du Mac
- **BIND** : Berkeley Internet Name Domain, serveur DNS utilisé
- **CIFS** : Common Internet File System, client SMB du noyau Linux
- **CNAME** : Canonical Name, alias DNS
- **DFS** : Distributed File System, liens entre partages
- **DHCP** : Dynamic Host Configuration Protocol, attribution automatique d'adresses
- **DNS** : Domain Name System, traduction des noms en adresses
- **ESP** : École Supérieure Polytechnique
- **GCM** : Galois/Counter Mode, mode de chiffrement
- **GLSI** : Génie Logiciel et Systèmes d'Information
- **GMAC** : Galois Message Authentication Code, signature des messages
- **LAN** : Local Area Network, réseau local (glsi.lan)
- **MAC** : Media Access Control, adresse physique d'une carte réseau
- **NRPT** : Name Resolution Policy Table, règles de résolution de noms de Windows
- **NTFS** : New Technology File System, système de fichiers de Windows
- **PME** : Petite et Moyenne Entreprise
- **PTR** : Pointer, enregistrement DNS inverse
- **RDP** : Remote Desktop Protocol, bureau à distance de Windows
- **SMB** : Server Message Block, protocole de partage de fichiers
- **SSH** : Secure Shell, connexion distante chiffrée
- **UCAD** : Université Cheikh Anta Diop
- **UFW** : Uncomplicated Firewall, pare-feu
- **UUID** : Universally Unique Identifier, identifiant unique
- **VNC** : Virtual Network Computing, partage d'écran
- **XFCE** : XForms Common Environment, bureau léger
- **YAML** : YAML Ain't Markup Language, format de données lisible


# I. Introduction

La PME SMARTTECH veut un système d'information cohérent autour d'un partage de fichiers. Ce TP assemble DHCP, DNS, SSH, bureau à distance et partage SMB sur trois machines virtuelles, puis prouve par des commandes et des tests que chaque exigence du sujet est respectée.

Exigences clés : Kea réserve 192.168.56.50 à cli-linux et n'écoute jamais sur la carte Internet ; le DNS résout la zone et les alias **fichiers** et **bureau** ; SSH n'accepte que les clés ; RDP et noVNC passent par bureau.glsi.lan ; un partage Windows est monté durablement sur cli-linux ; Samba sert projets, direction et homes en SMB3 signé, chiffrement exigé sur direction, sans accès invité. Une matrice de droits (YAML), un script idempotent et une commande de test unique complètent le tout.

Sur les captures, les encadrés rouges signalent la ligne ou la valeur à regarder pour valider l'exigence concernée.

Aucun mot de passe n'apparaît dans les captures ni dans ce rapport : les mots de passe sont saisis sans écho, lus dans une variable d'environnement, ou masqués dans les fichiers montrés.


# II. Architecture et environnement

srv est le serveur : une carte vers Internet (mode Shared d'UTM, 192.168.64.3) et une carte Host Only (192.168.56.10). cli-linux, sur le seul réseau Host Only, reçoit 192.168.56.50 par DHCP. PC-WIN est le poste Windows 11, en 192.168.56.1 sur le même réseau.

Deux écarts avec le sujet, dus au fonctionnement d'UTM (le logiciel de machines virtuelles du Mac). Le sujet demande une carte en pont (bridge) sur srv : nous utilisons le mode Shared d'UTM, qui donne aussi l'accès à Internet. PC-WIN a de même une seconde carte en mode Shared (192.168.64.12) en plus de sa carte Host Only. La règle absolue est respectée : Kea n'écoute que sur la carte Host Only (enp0s2).

```
                +--------------------------------+
                |  Internet (UTM, mode Shared)   |
                +---------------+----------------+
                                | enp0s1 : 192.168.64.3
                +---------------+----------------+
                | srv (Ubuntu, ARM64)            |
                | Kea, BIND9, SSH, xrdp,         |
                | TigerVNC, noVNC, Samba         |
                | enp0s2 : 192.168.56.10         |
                +---------------+----------------+
                                |
      reseau Host Only 192.168.56.0/24
     +--------------------------+-------------------------+
     |                                                    |
+----+-----------------+                  +---------------+------+
| cli-linux (Ubuntu)   |                  | PC-WIN (Windows 11)  |
| 192.168.56.50 (DHCP) |                  | 192.168.56.1         |
| client SMB, SSH      |                  | partage Direction    |
+----------------------+                  +----------------------+
```

*Figure 1 : architecture du TP.*

Le choix d'un réseau Host Only pour tous les services du TP garantit qu'aucun d'eux n'est exposé vers Internet. Seul srv garde une carte reliée à Internet, utilisée pour installer les paquets.

![Figure 2](captures/fig02.jpg)

*Figure 2 : configuration réseau de srv : enp0s1 (192.168.64.3, Internet) et enp0s2 fixée à 192.168.56.10/24 avec netplan.*

Avant de modifier la configuration réseau, Kea et BIND, nous avons sauvegardé les dossiers concernés pour pouvoir revenir en arrière.

![Figure 3](captures/fig03.jpg)

*Figure 3 : sauvegarde de /etc/netplan, /etc/kea et /etc/bind avant modification.*


# III. Travail réalisé


## III.1. Méthode

Chaque service est traité de la même façon : on décrit ce qui est configuré et pourquoi, on vérifie le résultat avec une commande, puis on garde une capture comme preuve. Les parties III.1.1 à III.1.12 suivent l'ordre de la mise en place.


### III.1.1. DHCP avec Kea

Kea stocke ses baux dans MySQL. La configuration finale (mot de passe remplacé par des étoiles) écoute sur **enp0s2 uniquement**, sert 192.168.56.0/24 avec une plage .100 à .150, réserve 192.168.56.50 pour la MAC de cli-linux et distribue le DNS 192.168.56.10 et le domaine glsi.lan.

![Figure 4](captures/fig04.jpg)

*Figure 4 : kea-dhcp4.conf (mot de passe masqué avec sed avant affichage).*

La commande utilisée pour masquer le mot de passe avant de montrer le fichier remplace la valeur du champ password par trois étoiles : `sed -E 's/("password": *")[^"]*/\1***/'`.

Le journal de Kea prouve qu'il ne répond que sur la carte Host Only : chaque paquet reçu ou envoyé mentionne l'interface enp0s2, et l'adresse attribuée à cli-linux est bien 192.168.56.50.

![Figure 5](captures/fig05.jpg)

*Figure 5 : journal de Kea : écoute sur enp0s2 seulement, bail de 192.168.56.50 renouvelé.*

Côté client, cli-linux ne possède qu'une adresse, celle de la réservation.

![Figure 6](captures/fig06.jpg)

*Figure 6 : cli-linux : une seule adresse IPv4, 192.168.56.50/24.*


### III.1.2. DNS avec BIND9

BIND9 sert la zone directe glsi.lan et la zone inverse 192.168.56.in-addr.arpa. Il n'écoute que sur le loopback et sur 192.168.56.10, il est donc invisible depuis la carte Internet.

![Figure 7](captures/fig07.jpg)

*Figure 7 : named.conf.options : écoute limitée à 127.0.0.1 et 192.168.56.10.*

![Figure 8](captures/fig08.jpg)

*Figure 8 : named.conf.local : déclaration de la zone glsi.lan.*

Les fichiers de zone sont validés par named-checkconf et named-checkzone avant le rechargement du service.

![Figure 9](captures/fig09.jpg)

*Figure 9 : validation de la configuration et de la zone.*

Résolution depuis srv, avec dig directement sur le serveur 192.168.56.10 :

![Figure 10](captures/fig10.jpg)

*Figure 10 : dig srv.glsi.lan.*

![Figure 11](captures/fig11.jpg)

*Figure 11 : dig en résultat court : noms de la zone, alias fichiers et bureau (CNAME vers srv), résolutions inverses.*


#### Résolution depuis Windows et règle NRPT

Windows ne connaît pas le DNS du TP. La règle NRPT (Name Resolution Policy Table) envoie à 192.168.56.10 toutes les requêtes finissant par .glsi.lan, sans toucher aux autres.

```bash
Add-DnsClientNrptRule -Namespace ".glsi.lan" -NameServers "192.168.56.10"
Clear-DnsClientCache
```

![Figure 12](captures/fig12.jpg)

*Figure 12 : création de la règle NRPT et vidage du cache DNS.*

![Figure 13](captures/fig13.jpg)

*Figure 13 : vérification avec Get-DnsClientNrptRule.*

![Figure 14](captures/fig14.jpg)

*Figure 14 : Resolve-DnsName srv.glsi.lan depuis Windows.*

![Figure 15](captures/fig15.jpg)

*Figure 15 : Resolve-DnsName cli-linux.glsi.lan depuis Windows.*

![Figure 16](captures/fig16.jpg)

*Figure 16 : l'alias bureau.glsi.lan est un CNAME vers srv.glsi.lan.*


### III.1.3. SSH par clé uniquement

Chaque client génère une paire de clés ed25519 (courbe elliptique moderne, clés courtes et robustes). La clé publique est copiée sur srv avec ssh-copy-id. Les connexions suivantes n'utilisent plus de mot de passe.

![Figure 17](captures/fig17.jpg)

*Figure 17 : cli-linux : génération de la clé, copie vers srv, première connexion par clé (commande hostname qui répond srv).*

Depuis Windows, la même opération se fait avec ssh-keygen puis en envoyant la clé publique dans le fichier authorized_keys de srv.

![Figure 18](captures/fig18.jpg)

*Figure 18 : PC-WIN : génération de la clé ed25519.*

![Figure 19](captures/fig19.jpg)

*Figure 19 : PC-WIN : envoi de la clé publique vers srv.*

La configuration serveur est dans /etc/ssh/sshd_config.d/10-glsi.conf : mot de passe et connexion root interdits. sshd -T affiche la configuration réellement appliquée.

![Figure 20](captures/fig20.jpg)

*Figure 20 : sshd -t (syntaxe correcte) puis sshd -T : mot de passe désactivé, clé activée, root interdit.*

![Figure 21](captures/fig21.jpg)

*Figure 21 : extrait du fichier 10-glsi.conf.*

Preuve de refus : on force le client à n'essayer que le mot de passe. Les deux clients reçoivent *Permission denied (publickey)*.

![Figure 22](captures/fig22.jpg)

*Figure 22 : cli-linux : connexion par mot de passe refusée.*

![Figure 23](captures/fig23.jpg)

*Figure 23 : PC-WIN : connexion par mot de passe refusée.*


### III.1.4. Bureau à distance (RDP) et noVNC

Pour le bureau à distance, srv exécute xrdp avec une session XFCE (bureau léger). L'utilisateur xrdp est ajouté au groupe ssl-cert pour lire le certificat, et le fichier .xsession lance xfce4-session. Le paquet novnc est installé dans la foulée.

![Figure 24](captures/fig24.jpg)

*Figure 24 : installation et configuration de xrdp, puis installation de noVNC.*

Depuis Windows, on se connecte avec le client Bureau à distance en tapant le nom **bureau.glsi.lan**, ce qui passe par l'alias DNS puis arrive sur srv.

![Figure 25](captures/fig25.jpg)

*Figure 25 : client Bureau à distance de Windows, ordinateur : bureau.glsi.lan.*

![Figure 26](captures/fig26.jpg)

*Figure 26 : fenêtre de connexion xrdp (le mot de passe saisi est masqué).*

![Figure 27](captures/fig27.jpg)

*Figure 27 : bureau XFCE de srv affiché dans la fenêtre bureau.glsi.lan.*

Pour noVNC, TigerVNC fournit le bureau (écran :1, port 5901 local) et websockify le publie en WebSocket sur le port 6080. Le mot de passe VNC est créé avec vncpasswd, jamais écrit dans un fichier. Un service systemd lance la passerelle.

![Figure 28](captures/fig28.jpg)

*Figure 28 : websockify présent et création du mot de passe VNC (saisie masquée).*

![Figure 29](captures/fig29.jpg)

*Figure 29 : service systemd noVNC.*

Les ports à l'écoute montrent que TigerVNC n'écoute que sur 127.0.0.1 (donc invisible du réseau), alors que xrdp (3389) et websockify (6080) sont joignables. Leur exposition est limitée au réseau Host Only par le pare-feu (partie III.1.9).

![Figure 30](captures/fig30.jpg)

*Figure 30 : ss -tlnp : 3389 (xrdp), 5901 (TigerVNC, local), 6080 (websockify).*

Depuis le navigateur de PC-WIN : page de connexion noVNC, puis bureau.

![Figure 31](captures/fig31.jpg)

*Figure 31 : noVNC sur http://bureau.glsi.lan:6080 : page d'accueil.*

![Figure 32](captures/fig32.jpg)

*Figure 32 : noVNC : session du bureau de srv.*


### III.1.5. Partage Windows « Direction »

setup-direction.ps1 prépare le partage sur PC-WIN, en administrateur. Il ne contient aucun mot de passe : celui de dg est demandé par Read-Host -AsSecureString, sans affichage.

![Figure 33](captures/fig33.jpg)

*Figure 33 : contenu de setup-direction.ps1.*

Il crée le groupe Direction et l'utilisateur dg, le dossier C:\Partages\Direction avec ses droits NTFS (icacls), désactive SMB1, exige la signature, crée le partage chiffré et ouvre le port 445 au seul réseau 192.168.56.0/24.

![Figure 34](captures/fig34.jpg)

*Figure 34 : exécution du script : partage prêt, accès du groupe Direction.*

![Figure 35](captures/fig35.jpg)

*Figure 35 : SMB1 désactivé, signature exigée, chiffrement du partage actif, droits NTFS.*

![Figure 36](captures/fig36.jpg)

*Figure 36 : membres du groupe Direction : dg.*

Pour que cli-linux joigne PC-WIN par son nom, la carte Host Only de Windows porte l'adresse fixe 192.168.56.1, enregistrée dans le DNS (pc-win.glsi.lan).

![Figure 37](captures/fig37.jpg)

*Figure 37 : adresses IPv4 de PC-WIN : 192.168.56.1 sur la carte Host Only.*


### III.1.6. Montage permanent sur cli-linux

cli-linux monte le partage par le nom pc-win.glsi.lan. Les identifiants sont dans un fichier lisible par root seul, référencé par l'option credentials de /etc/fstab : aucun mot de passe dans fstab ni dans l'historique.

![Figure 38](captures/fig38.jpg)

*Figure 38 : fichier d'identifiants /etc/samba-direction.cred (mot de passe masqué).*

![Figure 39](captures/fig39.jpg)

*Figure 39 : droits du fichier : -rw------- root root ; le service dhcpcd est désactivé (voir III.2.2).*

L'option uid=1000 donne la propriété des fichiers montés à l'utilisateur soso. Nous vérifions cet identifiant plutôt que de le supposer.

![Figure 40](captures/fig40.jpg)

*Figure 40 : id -u soso : 1000.*

Options de la ligne fstab : vers=3.1.1 (version SMB), seal (chiffrement), uid, gid, file_mode, dir_mode (droits côté Linux), _netdev et nofail (le démarrage n'attend pas le réseau), x-systemd.automount (montage au premier accès).

![Figure 41](captures/fig41.jpg)

*Figure 41 : /etc/fstab : ligne du partage Direction (encadrée).*

Après redémarrage, le dossier est vu comme un point de montage automatique, qui devient un vrai montage CIFS au premier accès. Un fichier créé depuis Linux apparaît ensuite sur Windows.

![Figure 42](captures/fig42.jpg)

*Figure 42 : contenu de /mnt/direction et mount : système autofs en attente.*

![Figure 43](captures/fig43.jpg)

*Figure 43 : création d'un fichier depuis cli-linux.*

![Figure 44](captures/fig44.jpg)

*Figure 44 : le même fichier visible dans C:\Partages\Direction sur PC-WIN.*


### III.1.7. Samba sur srv

Samba est installé avec le client smbclient et les outils d'ACL (acl).

![Figure 45](captures/fig45.jpg)

*Figure 45 : installation de samba, smbclient et acl.*

Le fichier smb.conf est installé par le script de provisionnement. Chaque paramètre a une raison :

**interfaces = lo enp0s2** avec **bind interfaces only** : écoute limitée au réseau Host Only. **disable netbios** et **smb ports = 445** : pas de port 139. **server min protocol = SMB3_00** et **server signing = mandatory** : SMB 3 signé. **map to guest = Never** et **restrict anonymous = 2** : aucun invité. **ntlm auth = ntlmv2-only** : pas d'authentification faible. Sur direction, **server smb encrypt = required** impose le chiffrement. homes n'est visible que par son propriétaire (**valid users = %S**).

![Figure 46](captures/fig46.jpg)

*Figure 46 : smb.conf (début du fichier).*

![Figure 47](captures/fig47.jpg)

*Figure 47 : version de Samba et paramètres effectifs (testparm).*

![Figure 48](captures/fig48.jpg)

*Figure 48 : testparm filtré : protocole minimum, signature, chiffrement, interfaces.*

![Figure 49](captures/fig49.jpg)

*Figure 49 : service smbd actif et activé au démarrage.*

Après un redémarrage de smbd, le port 445 n'est ouvert que sur l'adresse Host Only, le loopback et l'IPv6 de la carte Host Only. Il n'y a pas de port 139.

![Figure 50](captures/fig50.jpg)

*Figure 50 : ss -tlnp : smbd écoute sur 192.168.56.10:445, 127.0.0.1:445 et IPv6.*


### III.1.8. Matrice de droits et script idempotent

spec/matrice-droits.yaml est la source unique : groupes (glsi, direction), utilisateurs (bouki et toto dans glsi, dg dans glsi et direction) et partages. Le script de provisionnement et les tests la lisent avec yq.

![Figure 51](captures/fig51.jpg)

*Figure 51 : spec/matrice-droits.yaml.*

scripts/provision.sh (bash) crée ce qui manque sans toucher à l'existant (idempotence). Il s'arrête à la première erreur, exige sudo, installe smb.conf après contrôle par testparm, puis crée groupes, utilisateurs, comptes Samba, dossiers et ACL (droits fins). Les mots de passe de test viennent de GLSI_TEST_PASSWORD ou sont demandés sans écho. Il finit par un redémarrage de smbd, nécessaire pour appliquer les interfaces d'écoute.

![Figure 52](captures/fig52.jpg)

*Figure 52 : provision.sh : vérifications, installation de smb.conf, groupes, utilisateurs, comptes Samba et ACL des partages.*

![Figure 53](captures/fig53.jpg)

*Figure 53 : fin du script : activation puis redémarrage de smbd.*

Les scripts et le dossier du TP sont copiés sur srv puis sur cli-linux avec scp (le client passe par srv avec l'option -J, car cli-linux n'a pas de lien direct avec le Mac).

![Figure 54](captures/fig54.jpg)

*Figure 54 : envoi du dossier du TP vers srv.*

![Figure 55](captures/fig55.jpg)

*Figure 55 : envoi vers cli-linux en passant par srv (option -J).*

Le mot de passe de test est lu sans écho, puis transmis avec `sudo --preserve-env=GLSI_TEST_PASSWORD` (sudo efface l'environnement par défaut). Lancé deux fois, le script ne crée plus rien la seconde fois et retourne 0 : il est idempotent.

Premier lancement : tout est créé. Deuxième lancement : seulement « present » et « ACL a jour », code de retour 0.

![Figure 56](captures/fig56.jpg)

*Figure 56 : premier lancement (éléments créés), deuxième lancement (rien à créer), code de retour 0.*

Une fois le dossier à jour sur srv, la même vérification est refaite avec le script final : les deux exécutions sont identiques et se terminent par le code 0.

![Figure 57](captures/fig57.jpg)

*Figure 57 : deux exécutions successives du script final, puis code de retour 0.*

Le résultat est ensuite contrôlé avec getent (groupes), pdbedit (comptes Samba) et getfacl (ACL).

![Figure 58](captures/fig58.jpg)

*Figure 58 : getent group et pdbedit -L : glsi = bouki, toto, dg ; direction = dg.*

![Figure 59](captures/fig59.jpg)

*Figure 59 : getfacl sur projets et ls -ld : groupe glsi en rwx, other sans droit, bit setgid.*


### III.1.9. Sécurité : pare-feu, refus et sessions

UFW refuse tout par défaut. Sont autorisés : SSH sur les deux cartes, puis DNS, DHCP, SMB, RDP et noVNC sur enp0s2 seulement. Le port 5901 n'est pas ouvert.

![Figure 60](captures/fig60.jpg)

*Figure 60 : configuration puis état d'UFW.*

Preuves de refus faites depuis cli-linux : l'accès anonyme est refusé (NT_STATUS_ACCESS_DENIED), un client limité à SMB2 est refusé (NT_STATUS_NOT_SUPPORTED, car le minimum est SMB3), alors que dg accède à direction avec son compte.

![Figure 61](captures/fig61.jpg)

*Figure 61 : refus de l'invité, refus de SMB2, accès autorisé de dg.*

Pour voir ce que Samba négocie réellement, une session dg est gardée ouverte et smbstatus est lancé sur srv. Il montre SMB 3.1.1 avec signature AES-128-GMAC, et pour le service direction un chiffrement AES-128-GCM.

![Figure 62](captures/fig62.jpg)

*Figure 62 : smbstatus : session de dg depuis 192.168.56.50, SMB3_11, chiffrement du partage direction.*


### III.1.10. Preuve par capture réseau (tcpdump)

Preuve avant/après : on envoie un fichier contenant MARQUEUR-SECRET-GLSI-2026 vers direction pendant que tcpdump capture le port 445, puis strings cherche le marqueur. Trouvé : trafic en clair. Absent : trafic chiffré.

Il faut les outils tcpdump et strings, et lancer tcpdump avec -Z root pour qu'il puisse écrire dans /tmp malgré la protection du système (protected_regular).

![Figure 63](captures/fig63.jpg)

*Figure 63 : tcpdump et strings présents sur cli-linux.*

Étape « avant » : nous désactivons volontairement le chiffrement sur direction (server smb encrypt = off) et nous rechargeons la configuration.

![Figure 64](captures/fig64.jpg)

*Figure 64 : section direction avec le chiffrement désactivé pour le test.*

![Figure 65](captures/fig65.jpg)

*Figure 65 : rechargement de la configuration de Samba.*

Résultat avant : la phrase est retrouvée dans la capture (valeur 1). Le contenu du fichier circulait donc en clair.

![Figure 66](captures/fig66.jpg)

*Figure 66 : capture avant : strings trouve le marqueur (1).*

Étape « après » : nous rétablissons la configuration d'origine (chiffrement exigé), nous la rechargeons, nous vérifions la ligne 31 de smb.conf, puis nous refaisons la même capture.

![Figure 67](captures/fig67.jpg)

*Figure 67 : smb.conf d'origine réinstallé, rechargé, chiffrement exigé.*

Résultat après : la phrase n'apparaît plus (valeur 0). Le trafic est chiffré.

![Figure 68](captures/fig68.jpg)

*Figure 68 : capture après : strings ne trouve plus le marqueur (0).*


### III.1.11. Tests automatiques

Une seule commande depuis cli-linux, tests/run-tests.sh, demande le mot de passe sans écho puis vérifie : DHCP, DNS, SSH, ports ouverts et fermés (139), droits de chaque utilisateur sur chaque partage (générés depuis le YAML), accès invité et chiffrement. Le code de retour vaut 0 si tout passe, 1 sinon.

![Figure 69](captures/fig69.jpg)

*Figure 69 : résultat complet : 41 tests réussis.*

![Figure 70](captures/fig70.jpg)

*Figure 70 : fin de l'exécution, code de retour 0.*


#### Test volontairement cassé

Pour montrer que les tests détectent vraiment une erreur, nous retirons toto du groupe glsi sur srv, puis nous relançons les tests.

![Figure 71](captures/fig71.jpg)

*Figure 71 : suppression de toto du groupe glsi.*

![Figure 72](captures/fig72.jpg)

*Figure 72 : le test échoue : toto sur projets, attendu rw, obtenu none.*

![Figure 73](captures/fig73.jpg)

*Figure 73 : 40 réussis, 1 échoué, code de retour 1.*

La réparation consiste simplement à relancer le script de provisionnement, qui réajoute toto au groupe grâce au YAML. Les tests repassent ensuite à 41 réussis.

![Figure 74](captures/fig74.jpg)

*Figure 74 : provision.sh relancé : toto est de nouveau dans glsi.*


### III.1.12. Remise en état du poste Windows

En fin de TP, PC-WIN doit être remis en état. reset-direction.ps1 supprime le partage, la règle de pare-feu, dg, le groupe Direction, le dossier, la règle NRPT et l'adresse 192.168.56.1, puis affiche Get-SmbShare. Il ne plante pas si un élément a déjà disparu.

![Figure 75](captures/fig75.jpg)

*Figure 75 : contenu de reset-direction.ps1.*

Il est exécuté à la fin de la démonstration devant l'enseignant. Résultat attendu : Get-SmbShare ne liste plus que les partages administratifs par défaut.


## III.2. Problèmes rencontrés

Chaque problème est montré par la capture de son symptôme. Les corrections suivent en III.3, dans le même ordre.


### III.2.1. Adresse de PC-WIN sur la mauvaise carte

192.168.56.1 avait été mise sur Ethernet 2 (réseau Shared) au lieu d'Ethernet (Host Only). Elle est restée invalide, et cli-linux ne pouvait plus monter le partage.

![Figure 76](captures/fig76.jpg)

*Figure 76 : 192.168.56.1 sur Ethernet 2 : état Tentative, puis Invalid.*

![Figure 77](captures/fig77.jpg)

*Figure 77 : montage impossible : erreur de connexion vers le serveur Windows.*


### III.2.2. Deux adresses sur cli-linux

cli-linux avait 192.168.56.50 et aussi 192.168.56.101.

![Figure 78](captures/fig78.jpg)

*Figure 78 : deux adresses : .50 (réservation) et .101.*


### III.2.3. Samba à l'écoute sur toutes les interfaces

Après le premier provisionnement, smbd écoutait sur 0.0.0.0 (ports 139 et 445), contre l'exigence d'une écoute limitée au réseau Host Only.

![Figure 79](captures/fig79.jpg)

*Figure 79 : écoute sur 0.0.0.0, ports 139 et 445.*


### III.2.4. Un test de chiffrement qui ne prouvait rien

Avec « client smb encrypt=off », la connexion réussit quand même (encadré) : ce test ne prouve rien.

![Figure 80](captures/fig80.jpg)

*Figure 80 : connexion réussie malgré client smb encrypt=off.*


### III.2.5. Un second serveur DHCP sur le réseau Host Only

Après redémarrage, cli-linux avait 192.168.128.3 (figure 81), hors du réseau du TP, avec une passerelle égale à sa propre adresse et aucun DNS (figure 82) : ce ne sont pas les options de Kea. La capture du trafic DHCP (figure 83) montre que la réponse vient de 192.168.128.1, le DHCP intégré au réseau Host Only par défaut d'UTM, qui répond avant Kea.

![Figure 81](captures/fig81.jpg)

*Figure 81 : cli-linux reçoit 192.168.128.3, hors du réseau du TP.*

![Figure 82](captures/fig82.jpg)

*Figure 82 : passerelle égale à sa propre adresse, aucun DNS reçu.*

![Figure 83](captures/fig83.jpg)

*Figure 83 : demande DHCP envoyée à 192.168.128.1, qui répond : ce n'est pas Kea.*


## III.3. Résolution des problèmes


### III.3.1. Adresse de PC-WIN sur la mauvaise carte

192.168.56.1 est fixée sur Ethernet (Host Only), et Ethernet 2 reste en DHCP (figure 84). cli-linux résout alors pc-win.glsi.lan et le partage est monté en cifs, fichier depuis-linux.txt visible (figure 85).

![Figure 84](captures/fig84.jpg)

*Figure 84 : PC-WIN : 192.168.56.1/24 sur Ethernet (Host Only), état Preferred.*

![Figure 85](captures/fig85.jpg)

*Figure 85 : cli-linux : pc-win.glsi.lan résolu, partage Direction monté en cifs et lisible.*


### III.3.2. Deux adresses sur cli-linux

Un second client DHCP, dhcpcd, tournait en parallèle. Il est désactivé et le bail en trop supprimé de la base de Kea : cli-linux n'a plus que 192.168.56.50 (figure 86). Kea montre le cycle DISCOVER, OFFER, REQUEST, ACK (figure 87) et un seul bail en base (figure 88).

![Figure 86](captures/fig86.jpg)

*Figure 86 : dhcpcd désactivé et inactif, une seule adresse IPv4 (192.168.56.50).*

![Figure 87](captures/fig87.jpg)

*Figure 87 : journal de Kea : DISCOVER, OFFER, REQUEST puis ACK vers 192.168.56.50.*

![Figure 88](captures/fig88.jpg)

*Figure 88 : base de Kea : un seul bail, 192.168.56.50.*


### III.3.3. Samba à l'écoute sur toutes les interfaces

Un rechargement ne change pas les sockets déjà ouvertes : le script finit désormais par un redémarrage de smbd. ss montre 192.168.56.10, le loopback et l'IPv6 de enp0s2, sans port 139 (figure 50).


### III.3.4. Un test de chiffrement qui ne prouvait rien

Deux preuves solides le remplacent : server smb encrypt = required lu avec testparm, et la comparaison tcpdump avant (marqueur lisible, figure 66) et après (illisible, figure 68).


### III.3.5. Un second serveur DHCP sur le réseau Host Only

Le DHCP du réseau Host Only par défaut d'UTM ne se coupe pas. Nous avons créé un réseau hôte personnalisé, Network 0 (figure 89), sans DHCP, ce que UTM indique lui-même (figure 90), et l'avons affecté à la carte Host Only des trois machines. Il faut démarrer srv avant cli-linux pour que Kea soit prêt. cli-linux reçoit de nouveau 192.168.56.50 (figure 86) avec le DNS de Kea (figure 91).

![Figure 89](captures/fig89.jpg)

*Figure 89 : réglages de UTM, onglet Réseau : Network 0 et son UUID (Universally Unique Identifier).*

![Figure 90](captures/fig90.jpg)

*Figure 90 : carte Host Only de cli-linux sur Network 0 : « No DHCP will be provided by UTM ».*

![Figure 91](captures/fig91.jpg)

*Figure 91 : cli-linux : serveur DNS reçu 192.168.56.10, fourni par Kea.*


# IV. Conclusion

Les trois machines forment un ensemble cohérent : adressage et noms automatiques, administration par clés SSH, bureau par RDP et navigateur, partage Windows monté durablement sur Linux et serveur Samba durci aux droits décrits dans un seul fichier. Chaque exigence est prouvée par une capture ou un test, et la commande de test reste vraie après redémarrage.

Nous retenons : une source unique (le YAML) dont tout dérive, vérifier l'état réel (ss, testparm, smbstatus) plutôt que supposer, et prouver un chiffrement par une capture réseau plutôt que par un paramètre.
