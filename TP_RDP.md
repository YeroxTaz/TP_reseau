## Partie 1 : Activer le Bureau à Distance sur le Serveur Windows

Le Bureau à distance utilise le protocole RDP (Remote Desktop Protocol, protocole de bureau à distance) : l'écran, le clavier et la souris d'une machine sont pilotés depuis une autre, par le réseau.

1. Vérification de la Version de Windows :

Un ordinateur Windows ne peut recevoir une connexion RDP que dans les éditions Professionnel, Entreprise ou Éducation, pas en édition Famille. L'encadré montre Windows 11 Professionnel : la machine peut donc faire office de serveur RDP.

![](images/TP_RDP/p1_1.png)

2. Activer le Bureau à Distance :

Dans Système > Bureau à distance, l'interrupteur est placé sur « Activé » (encadré). Cela démarre le service d'écoute RDP, par défaut sur le port TCP (Transmission Control Protocol) 3389. Le « Nom du PC » affiché sous l'interrupteur est celui qu'un client peut utiliser pour se connecter.

![](images/TP_RDP/p1_2.png)

3. Configurer l'Accès des Utilisateurs :

Seuls les membres du groupe Administrateurs et les comptes ajoutés ici peuvent ouvrir une session à distance. Le compte de la liste (premier encadré) est celui qui servira à se connecter ; le bouton « Add... » (second encadré) permet d'en ajouter d'autres.

![](images/TP_RDP/p2_1.png)

4. Vérifier les Paramètres du Pare-feu :

Le pare-feu Windows bloque les connexions entrantes qui ne sont pas autorisées. Les deux cases « Remote Desktop » et « Remote Desktop (WebSocket) » sont cochées pour les profils Private (réseau de confiance) et Public (réseau non fiable) : la connexion est donc acceptée quel que soit le type de réseau.

![](images/TP_RDP/p3_1.png)

Dans la console avancée, les règles entrantes (Inbound Rules) du groupe Remote Desktop sont toutes activées (« Enabled : Yes ») et en action « Allow » (autoriser). Les règles « User Mode » TCP-In et UDP-In (User Datagram Protocol) laissent passer le trafic RDP lui-même.

![](images/TP_RDP/p3_2.png)

## Partie 3 : Connexion au Serveur RDP depuis un Client Linux

Le client est une machine virtuelle Ubuntu dans VirtualBox. Remmina est le logiciel qui ouvre la connexion RDP.

1. Installer un Client RDP (Remmina ou FreeRDP) :

La commande `sudo apt install remmina-plugin-rdp -y` installe le module RDP de Remmina. `sudo` donne les droits administrateur, `apt install` installe le paquet, et `-y` répond « oui » aux confirmations. Les dépendances, dont `libfreerdp-client3-3` (la bibliothèque FreeRDP qui parle le protocole), sont ajoutées automatiquement.

![](images/TP_RDP/p4_1.png)

2. Lancer Remmina et Configurer la Connexion :

Quatre champs sont à remplir (encadrés) : le protocole « RDP », le serveur (adresse IP, Internet Protocol, du Windows), le nom d'utilisateur du compte autorisé en Partie 1, et son mot de passe. Le mot de passe reste masqué par des points.

![](images/TP_RDP/p5_1.png)

3. Tester la Connexion :

Le profil « Connexion rapide » apparaît dans la liste avec l'adresse du serveur et le protocole RDP (premier encadré). Windows indique qu'un autre utilisateur est déjà connecté et demande s'il faut continuer (second encadré) : accepter déconnecte cette personne. Ce message prouve que le serveur répond bien.

![](images/TP_RDP/p6_1.png)

## Partie 4 : Activation du service RDP sous VirtualBox pour accès à une machine

Ici, le sens est inversé : VirtualBox expose lui-même l'écran de la machine virtuelle Ubuntu avec son serveur d'affichage distant (VRDE, VirtualBox Remote Display Extension), et on s'y connecte depuis Windows.

Dans les paramètres de la machine > Affichage > Bureau à distance, on coche « Activer le serveur » et on choisit le port 3390 (encadrés). Le port 3390 évite le conflit avec le 3389 déjà utilisé par le RDP de Windows. La méthode d'authentification « Aucune » ne demande aucun mot de passe à ce niveau : elle convient pour un test local, pas pour une machine accessible depuis Internet.

![](images/TP_RDP/p6_2.png)

Depuis la machine Windows, on ouvre « Connexion Bureau à distance » (Remote Desktop Connection) et on saisit `127.0.0.1:3390`. `127.0.0.1` désigne la machine elle-même, et `3390` le port choisi ci-dessus.

![](images/TP_RDP/p7_1.png)

La fenêtre dont le titre affiche `127.0.0.1:3390` montre le bureau Ubuntu : la connexion fonctionne.

![](images/TP_RDP/p7_2.png)
