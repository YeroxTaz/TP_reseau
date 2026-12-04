**TP : Mise en place du protocole SSH**

1. **Installation de SSH** :

![](images/TP_SSH/p1_1.png)

![](images/TP_SSH/p1_2.png)

![](images/TP_SSH/p1_3.png)

![](images/TP_SSH/p1_4.png)

![](images/TP_SSH/p1_5.png)

2. **Connexion SSH depuis le client** :

Le serveur est sur l'adresse 192.168.1.13 et le client sous MacOs

![](images/TP_SSH/p1_6.png)

![](images/TP_SSH/p2_1.png)

3. **Configuration des clés SSH** :

![](images/TP_SSH/p2_2.png)

![](images/TP_SSH/p2_3.png)

![](images/TP_SSH/p2_4.png)

**Copier la clé publique du serveur sur le client**

![](images/TP_SSH/p2_5.png)

**3.1 Vérification**

Après l'envoi de la clé publique avec scp, l'énoncé demande de vérifier sa présence dans le dossier personnel puis de tester la connexion sans mot de passe. Or l'énoncé ne précise pas que la clé doit être placée dans le fichier ~/.ssh/authorized_keys de la machine cible. Le serveur SSH (Secure Shell) ne consulte que ce fichier pour authentifier une clé publique, donc sans cette étape le test sans mot de passe ne peut pas fonctionner.

![](images/TP_SSH/p3_1.png)

On vérifie si la connectivité passe sans mot de passe :

![](images/TP_SSH/p3_2.png)

La connectivité a réussi sans mot de passe.

4. **Tunnel ssh en ligne de commande**

Partie A : le serveur web

![](images/TP_SSH/p3_3.png)

![](images/TP_SSH/p3_4.png)

Partie B : créer le tunnel

![](images/TP_SSH/p4_1.png)

Partie C : tester dans le navigateur

![](images/TP_SSH/p4_2.png)

![](images/TP_SSH/p4_3.png)

![](images/TP_SSH/p4_4.png)

Partie D : la base de données MariaDB

Sur le serveur :

Installe MariaDB, un serveur de bases de données compatible MySQL

![](images/TP_SSH/p4_5.png)

Vérifie qu'il tourne

![](images/TP_SSH/p4_6.png)

Vérifie sur quelle adresse il écoute

![](images/TP_SSH/p5_1.png)

Cela veut dire que MariaDB n'accepte que les connexions locales : personne du réseau ne peut l'atteindre directement. C'est justement l'intérêt du tunnel.

Crée une base et un utilisateur de test :

![](images/TP_SSH/p5_2.png)

![](images/TP_SSH/p5_3.png)

Ce script crée la base de données `tp_ssh`, crée l'utilisateur `tunnel` accessible uniquement en local, lui attribue tous les droits sur cette base, applique les modifications et quitte la console MySQL.

![](images/TP_SSH/p5_4.png)

Sur la machine cliente au niveau d'une autre fenetre :

![](images/TP_SSH/p5_5.png)

![](images/TP_SSH/p6_1.png)

![](images/TP_SSH/p6_2.png)
