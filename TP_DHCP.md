1- Creer 3 machines

![](images/TP_DHCP/p1_1.png)

Serveur (Linux) :

Carte 1: *Network Mode* = **Shared Network**. C'est l'équivalent du NAT (Network Address Translation, traduction d'adresses réseau), donc Internet.

Carte2 : *Network Mode* = **Host Only**

CLIENT1 (Linux 2) et CLIENT2 (Linux 3) :

Une seule carte : Network Mode = Host Only.

2- Identifier les interfaces, fixer l'IP du serveur

MACHINE 1 : SERVEUR

Étape 1 : Vérifier les noms des cartes

![](images/TP_DHCP/p1_2.png)

Étape 2 : Donner l'IP fixe à enp0s2

Lister les fichiers netplan existants pour connaître le nom exact

![](images/TP_DHCP/p1_3.png)

Ouvrir le fichier de configuration réseau

![](images/TP_DHCP/p1_4.png)

![](images/TP_DHCP/p2_1.png)

enp0s1 : Carte NAT : reçoit son IP automatiquement, sert à accéder à Internet

enp0s2 : Carte du réseau interne : IP fixe, pas de demande DHCP

Rendre le fichier lisible uniquement par root (netplan l'exige)

![](images/TP_DHCP/p2_2.png)

Appliquer la configuration

![](images/TP_DHCP/p2_3.png)

Vérifier que enp0s2 doit avoir 192.168.10.1/24

![](images/TP_DHCP/p2_4.png)

Étape 3 : Installer et vérifier

Rafraîchir la liste des paquets

![](images/TP_DHCP/p2_5.png)

![](images/TP_DHCP/p2_6.png)

Installer les trois paquets

![](images/TP_DHCP/p2_7.png)

On peut voir que les 3 paquets sont déjà présentes. Sinon il fallait faire la commande « sudo apt install -y kea-dhcp4-server mariadb-server kea-admin ».

Étape 4 : Sauvegarder puis configurer Kea

Sauvegarder du fichier d'origine

![](images/TP_DHCP/p3_1.png)

![](images/TP_DHCP/p3_2.png)

Étape 5 : Tester, démarrer, journaliser

![](images/TP_DHCP/p3_3.png)

![](images/TP_DHCP/p3_4.png)

Suit les logs en direct :

![](images/TP_DHCP/p4_1.png)

**Étape 6 : configurer les 2 clients et vérifier**

Sur CLIENT1 puis CLIENT2 :

![](images/TP_DHCP/p4_2.png)

Couper puis rallumer la carte : elle refait un cycle DORA

![](images/TP_DHCP/p4_3.png)

Après : doit afficher une IP entre 192.168.10.100 et 192.168.10.200

![](images/TP_DHCP/p4_4.png)

On a bien 192.168.10.101

Tester la liaison avec le serveur

![](images/TP_DHCP/p4_5.png)

Afficher la passerelle reçue

![](images/TP_DHCP/p5_1.png)

Sur le SERVEUR, les baux stockés dans le fichier memfile :

![](images/TP_DHCP/p5_2.png)

**Étape 7 : préparer la base de données**

Ouvrir la console MariaDB en root

![](images/TP_DHCP/p5_3.png)

Créer la base et l'utilisateur MariaDB et son utilisateur, puis importer le schéma des tables.

![](images/TP_DHCP/p5_4.png)

Créer toutes les tables de Kea dans la base kea

![](images/TP_DHCP/p5_5.png)

Lister les tables créées

![](images/TP_DHCP/p6_1.png)

![](images/TP_DHCP/p6_2.png)

**Étape 8 : basculer Kea sur la base de données**

Objectif : remplacer le stockage memfile par MariaDB.

Sauvegarder la configuration memfile :

![](images/TP_DHCP/p6_3.png)

![](images/TP_DHCP/p7_1.png)

Tester la syntaxe

![](images/TP_DHCP/p7_2.png)

Redémarrer pour appliquer

![](images/TP_DHCP/p7_3.png)

Étape 9 : refaire un échange DHCP et prouver le stockage

Sur CLIENT1 puis CLIENT2,on redemande une IP, maintenant que les baux iront dans la base :

Client 1 :

![](images/TP_DHCP/p8_1.png)

Client 2 :

![](images/TP_DHCP/p8_2.png)

Sur le SERVEUR :

Afficher les baux enregistrés dans MariaDB

![](images/TP_DHCP/p8_3.png)
