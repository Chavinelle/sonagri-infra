#!/bin/bash
#===============================================================
# Nom     : audit-comptes.sh
# Objet   : Compare les comptes du serveur à la liste du personnel
#           et répond aux trois questions de M. Adjovi
# Auteur  : Chav
# Date    : 2026-12-10
# Usage   : sudo ./audit-comptes.sh personnel-test.csv
#===============================================================

set -euo pipefail

#--- Constantes -----------------------------------------------
# Comptes d'administration connus, volontairement absents du CSV
readonly EXCEPTIONS=("vboxuser" "karim")

#--- Fonctions ------------------------------------------------
erreur_fatale() {
    echo "[FATAL] $*" >&2
    exit 1
}

verifier_prerequis() {
    [[ $EUID -eq 0 ]] || erreur_fatale "Ce script doit être lancé avec sudo."
    [[ $# -eq 1 ]]    || erreur_fatale "Usage : $0 <fichier.csv>"
    [[ -f "$1" ]]     || erreur_fatale "Fichier introuvable : $1"
    [[ -r "$1" ]]     || erreur_fatale "Fichier illisible : $1"
}
compte_existe() { getent passwd "$1" > /dev/null 2>&1; }

# Le compte fait-il partie des exceptions ?
est_exception() {
    local e
    for e in "${EXCEPTIONS[@]}"; do
        [[ "$1" == "$e" ]] && return 0
    done
    return 1
}

# Liste des comptes humains du serveur (UID >= 1000, sans nobody)
comptes_systeme() {
    awk -F: '$3 >= 1000 && $3 < 65534 {print $1}' /etc/passwd
}

# Liste des identifiants du CSV (3e colonne, sans en-tête ni lignes vides)
comptes_csv() {
    awk -F';' 'NR > 1 && $3 != "" {print $3}' "$1"
}

# Un compte est actif si son shell permet de se connecter
est_actif() {
    local shell
    shell=$(getent passwd "$1" | cut -d: -f7)
    [[ "$shell" != */nologin && "$shell" != */false ]]
}

# Date de dernière connexion d'un compte
derniere_connexion() {
    lastlog -u "$1" | tail -n 1 | awk '{$1=""; sub(/^ +/, ""); print}'
}
#--- Programme principal --------------------------------------
main() {
    verifier_prerequis "$@"
    local fichier="$1"
    local u nb_humains=0 nb_actifs=0 nb_fantomes=0 nb_manquants=0
    local liste_csv
    liste_csv=$(comptes_csv "$fichier")

    echo "=== AUDIT DES COMPTES — $(date '+%Y-%m-%d %H:%M') ==="
    echo

    # 1. Comptes humains et actifs
    echo "--- 1. Comptes humains (UID >= 1000) ---"
    while read -r u; do
        nb_humains=$((nb_humains + 1))
        if est_actif "$u"; then
            nb_actifs=$((nb_actifs + 1))
            echo "  $u (actif)"
        else
            echo "  $u (désactivé)"
        fi
    done < <(comptes_systeme)
    echo "  → $nb_humains comptes humains, dont $nb_actifs actifs"
    echo

    # 2. Fantômes : sur le serveur mais absents du CSV
    echo "--- 2. Comptes absents du CSV (fantômes) ---"
    while read -r u; do
        if ! grep -qxF "$u" <<< "$liste_csv"; then
            if est_exception "$u"; then
                echo "  $u (compte d'administration connu — exception)"
            else
                echo "  ⚠ FANTÔME : $u"
                nb_fantomes=$((nb_fantomes + 1))
            fi
        fi
    done < <(comptes_systeme)
    echo "  → $nb_fantomes fantôme(s)"
    echo

    # 3. Comptes du CSV non créés
    echo "--- 3. Comptes du CSV non créés ---"
    while read -r u; do
        if ! compte_existe "$u"; then
            echo "  ✗ $u"
            nb_manquants=$((nb_manquants + 1))
        fi
    done <<< "$liste_csv"
    echo "  → $nb_manquants compte(s) manquant(s)"
    echo

    # 4. Dernière connexion
    echo "--- 4. Dernière connexion ---"
    while read -r u; do
        printf "  %-18s %s\n" "$u" "$(derniere_connexion "$u")"
    done < <(comptes_systeme)
    echo

    # Bilan
    echo "=== BILAN ==="
    echo "Accès actifs : $nb_actifs | Fantômes : $nb_fantomes | Manquants : $nb_manquants"
    if [[ $nb_fantomes -eq 0 && $nb_manquants -eq 0 ]]; then
        echo "Les comptes correspondent exactement à la liste du personnel."
    else
        echo "ATTENTION : les comptes ne correspondent pas à la liste du personnel."
    fi
}

main "$@"
