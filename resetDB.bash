function getPostgresDockerName {
    docker ps --filter "name=TO--postgresql" --format "{{.Names}}" | head -n 1
}
function syncDBFile {
    local source_path=$1
    local container=$(getPostgresDockerName)
    docker cp "$source_path" "${container}:/var/lib/postgresql/data/"
}
function resetDB {
    local dbname=$(grep -e '^DB_DATABASE=.*$' ~/projetos/$1/.env | cut -d = -f 2 | tr -d '\r' | xargs)
    local container=$(getPostgresDockerName)

    if [ -z "$dbname" ]; then echo "Erro: DB_DATABASE não encontrada"; return 1; fi

    echo "Killing connections to ${dbname}"
    docker exec $container psql -U postgres -d postgres -c "SELECT pg_terminate_backend(pid) FROM pg_stat_activity W>    docker exec $container dropdb -U postgres --if-exists ${dbname} >/dev/null 2>&1
    docker exec $container createdb -U postgres ${dbname} >/dev/null

    local backuppath=$(find ~/code/backups -iname "*$1*" -type f | head -n 1)
    if [ -z "$backuppath" ]; then echo "Erro: Backup não encontrado"; return 1; fi

    local fileName=$(basename "$backuppath")
    syncDBFile "$backuppath"

    echo "Restoring database ${dbname} from file ${fileName}..."

    docker exec $container bash -c "psql -U postgres -d ${dbname} < /var/lib/postgresql/data/${fileName}" >/dev/null>
    docker exec $container rm "/var/lib/postgresql/data/${fileName}"

    echo "Complete! Verificando tabelas:"
    docker exec $container psql -U postgres -d ${dbname} -c "\dt"
}