function setupSail() {
    local projectDir="$HOME/projetos/$1"

    if [ ! -d "$projectDir" ]; then
        echo "Erro: O diretório $projectDir não existe."
        return 1
    fi

    cd "$projectDir"
    echo "Entrando em: $(pwd)"

    local composeFile=""
    if [ -f "docker-compose.yml" ]; then
        composeFile="docker-compose.yml"
    elif [ -f "compose.yaml" ]; then
        composeFile="compose.yaml"
    elif [ -f "compose.yml" ]; then
        composeFile="compose.yml"
    fi

    if [ -z "$composeFile" ]; then
        echo "Erro: Nenhum arquivo compose.yaml ou docker-compose.yml encontrado."
        return 1
    fi

    local phpRaw=$(grep 'image:.*sail-.*\/app' "$composeFile" | head -n 1 | sed -E 's/.*sail-([0-9.]+)\/app.*/\1/')
    local phpDockerVersion=$(echo "$phpRaw" | tr -d '.')

    if [ -z "$phpRaw" ]; then
        echo "Não foi possível detectar a versão do PHP no $composeFile."
        return 1
    fi

    echo "PHP detectado: $phpRaw (usando imagem php${phpDockerVersion}-composer)"

    echo "Rodando Composer Install via Docker..."
    docker run --rm \
        -u "$(id -u):$(id -g)" \
        -v "$(pwd):/var/www/html" \
        -w /var/www/html \
        "laravelsail/php${phpDockerVersion}-composer:latest" \
        composer install --ignore-platform-reqs || { echo "Erro no Composer. Abortando."; return 1; }

    if [ ! -f .env ]; then
        echo "Copiando .env.example para .env"
        cp .env.example .env
    fi

    echo "Iniciando Build e Up do Sail..."
    if ./vendor/bin/sail up -d --build; then
        echo "Gerando Application Key..."
        ./vendor/bin/sail artisan key:generate
        echo "Setup de '$1' finalizado com sucesso!"
    else
        echo "Erro ao subir o Sail. Verifique se as portas estão ocupadas."
    fi
}