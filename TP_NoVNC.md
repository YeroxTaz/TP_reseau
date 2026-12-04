# TP NoVNC

**TP : Mise en Place d'un Accès noVNC pour le Contrôle à Distance via un Navigateur Web**

**Étape 1 : installation du Serveur VNC et de noVNC**

**1. Mise à jour du système**

Mettre à jour la liste des paquets, puis installer les mises à jour

![](images/TP_NoVNC/p1_1.png)

**2. Installation du Serveur VNC**

![](images/TP_NoVNC/p1_2.png)

TigerVNC déjà installé au niveau du TP précèdent.

**3. Installation de noVNC**

Installer git

![](images/TP_NoVNC/p1_3.png)

Cloner le dépôt noVNC depuis GitHub dans le répertoire /opt/ (dossier des logiciels ajoutés à la main)

![](images/TP_NoVNC/p2_1.png)

Entrer dans le dossier noVNC et liste son contenu :

![](images/TP_NoVNC/p2_2.png)

**4. Installation de Websockify**

Installer pip (gestionnaire de paquets Python)

![](images/TP_NoVNC/p2_3.png)

Problème rencontré :

![](images/TP_NoVNC/p2_4.png)

Ce problème apparait car Ubuntu récent protège les paquets Python du système (erreur externally-managed-environment) et refuse le « pip3 install global ».

Résolution du problème :

A la place, on peut utiliser « apt install websockify ». Après avoir désinstaller pip3 et supprimer les dépendances devenues inutiles.

![](images/TP_NoVNC/p3_1.png)

![](images/TP_NoVNC/p3_2.png)

Alternative qui marche sur Ubuntu récent :

![](images/TP_NoVNC/p3_3.png)

![](images/TP_NoVNC/p3_4.png)

**Étape 2 : Configuration du Serveur VNC**

1. Lancer une session VNC

![](images/TP_NoVNC/p3_5.png)

2. Configurer le fichier xstartup

![](images/TP_NoVNC/p3_6.png)

« unset SESSION_MANAGER » et « unset DBUS_SESSION_BUS_ADDRESS » pour la suppression des variables de la session SSH qui font planter XFCE.

Rendre le fichier exécutable :

![](images/TP_NoVNC/p4_1.png)

3. Redémarrer la session VNC

![](images/TP_NoVNC/p4_2.png)

-localhost yes : écoute seulement dans la VM

-geometry 1280x720 : taille de l'écran en pixels.

**Étape 3 : Lancer noVNC et Configurer le Service Web**

1. Lancer Websockify pour le Tunneling

Depuis le dossier de noVNC :

![](images/TP_NoVNC/p4_3.png)

./utils/novnc_proxy : script qui lance websockify et sert la page web noVNC.

--vnc localhost:5901 : adresse du serveur VNC à joindre, dans la VM sur le port 5901.

2. Accéder à noVNC via le Navigateur

Problème rencontré :

![](images/TP_NoVNC/p5_1.png)

Cause :

Depuis macOS Sequoia, chaque application a besoin d'une autorisation pour parler aux machines du réseau local. Sans elle, le navigateur reçoit exactement cette erreur alors que le Terminal marche.

Résolution du problème :

Réglages Système, puis Confidentialité et sécurité, puis Réseau local, et active Google Chrome (ou Safari). Redémarre le navigateur.

![](images/TP_NoVNC/p5_2.png)

![](images/TP_NoVNC/p5_3.png)

Et finalement on obtient le résultat voulu :

![](images/TP_NoVNC/p6_1.png)

**Étape 5 : Sécuriser la Connexion avec un Tunnel SSH (Optionnel)**

1. **Sur la machine cliente (macOS), Créer le tunnel vers le port 6080 de la VM**

![](images/TP_NoVNC/p6_2.png)

2. **Accédez à noVNC via un navigateur en utilisant l'adresse suivante :** http://localhost:6080/vnc.html

![](images/TP_NoVNC/p7_1.png)

**Étape 6 : Tests et Vérification**

1. **Connexion**

   Se connecter au serveur noVNC à partir d'un navigateur et testez les fonctionnalités.

![](images/TP_NoVNC/p7_2.png)

2. **Stabilité du Service**

   Après sudo reboot (redemarrage), vncserver -list est vide et le port 6080 n'écoute plus, les deux services doivent être relancés à la main.

   Donc les services VNC et noVNC ne démarrent pas automatiquement.

3. **Questions de Réflexion**

1. Utilité de websockify

Navigateur ne parle pas TCP (Transmission Control Protocol) brut. Il parle HTTP (HyperText Transfer Protocol) et WebSocket (canal bidirectionnel toujours ouvert).

Serveur VNC (Virtual Network Computing) parle RFB (Remote Framebuffer) sur TCP.

Websockify = traducteur WebSocket vers TCP, et inversement. Il sert aussi la page noVNC.

2. noVNC contre clients VNC standards

noVNC : dans le navigateur (JavaScript, HTML5), rien à installer, passe par websockify.

Client standard (RealVNC, TigerVNC Viewer) : logiciel à installer, RFB direct sur TCP, pas de websockify.

3. noVNC contre application native

Avantages : zéro installation, marche sur tout appareil avec navigateur, un seul port (6080).

Inconvénients : websockify en plus à maintenir, moins fluide, pas chiffré par défaut (HTTP sans certificat, d'où le tunnel SSH), copier-coller et touches spéciales limités, port 6080 exposé sur le réseau.
