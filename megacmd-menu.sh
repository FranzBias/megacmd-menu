#!/bin/bash
##########################################################
##                     MEGAcmd Menu                     ##
##           Numbered menu on top of MEGAcmd            ##
##                   written in Bash                    ##
##                          🇮🇹                          ##
##       by FranzBias 2026 · github.com/FranzBias       ##
##            Licensed under the MIT License            ##
##          See LICENSE file for full license.          ##
##########################################################
# SPDX-License-Identifier: MIT
#
# WHY
# ---
# MEGAcmd is the official command-line client for MEGA (mega.nz), but its
# commands (mega-ls, mega-find, mega-mv, mega-rm...) are easy to forget when
# you only need them once a month, e.g. to dig a file out of the cloud
# Rubbish Bin. This script is a small numbered menu on top of those commands,
# so nobody has to remember the syntax.
#
# Design choices:
# - MEGAcmd calls the Rubbish Bin "//bin": the menu uses that path.
# - The password is never passed on the command line (it would be visible
#   to other users in the process list): mega-login asks for it itself.
# - Nothing is ever logged out automatically: MEGAcmd keeps its own saved
#   session, and the menu just reuses it.
# - Messages follow the system language: Italian if LANG starts with "it",
#   English otherwise.
# - On start, the script checks that MEGAcmd is installed. MEGAcmd is not
#   in the standard Debian/Ubuntu repositories, so instead of installing it
#   silently the script explains where to get it and exits.
#
# Version: 1.0.0 (2026-11-10). License: MIT.

set -u

VERSION="1.0.0"

# --- Language ---------------------------------------------------------------
if [[ "${LANG:-}" == it* ]]; then
    L_TITLE="MEGA — Menu"
    L_1="Stato della sessione (chi è collegato)"
    L_2="Login"
    L_3="Logout"
    L_4="Sfoglia Cloud Drive (radice)"
    L_5="Sfoglia una cartella"
    L_6="Sfoglia il Cestino (Rubbish Bin)"
    L_7="Cerca un file per nome (in tutto l'account, cestino compreso)"
    L_8="Ripristina un file dal cestino (spostalo altrove)"
    L_9="Elimina un file o una cartella"
    L_10="Spazio usato"
    L_0="Esci"
    L_CHOICE="Scelta: "
    L_INVALID="Scelta non valida, riprova."
    L_BYE="Ciao!"
    L_EMAIL="Email: "
    L_LOGIN_HINT="MEGAcmd chiederà la password (e il codice 2FA, se attivo)."
    L_LOGGED_IN="Collegato come:"
    L_NOT_LOGGED="Non sei collegato. Scegli 2) Login."
    L_PATH="Percorso (es. /Documenti): "
    L_PATTERN="Nome o modello da cercare (es. *backup*): "
    L_SRC="Percorso del file nel cestino (es. //bin/file.zip): "
    L_DST="Dove ripristinarlo (es. /Documenti/): "
    L_TARGET="Percorso da eliminare (es. /Documenti/vecchio.zip): "
    L_WARN="ATTENZIONE: stai per eliminare"
    L_WARN2="(se è già nel cestino, l'eliminazione può essere definitiva)"
    L_CONFIRM="Per confermare scrivi 'si': "
    L_YES="si"
    L_DONE="Fatto."
    L_CANCELLED="Annullato."
    L_EMPTY="Nessun valore inserito, annullato."
    L_MISSING="MEGAcmd non è installato (manca il comando"
    L_GET="Scaricalo dal sito ufficiale: https://mega.io/cmd"
    L_ENTER="Premi Invio per continuare..."
else
    L_TITLE="MEGA — Menu"
    L_1="Session status (who is logged in)"
    L_2="Login"
    L_3="Logout"
    L_4="Browse Cloud Drive (root)"
    L_5="Browse a folder"
    L_6="Browse the Rubbish Bin"
    L_7="Find a file by name (whole account, Rubbish Bin included)"
    L_8="Restore a file from the Rubbish Bin (move it elsewhere)"
    L_9="Delete a file or folder"
    L_10="Used space"
    L_0="Quit"
    L_CHOICE="Choice: "
    L_INVALID="Invalid choice, try again."
    L_BYE="Bye!"
    L_EMAIL="Email: "
    L_LOGIN_HINT="MEGAcmd will ask for the password (and the 2FA code, if enabled)."
    L_LOGGED_IN="Logged in as:"
    L_NOT_LOGGED="You are not logged in. Choose 2) Login."
    L_PATH="Path (e.g. /Documents): "
    L_PATTERN="Name or pattern to find (e.g. *backup*): "
    L_SRC="Path of the file in the Rubbish Bin (e.g. //bin/file.zip): "
    L_DST="Where to restore it (e.g. /Documents/): "
    L_TARGET="Path to delete (e.g. /Documents/old.zip): "
    L_WARN="WARNING: you are about to delete"
    L_WARN2="(if it is already in the Rubbish Bin, deletion may be permanent)"
    L_CONFIRM="Type 'yes' to confirm: "
    L_YES="yes"
    L_DONE="Done."
    L_CANCELLED="Cancelled."
    L_EMPTY="Nothing entered, cancelled."
    L_MISSING="MEGAcmd is not installed (missing command"
    L_GET="Get it from the official site: https://mega.io/cmd"
    L_ENTER="Press Enter to continue..."
fi

# --- Dependency check -------------------------------------------------------
check_dependencies() {
    local cmd
    for cmd in mega-whoami mega-login mega-logout mega-ls mega-find mega-mv mega-rm mega-du; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            echo "$L_MISSING '$cmd')."
            echo "$L_GET"
            read -r -p "$L_ENTER" _
            exit 1
        fi
    done
}

# --- Helpers ----------------------------------------------------------------
# Ask for a value; return 1 if the user leaves it empty.
ask() {
    local prompt="$1" var
    read -r -e -p "$prompt" var
    if [[ -z "$var" ]]; then
        echo "$L_EMPTY" >&2
        return 1
    fi
    printf '%s' "$var"
}

session_status() {
    local who
    if who=$(mega-whoami 2>/dev/null) && [[ -n "$who" ]]; then
        echo "$L_LOGGED_IN $who"
    else
        echo "$L_NOT_LOGGED"
    fi
}

do_login() {
    local email
    email=$(ask "$L_EMAIL") || return
    echo "$L_LOGIN_HINT"
    mega-login "$email"
}

do_delete() {
    local target answer
    target=$(ask "$L_TARGET") || return
    echo "$L_WARN '$target'"
    echo "$L_WARN2"
    read -r -p "$L_CONFIRM" answer
    if [[ "$answer" == "$L_YES" ]]; then
        mega-rm -r "$target" && echo "$L_DONE"
    else
        echo "$L_CANCELLED"
    fi
}

do_restore() {
    local src dst
    src=$(ask "$L_SRC") || return
    dst=$(ask "$L_DST") || return
    mega-mv "$src" "$dst" && echo "$L_DONE"
}

# --- Main loop --------------------------------------------------------------
check_dependencies

while true; do
    echo ""
    echo "======= $L_TITLE  (v$VERSION) ======="
    echo " 1) $L_1"
    echo " 2) $L_2"
    echo " 3) $L_3"
    echo " 4) $L_4"
    echo " 5) $L_5"
    echo " 6) $L_6"
    echo " 7) $L_7"
    echo " 8) $L_8"
    echo " 9) $L_9"
    echo "10) $L_10"
    echo " 0) $L_0"
    echo "=================================="
    read -r -e -p "$L_CHOICE" choice

    case "$choice" in
        1) session_status ;;
        2) do_login ;;
        3) mega-logout ;;
        4) mega-ls -l / ;;
        5) path=$(ask "$L_PATH") && mega-ls -l "$path" ;;
        6) mega-ls -l //bin ;;
        7) pattern=$(ask "$L_PATTERN") && { mega-find / --pattern="$pattern"; mega-find //bin --pattern="$pattern"; } ;;
        8) do_restore ;;
        9) do_delete ;;
        10) mega-du -h / ;;
        0) echo "$L_BYE"; break ;;
        *) echo "$L_INVALID" ;;
    esac
done
