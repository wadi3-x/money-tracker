#!/usr/bin/env bash
# Petit lanceur pour l'environnement MySQL de Money Tracker.
# Il choisit automatiquement Docker s'il est accessible, sinon Podman rootless.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"

if [[ -f .env ]]; then
  set -a
  # shellcheck disable=SC1091
  source .env
  set +a
fi

PODMAN_SOCKET="/run/user/$(id -u)/podman/podman.sock"

select_runtime() {
  # 1) Docker système accessible ?
  if docker info >/dev/null 2>&1; then
    return 0
  fi

  # 2) Sinon, Podman rootless via son socket compatible Docker.
  if [[ ! -S "$PODMAN_SOCKET" ]]; then
    systemctl --user enable --now podman.socket >/dev/null 2>&1 || true
    sleep 1
  fi

  if [[ -S "$PODMAN_SOCKET" ]]; then
    export DOCKER_HOST="unix://${PODMAN_SOCKET}"
    if docker info >/dev/null 2>&1; then
      return 0
    fi
  fi

  echo "Erreur : ni le socket Docker système ni le socket Podman ne sont accessibles." >&2
  echo "Essaie : systemctl --user enable --now podman.socket" >&2
  exit 1
}

compose() {
  docker compose "$@"
}

wait_healthy() {
  local status=""
  local i

  for i in $(seq 1 60); do
    status="$(docker inspect \
      -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' \
      money-tracker-mysql-84 2>/dev/null || true)"
    [[ "$status" == "healthy" ]] && return 0
    sleep 2
  done

  echo "MySQL n'est pas prêt (statut : ${status:-inconnu})." >&2
  compose logs --tail=40 mysql >&2 || true
  return 1
}

run_sql_file() {
  local file="$1"
  [[ -f "$file" ]] || { echo "Fichier introuvable : $file" >&2; exit 1; }
  compose exec -T mysql \
    sh -c 'exec mysql -uroot -p"$MYSQL_ROOT_PASSWORD" money_tracker' < "$file"
}

run_sql_file_force() {
  local file="$1"
  [[ -f "$file" ]] || { echo "Fichier introuvable : $file" >&2; exit 1; }
  compose exec -T mysql \
    sh -c 'exec mysql --force -uroot -p"$MYSQL_ROOT_PASSWORD" money_tracker' < "$file"
}

case "${1:-help}" in
  up)
    select_runtime
    compose up -d
    wait_healthy
    echo "MySQL est prêt sur 127.0.0.1:${MYSQL_PORT:-3307}."
    ;;

  queries)
    select_runtime
    compose up -d >/dev/null
    wait_healthy
    run_sql_file database/queries.sql
    ;;

  fk)
    select_runtime
    compose up -d >/dev/null
    wait_healthy
    run_sql_file_force database/integrity-tests.sql
    ;;

  shell)
    select_runtime
    compose up -d >/dev/null
    wait_healthy
    compose exec mysql \
      sh -c 'exec mysql -uroot -p"$MYSQL_ROOT_PASSWORD" money_tracker'
    ;;

  status)
    select_runtime
    compose ps
    docker inspect \
      -f 'santé={{.State.Health.Status}}' \
      money-tracker-mysql-84 2>/dev/null || true
    ;;

  logs)
    select_runtime
    compose logs --tail=100 mysql
    ;;

  down)
    select_runtime
    compose down
    ;;

  reset)
    select_runtime
    echo "ATTENTION : cette action supprime le volume money_tracker_mysql_data."
    echo "Toutes les données de la base seront perdues."
    read -r -p "Tape 'oui' pour confirmer : " answer
    [[ "$answer" == "oui" ]] || { echo "Annulé."; exit 1; }
    compose down -v
    compose up -d
    wait_healthy
    echo "Base réinitialisée avec database/money.sql."
    ;;

  backup)
    select_runtime
    mkdir -p backups
    backup_file="backups/money_tracker_$(date +%F_%H-%M-%S).sql"
    compose exec -T mysql \
      sh -c 'exec mysqldump -uroot -p"$MYSQL_ROOT_PASSWORD" --databases money_tracker' \
      > "$backup_file"
    echo "Sauvegarde créée : $backup_file"
    ;;

  help | *)
    cat <<'EOF'
Usage : ./scripts/money.sh <commande>

Commandes :
  up       Démarrer MySQL et attendre l'état healthy
  queries  Exécuter database/queries.sql
  fk       Exécuter database/integrity-tests.sql (erreurs attendues)
  shell    Ouvrir un shell MySQL interactif
  status   Afficher l'état du conteneur
  logs     Afficher les journaux MySQL
  down     Arrêter et supprimer le conteneur (volume conservé)
  reset    Supprimer le volume et réinitialiser (DESTRUCTIF)
  backup   Créer une sauvegarde SQL dans backups/
EOF
    ;;
esac
