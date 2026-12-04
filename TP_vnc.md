TP : Configuration et Utilisation de VNC et NoVNC

Partie 1 : Installation et Configuration du Serveur VNC

1. Mise à jour de la machine :

![](images/TP_vnc/p1_1.png)

2. Installation du Serveur VNC :

![](images/TP_vnc/p1_2.png)

3. Configuration de l'Environnement de Bureau :

![](images/TP_vnc/p1_3.png)

4. Initialisation du Serveur VNC

![](images/TP_vnc/p1_4.png)

5. Arrêter le Serveur pour Configuration Avancée :

![](images/TP_vnc/p1_5.png)

6. Personnaliser le Fichier de Configuration :

![](images/TP_vnc/p1_6.png)

Assurez-vous que le script est exécutable :

![](images/TP_vnc/p2_1.png)

![](images/TP_vnc/p2_2.png)

Partie 2 : Connexion depuis une Machine Cliente

1. Installation du Client VNC sur la Machine Cliente

Le client est sur MacOs est celui-ci a déjà un VNC intégré or celui a déjà un client VNC (Virtual Network Computing) intégré, l'app Partage d'écran.

2. Connexion au Serveur VNC :

![](images/TP_vnc/p2_3.png)

-localhost no : le serveur écoute sur toutes les interfaces réseau de la VM, pas seulement en local. Pourquoi le faire ? Car A cause du « localhost = yes » dans les fichiers de configuration VNC.

![](images/TP_vnc/p2_4.png)

ouvrir l'app associée (Partage d'écran)

![](images/TP_vnc/p2_5.png)

![](images/TP_vnc/p2_6.png)

Entrez le mot de passe défini lors de la configuration initiale du serveur VNC.

3. Test de la Connexion :

![](images/TP_vnc/p3_1.png)

On voit clairement l'environnement de bureau du serveur apparaître sur notre écran.

**Partie 3 : Sécurisation de la Connexion VNC avec un Tunnel SSH**

1. Configuration du Tunnel SSH

![](images/TP_vnc/p3_2.png)

Cette commande crée un tunnel sécurisé entre le port 5901 du client et le serveur, en chiffrant le trafic VNC.

2. **Connexion au Serveur VNC via le Tunnel :**

Se connectez-vous à localhost:5901 au lieu de l'adresse IP du serveur.

![](images/TP_vnc/p4_1.png)

![](images/TP_vnc/p4_2.png)

3. **Vérification du Chiffrement :**

Le client VNC va envoyer le trafic à travers le tunnel SSH, le rendant plus sécurisé.

![](images/TP_vnc/p4_3.png)
