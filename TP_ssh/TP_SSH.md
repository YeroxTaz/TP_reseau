# TP : Mise en place du protocole SSH

## 1. Installation de SSH :

![Capture 1](images/capture_01.png)

*Mise à jour de la liste des paquets sur le serveur avec `sudo apt update`, qui indique que 8 paquets peuvent être mis à jour.*

![Capture 2](images/capture_02.png)

*Exécution de `sudo apt install openssh-server` : le serveur SSH est déjà installé dans sa version la plus récente.*

![Capture 3](images/capture_03.png)

*Activation du service avec `sudo systemctl enable ssh`, qui crée les liens symboliques de démarrage automatique.*

![Capture 4](images/capture_04.png)

*Résultat de `apt policy openssh-server` : la version installée d'openssh-server est identique à la version candidate.*

![Capture 5](images/capture_05.png)

*Résultat de `netstat -anp | grep -w 22` : le port 22 est en écoute (LISTEN) en IPv4 et IPv6, avec une connexion déjà établie depuis 192.168.1.4.*

## 2. Connexion SSH depuis le client :

Le serveur est sur l’adresse 192.168.1.13 et le client sous MacOs

![Capture 6](images/capture_06.png)

![Capture 7](images/capture_07.png)

*Connexion SSH depuis le Mac vers le serveur avec `ssh tj1no@192.168.1.13` : après saisie du mot de passe, le message d'accueil d'Ubuntu s'affiche.*

## 3. Configuration des clés SSH :

![Capture 8](images/capture_08.png)

*Génération d'une paire de clés RSA sur le serveur avec `ssh-keygen -t rsa`, sans passphrase, avec enregistrement dans `/home/tj1no/.ssh/`.*

![Capture 9](images/capture_09.png)

*Résultat de `ls -a` dans le dossier personnel du serveur : le dossier caché `.ssh` est bien présent.*

![Capture 10](images/capture_10.png)

*Contenu du dossier `.ssh` du serveur : `authorized_keys`, `id_rsa` et `id_rsa.pub`.*

### Copier la clé publique du serveur sur le client

![Capture 11](images/capture_11.png)

*Envoi de la clé publique avec `scp id_rsa.pub Owner@192.168.1.4:/Users/Owner/` : l'empreinte du Mac est acceptée puis le transfert atteint 100 %.*

### 3.1 Vérification

Après l’envoi de la clé publique avec scp, l’énoncé demande de vérifier sa présence dans le dossier personnel puis de tester la connexion sans mot de passe. Or l’énoncé ne précise pas que la clé doit être placée dans le fichier ~/.ssh/authorized_keys de la machine cible. Le serveur SSH (Secure Shell) ne consulte que ce fichier pour authentifier une clé publique, donc sans cette étape le test sans mot de passe ne peut pas fonctionner.

![Capture 12](images/capture_12.png)

*Sur le Mac : la clé `id_rsa.pub` reçue est ajoutée à `~/.ssh/authorized_keys` avec `cat ... >>`, protégée par `chmod 600`, puis le fichier reçu est supprimé avec `rm -f id_rsa.pub`.*

On vérifie si la connectivité passe sans mot de passe :

![Capture 13](images/capture_13.png)

La connectivité a réussi sans mot de passe.

## 4. Tunnel ssh en ligne de commande

### Partie A : le serveur web

![Capture 14](images/capture_14.png)

*Mise à jour des paquets puis installation du serveur web Apache avec `sudo apt install apache2`.*

![Capture 15](images/capture_15.png)

*Test local du serveur web avec `curl -I http://127.0.0.1` : la réponse `HTTP/1.1 200 OK` confirme qu'Apache fonctionne.*

### Partie B : créer le tunnel

![Capture 16](images/capture_16.png)

*Création du tunnel depuis le Mac avec `ssh -L 1024:127.0.0.1:80 tj1no@192.168.1.13`, qui ouvre une session sur le serveur.*

### Partie C : tester dans le navigateur

![Capture 17](images/capture_17.png)

*Test du tunnel avec `curl -I http://localhost:1024` depuis le Mac : le serveur répond `HTTP/1.1 200 OK`.*

![Capture 18](images/capture_18.png)

*Ouverture de l'adresse `http://localhost:1024` dans le navigateur avec la commande `open`.*

![Capture 19](images/capture_19.png)

*Le navigateur affiche la page « Apache2 Default Page » d'Ubuntu à l'adresse `localhost:1024`, ce qui prouve que le tunnel fonctionne.*

### Partie D : la base de données MariaDB

Sur le serveur :

Installe MariaDB, un serveur de bases de données compatible MySQL

![Capture 20](images/capture_20.png)

Vérifie qu'il tourne

![Capture 21](images/capture_21.png)

Vérifie sur quelle adresse il écoute

![Capture 22](images/capture_22.png)

Cela veut dire que MariaDB n’accepte que les connexions locales : personne du réseau ne peut l’atteindre directement. C’est justement l’intérêt du tunnel.

Crée une base et un utilisateur de test :

![Capture 23](images/capture_23.png)

*Ouverture de la console MariaDB en administrateur avec `sudo mariadb`.*

![Capture 24](images/capture_24.png)

Ce script crée la base de données `tp_ssh`, crée l'utilisateur `tunnel` accessible uniquement en local, lui attribue tous les droits sur cette base, applique les modifications et quitte la console MySQL.

![Capture 25](images/capture_25.png)

*Lancement du tunnel double (ports 1024 et 3307) : le message `Address already in use` signale que le port 1024 était déjà occupé, mais la connexion au serveur s'ouvre quand même.*

Sur la machine cliente au niveau d’une autre fenetre :

![Capture 26](images/capture_26.png)

*Installation du client MariaDB sur le Mac avec `brew install mariadb`.*

![Capture 27](images/capture_27.png)

*Connexion à la base du serveur à travers le tunnel avec `mysql -h 127.0.0.1 -P 3307 -u tunnel -p` : la console MySQL s'ouvre.*

![Capture 28](images/capture_28.png)

*`SELECT @@hostname;` renvoie `srv`, le nom du serveur, et `SHOW DATABASES;` liste notamment `tp_ssh` : la base interrogée est bien celle du serveur.*
