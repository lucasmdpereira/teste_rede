#!/bin/bash

# Cores para o terminal
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Lista de perfis para testar
PROFILES=("banda_larga" "5g" "4g" "3g")
NUM_TESTS=5

# Função de limpeza para o Ctrl+C
cleanup() {
    echo -e "\n\n${RED}[!] Interrupção detectada. Resetando configurações de rede...${NC}"
    make reset > /dev/null 2>&1
    echo -e "${GREEN}[OK] Rede restaurada. Saindo.${NC}"
    exit 1
}

# Captura o sinal SIGINT (Ctrl+C)
trap cleanup SIGINT

# Função para extrair velocidade do test_speed.sh
get_speed() {
    # Executa o make test e extrai o valor numérico de Mbps
    local output=$(make test 2>/dev/null)
    local speed=$(echo "$output" | grep "Velocidade Média:" | awk '{print $3}')
    echo "$speed"
}

# Metadados do Teste
START_TIME=$(date "+%d/%m/%Y %H:%M:%S")
CURRENT_USER=$(whoami)
REPORT_DATA=""
CSV_DATA="Perfil,Media_Central_Mbps,Teste_1,Teste_2,Teste_3,Teste_4,Teste_5,Data_Inicio,Usuario\n"

echo -e "${BLUE}=== Iniciando Bateria de Testes com Média Central (5 execuções cada) ===${NC}"
echo -e "${BLUE}Usuário:${NC} $CURRENT_USER | ${BLUE}Início:${NC} $START_TIME"

for profile in "${PROFILES[@]}"; do
    echo -e "\n${YELLOW}>>> Preparando Perfil: ${profile^^}${NC}"
    
    # Aplica a configuração no tc
    make $profile > /dev/null 2>&1
    
    speeds=()
    echo -ne "${BLUE}Executando testes: ${NC}"
    
    for i in $(seq 1 $NUM_TESTS); do
        speed=$(get_speed)
        if [[ -z "$speed" || "$speed" == "0.00" ]]; then
            echo -ne "${RED}[ERRO]${NC} "
            speeds+=(0)
        else
            echo -ne "${GREEN}${speed}Mbps${NC} "
            speeds+=($speed)
        fi
        sleep 1
    done
    echo ""

    # Processamento das médias
    sorted_speeds=($(printf '%s\n' "${speeds[@]}" | sort -n))
    central_1=${sorted_speeds[1]}
    central_2=${sorted_speeds[2]}
    central_3=${sorted_speeds[3]}
    
    average=$(awk -v c1="$central_1" -v c2="$central_2" -v c3="$central_3" 'BEGIN { printf "%.2f", (c1 + c2 + c3) / 3 }')
    
    # Formatação do nome do perfil para o relatório
    case $profile in
        "banda_larga") p_name="Banda Larga" ;;
        *) p_name="${profile^^}" ;;
    esac

    # Acumula dados para o relatório TXT e CSV
    REPORT_DATA+="$(printf "  %-12s | %6s Mbps | (Base: %s)\n" "$p_name" "$average" "${sorted_speeds[*]}")\n"
    
    # CSV: Perfil, Media, T1, T2, T3, T4, T5, Inicio, Usuario
    CSV_DATA+="$p_name,$average,${speeds[0]},${speeds[1]},${speeds[2]},${speeds[3]},${speeds[4]},$START_TIME,$CURRENT_USER\n"

    echo -e "${YELLOW}Resumo ${profile^^}:${NC}"
    echo -e "  - Valores ordenados: ${sorted_speeds[*]} Mbps"
    echo -e "  - Média central: ${GREEN}${average} Mbps${NC}"
    echo -e "${BLUE}---------------------------------------------${NC}"
    
    sleep 1
done

# Finalização e Relatório
END_TIME=$(date "+%d/%m/%Y %H:%M:%S")
make reset > /dev/null 2>&1

FILE_TIME=$(date "+%Y%m%d_%H%M%S")
CSV_FILENAME="${CURRENT_USER}_teste_rede_${FILE_TIME}.csv"

# Exibe Relatório no Terminal
echo -e "\n${GREEN}=== RELATÓRIO FINAL DE TESTES ===${NC}"
echo -e "${BLUE}Usuário:${NC}    $CURRENT_USER"
echo -e "${BLUE}Início:${NC}     $START_TIME"
echo -e "${BLUE}Fim:${NC}        $END_TIME"
echo -e "---------------------------------------------"
echo -e "${YELLOW}  Perfil       |   Média Central  | Detalhes${NC}"
echo -e "---------------------------------------------"
echo -e "$REPORT_DATA"
echo -e "---------------------------------------------"

# Salva Relatório CSV
echo -e "$CSV_DATA" > "$CSV_FILENAME"

echo -e "${GREEN}Todos os testes concluídos e rede resetada.${NC}"
echo -e "${BLUE}[i] Relatório salvo em:${NC} $CSV_FILENAME"
