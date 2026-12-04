# Journal des commandes

- **Machine :** srv-ubuntu-cotonou
- **Utilisateur :** karim
- **Date :** 02/12/2026

## Les 12 commandes

| \# | Commande | Ce qu'elle fait | Ce que j'ai observé |
|---|---|---|---|
| 1 | `pwd` | Affiche le dossier courant | /home/karim. Après la connexion, on arrive directement dans son dossier personnel. |
| 2 | `ls -lah /var/log` | Liste le contenu d'un dossier en détail (-l), avec les fichiers cachés (-a) et les tailles lisibles (-h) | Total : 2,9 Mo. Les plus gros fichiers sont dpkg.log (835 Ko), syslog (790 Ko) et kern.log (430 Ko). Les anciens dmesg sont compressés en .gz (affichés en rouge). J'ai aussi retrouvé les logs de VirtualBox (vboxpostinstall.log, vboxadd-setup.log.1 à .4), qui correspondent à mes tentatives d'installation d'hier. |
| 3 | `cd /etc` · `cd ..` · `cd ~` | Change de dossier | L'invite change à chaque commande : `~$` → `/etc$` → `/$` → `~$`. `..` remonte d'un niveau (ici jusqu'à la racine /) et `~` ramène au dossier personnel. |
| 4 | `cat /etc/hostname` | Affiche le contenu d'un fichier | srv-ubuntu-cotonou. Le nom de la machine est simplement stocké dans un fichier texte. |
| 5 | `less /var/log/syslog` | Ouvre un long fichier page par page (q pour quitter) | Permission denied sans sudo. D'après le ls -lah, le fichier appartient à syslog:adm avec les droits rw-r----- : les autres utilisateurs n'ont aucun droit dessus, et karim n'est pas dans le groupe adm. Avec sudo less, le fichier s'ouvre sur le premier démarrage (01/12 à 11:00:10), quand la machine s'appelait encore Ubuntu. |
| 6 | `cp /etc/hostname /tmp/` | Copie un fichier | Aucun message. Sous Linux, quand une commande réussit, elle n'affiche rien. |
| 7 | `mv /tmp/hostname /tmp/hostname-copie` | Déplace ou renomme un fichier | Aucun message non plus. Ici, mv sert à renommer, car je reste dans le même dossier. |
| 8 | `rm /tmp/hostname-copie` | Supprime un fichier | Pas de confirmation et pas de corbeille : le fichier est supprimé immédiatement. |
| 9 | `mkdir -p /opt/sonagri/scripts` | Crée un dossier (-p crée aussi les dossiers parents manquants) | Permission denied au premier essai, car /opt appartient à root. Avec sudo mkdir -p /opt/sonagri/scripts, la commande passe sans message. |
| 10 | `find /etc -name "*.conf"` | Cherche des fichiers par leur nom | La liste est très longue : systemd/, security/, sysctl.d/, modprobe.d/, fonts/… Il y a aussi des Permission denied sur /etc/ssl/private, /etc/polkit-1/localauthority et /etc/multipath, qui sont des dossiers sensibles réservés à root. J'ai remarqué un dossier /etc/vmware-tools/ alors que je suis sous VirtualBox : il est installé par défaut avec Ubuntu Server. |
| 11 | `grep -i "error" /var/log/syslog` | Cherche un mot dans un fichier, sans tenir compte des majuscules (-i) | Encore Permission denied sans sudo. Avec sudo, j'obtiens plusieurs lignes qui reviennent à chaque démarrage (détail dans la partie « Recherche du mot « error » dans les logs »). |
| 12 | `sudo apt update` | Lance une commande en tant qu'administrateur, ici pour mettre à jour la liste des paquets | sudo ne m'a pas redemandé mon mot de passe : je l'avais déjà saisi pour `sudo tail` quelques minutes avant, et sudo le garde en mémoire pendant environ 15 minutes. Le téléchargement a pris 11 min 57 s pour 17,6 Mo (24,6 ko/s), car la connexion était très lente. Le fichier restricted a échoué (Ign:11) et a été retéléchargé plusieurs fois. Le dépôt utilisé est jammy, ce qui confirme Ubuntu 22.04. Résultat : 4 paquets peuvent être mis à jour. |

### Commandes en plus

| \# | Commande | Ce qu'elle fait | Ce que j'ai observé |
|---|---|---|---|
| 13 | `sudo tail -n 20 /var/log/syslog` | Affiche les 20 dernières lignes d'un fichier | C'est mon premier sudo de la session : il m'a demandé mon mot de passe. J'y vois ma propre connexion du 02/12 à 14:18:56 (« Started Session 3 of User karim », UID 1001), puis à 14:23 le démarrage et l'arrêt normal de quelques services (update-notifier, timedated). |
| 14 | `find /etc -name "*.conf" 2>/dev/null \| wc -l` | Compte les fichiers .conf (wc -l compte les lignes, `2>/dev/null` masque les erreurs) | 194 fichiers .conf. Ce chiffre ne compte que les fichiers accessibles à karim, puisque les dossiers protégés ont été ignorés. Avec sudo, le résultat serait probablement un peu plus élevé. |

## Exploration des dossiers

### /etc

C'est là que se trouve toute la configuration du système, sous forme de fichiers texte, la plupart en .conf. On y trouve le nom de la machine (hostname), la résolution DNS (resolv.conf), la config DHCP (dhcp/dhclient.conf), sudo (sudo.conf), les limites de sécurité (security/limits.conf), le pare-feu (ufw/ufw.conf) ou encore les paramètres du noyau (sysctl.d/).

Côté sécurité, j'ai remarqué que les dossiers sensibles comme /etc/ssl/private (clés privées des certificats) ne sont pas lisibles par un utilisateur normal, ce qui est logique car si tout le monde y avait accès, les clés du serveur pourraient être volées.

### /var/log

Ce dossier contient tous les journaux du système :

- **syslog** : journal général ;
- **kern.log** : messages du noyau ;
- **auth.log** : connexions et utilisations de sudo ;
- **dpkg.log** : installations de paquets.

syslog, kern.log et auth.log sont en **rw-r-----** et appartiennent au groupe adm, donc un simple utilisateur ne peut pas les lire. dpkg.log fait exception : il est en **rw-r--r--** (root:root), donc lisible par tout le monde. Les anciens journaux sont archivés et compressés automatiquement (par exemple **dmesg.0**, puis **dmesg.1.gz** à **dmesg.4.gz**), ce qui évite de remplir le disque.

### /home

```
$ ls -la /home
drwxr-x--- 3 karim    karim    4096 Dec 1 12:00 karim
drwxr-x--- 4 vboxuser vboxuser 4096 Dec 1 11:51 vboxuser
```

Il y a un dossier par utilisateur, et chacun appartient à son utilisateur. Les droits **drwxr-x---** signifient que le propriétaire a tous les droits, que son groupe peut seulement lire et entrer, et que les autres n'ont **aucun accès**.

## Fichiers .conf dans /etc

```bash
find /etc -name "*.conf" 2>/dev/null | wc -l
```

**Résultat : 194 fichiers.**

Sans `2>/dev/null`, les messages « Permission denied » s'affichent au milieu des résultats. Ils ne sont pas comptés par wc -l, car ils passent par la sortie d'erreur et non par la sortie standard, mais ils rendent la lecture pénible. Ces 194 fichiers sont seulement ceux que karim peut voir.

## Recherche du mot « error » dans les logs

```bash
sudo grep -i "error" /var/log/syslog
```

| Message trouvé | Mon analyse |
|---|---|
| \[vmwgfx\] \*ERROR\* Failed to send host log message | Revient à chaque démarrage. C'est le pilote graphique virtuel qui n'arrive pas à envoyer un message à l'hôte. |
| RAS: Correctable Errors collector initialized | Ce n'est pas une vraie erreur : c'est le module qui surveille les erreurs mémoire qui démarre. grep le trouve seulement parce que la ligne contient « Errors ». |
| Process error reports … being skipped | Le signalement automatique des plantages (apport) est désactivé, donc systemd saute les deux services concernés (*file watch* et *timer based*). Ce n'est pas une erreur. |
| snapd: error trying to compare the snap system key: system-key versions not comparable | N'apparaît qu'une fois, au premier démarrage (01/12 à 11:00:10). C'est un message sans gravité, fréquent au premier démarrage après l'installation de snapd. |

En regardant les heures, je compte **7 démarrages** :

- le 01/12 à 11:00, 11:18 et 11:33, sous le nom Ubuntu ;
- le 01/12 à 11:58, 12:08 et 15:40, puis le 02/12 à 14:18, sous le nom srv-ubuntu-cotonou.

On voit donc dans les logs mes redémarrages d'hier pendant le dépannage, ainsi que le moment où la machine a été renommée.

Ce que j'en retiens : **un grep "error"** donne une première idée, mais il ne faut pas paniquer devant chaque résultat. Il faut lire les lignes une par une, car un mot-clé peut remonter des messages qui ne sont pas des problèmes. À l'inverse, une vraie attaque ne contiendra pas forcément le mot « error ».

## Conclusion

- Sous Linux, **pas de message veut dire que tout s'est bien passé**.
- Les **droits** m'ont bloquée plusieurs fois **(syslog, /opt)**, puisqu'un utilisateur standard ne doit pas avoir accès aux logs ni aux dossiers système. **sudo** permet d'agir en administrateur, mais chaque utilisation est enregistrée dans **auth.log**.
- **rm** est **définitif**. À utiliser avec prudence, surtout avec sudo.
- Sous Linux, **tout est fichier** : configuration, nom de la machine, journaux… On peut presque tout inspecter avec cat, less, grep et find.
