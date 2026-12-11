#!/bin/bash
#===============================================================
# Nom     : creer-comptes.sh
# Objet   : Création des comptes Sonagri depuis un fichier CSV
# Auteur  :chav
# Date    :2026-12-08
# Usage   : sudo ./creer-comptes.sh personnel.csv
#===============================================================

set -euo pipefail

#--- Constantes -----------------------------------------------
readonly ROLES_VALIDES=("admin" "dev" "guest")
readonly FICHIER_MDP="/root/mdp-initiaux.csv"
readonly JOURNAL="/var/log/sonagri-comptes.log"

#--- Compteurs ------------------------------------------------
NB_CREES=0
NB_IGNORES=0
NB_ERREURS=0

#--- Fonctions ------------------------------------------------
log() {
    local niveau="$1"; shift
    local message
    message="[$(date '+%Y-%m-%d %H:%M:%S')] [$niveau] $*"
    echo "$message"
    echo "$message" >> "$JOURNAL"
}

erreur_fatale() {
    log "FATAL" "$*"
    exit 1
}

verifier_prerequis() {
    [[ $EUID -eq 0 ]] || erreur_fatale "Ce script doit être lancé avec sudo."
    [[ $# -eq 1 ]]    || erreur_fatale "Usage : $0 <fichier.csv>"
    [[ -f "$1" ]]     || erreur_fatale "Fichier introuvable : $1"
    [[ -r "$1" ]]     || erreur_fatale "Fichier illisible : $1"
}

groupe_existe() { getent group "$1" > /dev/null 2>&1; }
compte_existe() { getent passwd "$1" > /dev/null 2>&1; }

preparer_groupes() {
    local g
    for g in "${ROLES_VALIDES[@]}"; do
        if groupe_existe "$g"; then
            log "SKIP" "groupe $g existe déjà"
        else
            groupadd "$g"
            log "OK" "groupe $g créé"
        fi
    done
}

role_valide() {
    local r
    for r in "${ROLES_VALIDES[@]}"; do
        [[ "$1" == "$r" ]] && return 0
    done
    return 1
}
# Crée le fichier des mots de passe s'il manque, et force les droits 600
preparer_fichier_mdp() {
    touch "$FICHIER_MDP"
    chown root:root "$FICHIER_MDP"
    chmod 600 "$FICHIER_MDP"
}
#--- Programme principal --------------------------------------
main() {
    verifier_prerequis "$@"
    local fichier="$1"

    log "INFO" "Démarrage du traitement de $fichier"
    preparer_groupes
    preparer_fichier_mdp
    local num=1
    local mdp
    while IFS=';' read -r nom prenom identifiant role service site; do
        num=$((num + 1))

        # Ligne vide
        if [[ -z "$nom$prenom$identifiant$role$service$site" ]]; then
            log "WARN" "ligne $num vide — ignorée"
            NB_IGNORES=$((NB_IGNORES + 1))
            continue
        fi

        # Champ manquant
        if [[ -z "$nom" || -z "$prenom" || -z "$identifiant" || -z "$role" || -z "$service" || -z "$site" ]]; then
            log "ERREUR" "ligne $num : champ manquant — ignorée"
            NB_ERREURS=$((NB_ERREURS + 1))
            continue
        fi

        # Rôle autorisé ?
        if ! role_valide "$role"; then
            log "ERREUR" "ligne $num : rôle '$role' inconnu pour $identifiant — ignorée"
            NB_ERREURS=$((NB_ERREURS + 1))
            continue
        fi
        # Le compte existe déjà ? On l'ignore (idempotence)
        if compte_existe "$identifiant"; then
            log "SKIP" "$identifiant existe déjà"
            NB_IGNORES=$((NB_IGNORES + 1))
            continue
        fi
                # Création du compte (si useradd échoue, on signale et on continue)
        if ! useradd -m -s /bin/bash -c "$prenom $nom" -G "$role,users" "$identifiant"; then
            log "ERREUR" "ligne $num : échec de la création de $identifiant"
            NB_ERREURS=$((NB_ERREURS + 1))
            continue
        fi

        # Mot de passe aléatoire, jamais passé en argument de commande
        mdp=$(openssl rand -base64 12)
        echo "$identifiant:$mdp" | chpasswd
        chage -d 0 "$identifiant"
        echo "$identifiant;$mdp" >> "$FICHIER_MDP"

        log "OK" "$identifiant créé (groupes $role, users — $service, $site)"
        NB_CREES=$((NB_CREES + 1))
    done < <(tail -n +2 "$fichier")

    log "INFO" "Terminé — $NB_CREES créés, $NB_IGNORES ignorés, $NB_ERREURS erreurs"
}

main "$@"
