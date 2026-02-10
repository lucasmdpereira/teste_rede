#!/bin/bash

# Configurações padrões ou via argumentos
DEFAULT_IP=$(tailscale status | grep "pop-os" | awk '{print $1}')
SERVER_IP=${1:-$DEFAULT_IP}
PORT=${2:-"8080"}
TEST_FILE=${3:-"arquivo_10mb.dat"}

URL="http://$SERVER_IP:$PORT/$TEST_FILE"

echo "Iniciando teste de velocidade em: $URL"
echo "--------------------------------------------------"

curl -o /dev/null -s -w "\
Latência (Connect): %{time_connect}s\n\
Tempo até primeiro byte: %{time_starttransfer}s\n\
Tempo Total: %{time_total}s\n\
Velocidade Média: %{speed_download}" \
"$URL" | awk '
/Velocidade Média:/ {
    speed = $3;
    mbps = (speed * 8) / 1000000;
    printf "%s %.2f Mbps\n", $1 " " $2, mbps;
    next;
}
{ print }'

echo "--------------------------------------------------"
echo "Dica: Use 'gping $SERVER_IP' para um gráfico visual de latência."
