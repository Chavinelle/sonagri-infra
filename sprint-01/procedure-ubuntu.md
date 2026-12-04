# Installation d'Ubuntu Server avec VirtualBox

## Prérequis

Une machine hôte avec la virtualisation activée dans le BIOS/UEFI (VT-x pour Intel, AMD-V pour AMD) et au moins 8 Go de RAM, pour laisser 4 Go à la VM.

Notre hôte : HP ENVY x360 (processeur Intel), Windows 11 Famille, 16 Go de RAM.

À télécharger :

- **Ubuntu Server 22.04 LTS** (fichier ISO 64 bits, ici `ubuntu-22.04.5-live-server-amd64.iso`) depuis ubuntu.com/download/server.
- **Oracle VirtualBox** depuis virtualbox.org (l'Extension Pack n'est pas nécessaire pour ce lab).

Configuration de la VM :

| Élément | Valeur |
|---|---|
| Nom dans VirtualBox | `Ubuntu` |
| Nom d'hôte du système | `srv-ubuntu-cotonou` |
| vCPU | 4 |
| RAM | 4 Go |
| Disque | 35 Go, dynamique (`D:\VM\Ubuntu`) |
| Réseau | NAT, avec redirection de port |

## Étape 1 : Créer la machine virtuelle

Dans VirtualBox, cliquer sur **Nouvelle**.

1. **Nom** : `Ubuntu` (nom de la VM dans VirtualBox ; le nom d'hôte `srv-ubuntu-cotonou` est défini dans le système).
2. **Image ISO** : sélectionner l'ISO d'Ubuntu Server téléchargée.
3. **Type** : Linux ; **Version** : Ubuntu 22.04 LTS (64-bit). VirtualBox propose parfois « Ubuntu 22.10 » : sans conséquence.
4. **Cocher « Ignorer l'installation sans surveillance »** (recommandé).

L'option « installation sans surveillance » de VirtualBox remplit l'installateur à votre place. On la désactive pour garder la main sur chaque choix : lors de ce lab, elle a provoqué des échecs (voir *Dépannage connu*).

## Étape 2 : Allouer les ressources

1. **Mémoire vive** : 4096 Mo (4 Go). Avec moins, Ubuntu Server reste utilisable, mais l'installation est beaucoup plus lente.
2. **Processeurs** : 4 vCPU (2 suffisent pour ce lab).
3. **Disque dur** : disque VDI en allocation **dynamique** de 35 Go. Il n'occupe sur l'hôte que l'espace réellement utilisé.

## Étape 3 : Configurer le réseau

Dans **Configuration > Réseau**, laisser la carte 1 en mode **NAT**. La VM accède à Internet et reçoit une adresse privée (ici `10.0.2.15`), isolée du réseau local.

Pour se connecter en SSH depuis l'hôte, ajouter une **redirection de port** (*Avancé > Redirection de ports*) :

| Nom | Protocole | IP hôte | Port hôte | Port invité |
|---|---|---|---|---|
| SSH | TCP | 127.0.0.1 | 2222 | 22 |

Depuis le PC hôte (PowerShell), on se connecte alors avec :

```
ssh -p 2222 karim@127.0.0.1
```

## Étape 4 : Installer Ubuntu Server (installation manuelle)

Démarrer la VM : l'installateur d'Ubuntu Server (en mode texte) se lance. Se déplacer avec les flèches, valider avec Entrée.

1. **Langue** : Français (ou English).
2. **Clavier** : choisir la disposition, French pour un clavier AZERTY.
3. **Type d'installation** : Ubuntu Server.
4. **Réseau** : laisser la configuration automatique (DHCP via le NAT).
5. **Proxy / miroir** : laisser par défaut.
6. **Partitionnement** : utiliser tout le disque (*Use an entire disk*), puis confirmer. Seul le disque virtuel est concerné.
7. **Profil** : saisir le nom complet, le **nom d'hôte** `srv-ubuntu-cotonou`, et un nom d'utilisateur **en minuscules** (ex. `karim`).
8. **SSH** : cocher **Install OpenSSH server** pour pouvoir se connecter à distance.
9. **Snaps** : n'en sélectionner aucun.
10. Laisser l'installation se terminer, puis choisir **Reboot Now**. Retirer l'ISO si la VM redémarre dessus (*Configuration > Stockage > lecteur optique*).

> Le nom d'utilisateur doit être en minuscules : Ubuntu refuse une majuscule (ex. `Karim`).

> **Dans notre cas** : l'installation qui a abouti était l'installation sans surveillance de VirtualBox (utilisateur `vboxuser`, nom d'hôte `Ubuntu`). Son script final (`vboxpostinstall.sh`) a échoué, mais le système était installé et fonctionnel. Le compte `karim`, le nom d'hôte et SSH ont été configurés ensuite (voir l'étape 5).

## Étape 5 : Première connexion et configuration

### Après une installation sans surveillance (notre cas)

Se connecter en `vboxuser`, puis exécuter :

```
sudo hostnamectl set-hostname srv-ubuntu-cotonou
sudo nano /etc/hosts      # ligne 127.0.1.1 : remplacer Ubuntu par srv-ubuntu-cotonou
sudo adduser karim        # nom en minuscules
sudo usermod -aG sudo karim
sudo apt install openssh-server -y
sudo systemctl enable --now ssh
systemctl is-active ssh   # doit répondre : active
```

Avec l'installation manuelle de l'étape 4, ces réglages sont déjà faits : passer directement aux vérifications.

### Vérifications

Se connecter avec `karim` et vérifier :

- `hostname` : doit afficher `srv-ubuntu-cotonou`.
- `lsb_release -a` : confirme Ubuntu 22.04 LTS.
- `df -h /` : espace disque de la partition racine (chez nous : 35 Go, 3,9 Go utilisés, soit 12 %).
- `free -h` : mémoire vive (environ 183 Mo utilisés au repos).

Tester enfin l'accès SSH depuis le PC hôte, grâce à la redirection de port :

```
ssh -p 2222 karim@127.0.0.1
```

## Étape 6 : Prendre l'instantané

Un instantané (snapshot) enregistre l'état complet de la VM pour y revenir en un clic après un test ou une erreur.

1. **Éteindre** la VM proprement (`sudo poweroff`), pour un instantané propre.
2. Dans VirtualBox : sélectionner la VM > **Instantanés** > **Prendre**.
3. Nommer l'instantané `etat-initial-propre`.

En ligne de commande, depuis l'hôte :

```
VBoxManage snapshot "Ubuntu" take "etat-initial-propre"
```

Pour revenir à cet état plus tard : VM éteinte > Instantanés > sélectionner l'instantané > **Restaurer**.

## Dépannage connu

| Symptôme | Cause | Solution |
|---|---|---|
| Blocages (« soft lockup ») et échecs à l'étape du noyau | L'hyperviseur de Windows (sécurité basée sur la virtualisation / Hyper-V) tourne en même temps que VirtualBox | Désactiver l'Intégrité de la mémoire (Sécurité Windows), lancer `bcdedit /set hypervisorlaunchtype off` dans PowerShell administrateur et, si besoin, désactiver la VBS par le registre. Redémarrer l'hôte, puis vérifier avec `systeminfo` que « Sécurité basée sur la virtualisation » n'est plus « En cours d'exécution » |
| Installation sans surveillance échouée à la fin (script `vboxpostinstall.sh`) alors que le système est installé | Post-installation automatique de VirtualBox défaillante | Ignorer : le système est fonctionnel. Mieux : cocher dès le départ « Ignorer l'installation sans surveillance » |
| Nom d'utilisateur refusé | Ubuntu n'accepte pas les majuscules (`Karim`) | Saisir le nom en minuscules (`karim`) |
| La VM démarre sur l'ISO après l'installation | L'image ISO est encore montée | La retirer dans *Configuration > Stockage > lecteur optique* |
| `Permission denied` en lisant `/var/log/syslog` | Fichier réservé à `root` et au groupe `adm` | Utiliser `sudo` |

Astuce : prendre un instantané juste après une installation propre permet de repartir d'un état sain sans tout refaire.
