# Matrice des droits — Sonagri (Sprint 2 · J1)

**Serveur :** srv-ubuntu-cotonou  
**Date des tests :** 2026-12-07  
**Objectif :** faire correspondre exactement les droits d'accès à l'organigramme de Sonagri.

---

## 1. Groupes

| Groupe | GID | Rôle Sonagri | Exemples (CSV) |
|---|---|---|---|
| `admin` | 1002 | Administration du SI et direction | k.salifou, a.dossou, f.bio |
| `dev` | 1003 | Développement / services métier | m.ahouandjinou |
| `guest` | 1004 | Accès minimal | s.kponou |
| `users` | 100 | Tous les salariés (groupe système déjà présent) | tous |

**Décision :** chaque compte Sonagri est membre de son groupe de rôle **et** de `users`. Sous Ubuntu, un compte créé avec `useradd` n'est pas ajouté à `users` par défaut. Sans cet ajout, personne ne pourrait écrire dans `/srv/sonagri/public`.

---

## 2. Matrice

| Dossier | Propriétaire | Groupe | Droits | `ls -ld` attendu | Justification |
|---|---|---|---|---|---|
| `/srv/sonagri/public` | root | users | 2775 | `drwxrwsr-x` | Tous les salariés lisent et écrivent ; les autres comptes (comptes système) peuvent seulement lire. |
| `/srv/sonagri/dev` | root | dev | 2770 | `drwxrws---` | Réservé aux développeurs ; fermé aux autres groupes. |
| `/srv/sonagri/admin` | root | admin | 2770 | `drwxrws---` | Réservé aux administrateurs. |
| `/srv/sonagri/direction` | root | admin | 2750 | `drwxr-s---` | Le groupe lit sans pouvoir modifier ; seul root dépose les documents. Les autres groupes n'y ont pas accès. C'est le dossier que consultait le compte fantôme de Serge Tossou. |
| `/opt/sonagri/scripts` | root | admin | 2750 | `drwxr-s---` | Les admins lisent et exécutent les scripts sans pouvoir les modifier : un script lancé avec sudo ne doit être modifiable que par root. |
| `/root/mdp-initiaux.csv` | root | root | 600 | `-rw-------` | Mots de passe initiaux : root seul. Créé vide au J1, rempli au J3 par le script. |

### Lecture des droits

Le premier chiffre correspond aux droits spéciaux (2 = SGID). Les trois suivants concernent le propriétaire, le groupe puis les autres, avec 4 = lire, 2 = écrire, 1 = entrer.  
Exemple : `2770` = SGID + root `rwx` + groupe `rwx` + autres `---`.

### Pourquoi le bit SGID sur chaque partage ?

Sans SGID, un fichier créé dans `/srv/sonagri/dev` appartiendrait au groupe personnel de son auteur (`test-dev`), et ses collègues ne pourraient pas le modifier. C'est le problème qu'a rencontré Mme Ahouandjinou. Avec le SGID, tout fichier créé hérite du groupe du dossier.

### Pourquoi le droit `x` sur les dossiers ?

Sur un dossier, `x` permet d'y entrer. Sans lui, le droit `r` ne sert à rien.

---

## 3. Commandes appliquées

```bash
# Groupes
sudo groupadd admin
sudo groupadd dev
sudo groupadd guest

# Arborescence
sudo mkdir -p /srv/sonagri/{public,dev,admin,direction}
sudo mkdir -p /opt/sonagri/scripts

# Groupe propriétaire
sudo chown root:users /srv/sonagri/public
sudo chown root:dev   /srv/sonagri/dev
sudo chown root:admin /srv/sonagri/admin
sudo chown root:admin /srv/sonagri/direction
sudo chown root:admin /opt/sonagri/scripts

# Droits + SGID
sudo chmod 2775 /srv/sonagri/public
sudo chmod 2770 /srv/sonagri/dev
sudo chmod 2770 /srv/sonagri/admin
sudo chmod 2750 /srv/sonagri/direction
sudo chmod 2750 /opt/sonagri/scripts

# Fichier des mots de passe initiaux (root seul)
sudo touch /root/mdp-initiaux.csv
sudo chmod 600 /root/mdp-initiaux.csv

# Comptes de test (un par groupe, sans mot de passe)
sudo useradd -m -s /bin/bash -G admin,users test-admin
sudo useradd -m -s /bin/bash -G dev,users   test-dev
sudo useradd -m -s /bin/bash -G guest,users test-guest
```

### Sortie de `ls -ld /srv/sonagri/* /opt/sonagri/scripts`

```
drwxr-s--- 2 root admin 4096 Dec  7 14:41 /opt/sonagri/scripts
drwxrws--- 2 root admin 4096 Dec  7 14:44 /srv/sonagri/admin
drwxrws--- 2 root dev   4096 Dec  7 14:44 /srv/sonagri/dev
drwxr-s--- 2 root admin 4096 Dec  7 14:44 /srv/sonagri/direction
drwxrwsr-x 2 root users 4096 Dec  7 14:44 /srv/sonagri/public

$ sudo ls -l /root/mdp-initiaux.csv
-rw------- 1 root root 0 Dec  7 15:29 /root/mdp-initiaux.csv
```

Capture :

![01-permissions-partages](captures/01-permissions-partages.png)

---

## 4. Tests — testé le / résultat

**Méthode :** chaque test est exécuté avec l'identité du compte via `sudo -u <compte>`.

- Entrer : `sudo -u <compte> bash -c 'cd <dossier>'`
- Lire : `sudo -u <compte> ls <dossier>`
- Écrire : `sudo -u <compte> touch <dossier>/essai.txt`
- Fichier des mots de passe : `sudo -u <compte> cat /root/mdp-initiaux.csv`

Le compte système `nobody` représente « les autres » (hors groupes Sonagri).  
Pour un dossier en `---` pour les autres, l'échec du `ls` (`Permission denied`) suffit à prouver l'absence de tout accès.

| Dossier | Compte | Attendu (entrer / lire / écrire) | Obtenu | Testé le | Résultat |
|---|---|---|---|---|---|
| public | test-admin | OK / OK / OK | OK / OK / OK | 2026-12-07 | conforme |
| public | test-dev | OK / OK / OK | OK / OK / OK | 2026-12-07 | conforme |
| public | test-guest | OK / OK / OK | OK / OK / OK | 2026-12-07 | conforme |
| public | nobody | OK / OK / refusé | OK / OK / refusé | 2026-12-07 | conforme |
| dev | test-dev | OK / OK / OK | OK / OK / OK | 2026-12-07 | conforme |
| dev | test-admin | refusé | refusé | 2026-12-07 | conforme |
| dev | test-guest | refusé | refusé | 2026-12-07 | conforme |
| admin | test-admin | OK / OK / OK | OK / OK / OK | 2026-12-07 | conforme |
| admin | test-dev | refusé | refusé | 2026-12-07 | conforme |
| admin | test-guest | refusé | refusé | 2026-12-07 | conforme |
| direction | test-admin | OK / OK / refusé | OK / OK / refusé | 2026-12-07 | conforme |
| direction | test-dev | refusé | refusé | 2026-12-07 | conforme |
| direction | test-guest | refusé | refusé | 2026-12-07 | conforme |
| scripts | test-admin | OK / OK / refusé | OK / OK / refusé | 2026-12-07 | conforme |
| scripts | test-dev | refusé | refusé | 2026-12-07 | conforme |
| scripts | test-guest | refusé | refusé | 2026-12-07 | conforme |
| mdp-initiaux.csv | test-admin | lecture refusée | lecture refusée | 2026-12-07 | conforme |

**Bilan : 17 tests sur 17 conformes.**

### Vérification de l'héritage de groupe (SGID)

```
$ sudo ls -l /srv/sonagri/dev
-rw-rw-r-- 1 test-dev dev 0 Dec  7 15:03 essai-dev.txt

$ sudo ls -l /srv/sonagri/admin
-rw-rw-r-- 1 test-admin admin 0 Dec  7 15:06 essai-admin.txt

$ ls -l /srv/sonagri/public
-rw-rw-r-- 1 test-admin users 0 Dec  7 15:11 essai-admin.txt
-rw-rw-r-- 1 test-dev   users 0 Dec  7 15:13 essai-dev.txt
-rw-rw-r-- 1 test-guest users 0 Dec  7 15:14 essai-guest.txt
```

Chaque fichier appartient au **groupe du dossier**, et non au groupe personnel de son auteur : le SGID fonctionne.  
Les fichiers sont créés en `rw-` pour le groupe, donc les collègues peuvent les modifier. Cela a été vérifié : `test-guest` a pu modifier (`touch`) le fichier `essai-dev.txt` créé par `test-dev`.
