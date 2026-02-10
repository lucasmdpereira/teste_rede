# Interface de rede (substitua por eth0, wlan0, etc.)
INTERFACE ?= wlan0
IFB_DEV = ifb0
SERVER_IP ?= $(shell tailscale status | grep "pop-os" | awk '{print $$1}')
PORT ?= 8080
TEST_FILE ?= arquivo_10mb.dat

.PHONY: help 2g 3g 4g 5g reset status test setup_ifb

help:
	@echo "Comandos disponíveis (Simulando DOWNLOAD via IFB):"
	@echo "  make 2g      - Simular rede 2G (EDGE): 250kbit, 500ms delay"
	@echo "  make 3g      - Simular rede 3G: 2mbit, 150ms delay"
	@echo "  make 4g      - Simular rede 4G: 20mbit, 50ms delay"
	@echo "  make 5g          - Simular rede 5G: 100mbit, 20ms delay"
	@echo "  make banda_larga - Rede sem redução (limpa todas as regras)"
	@echo "  make reset       - Remover todas as restrições de rede"
	@echo "  make status  - Mostrar configurações atuais do tc"
	@echo "  make test    - Executar teste de velocidade (curl)"
	@echo ""
	@echo "Variáveis (ex: make 3g INTERFACE=wlan0):"
	@echo "  INTERFACE: $(INTERFACE)"
	@echo "  SERVER_IP: $(SERVER_IP)"

# Prepara a interface virtual para capturar o tráfego que ENTRA na interface real
setup_ifb:
	-sudo modprobe ifb
	-sudo ip link add $(IFB_DEV) type ifb 2>/dev/null || true
	-sudo ip link set dev $(IFB_DEV) up
	-sudo tc qdisc add dev $(INTERFACE) handle ffff: ingress
	-sudo tc filter add dev $(INTERFACE) parent ffff: protocol all u32 match u32 0 0 action mirred egress redirect dev $(IFB_DEV)

reset:
	-sudo tc qdisc del dev $(INTERFACE) root 2>/dev/null || true
	-sudo tc qdisc del dev $(INTERFACE) ingress 2>/dev/null || true
	-sudo tc qdisc del dev $(IFB_DEV) root 2>/dev/null || true
	@echo "Configurações de rede resetadas para $(INTERFACE) e $(IFB_DEV)."

2g: reset setup_ifb
	sudo tc qdisc add dev $(IFB_DEV) root netem rate 250kbit delay 500ms
	@echo "Simulando 2G (DOWNLOAD) em $(INTERFACE): 250kbit, 500ms delay."

3g: reset setup_ifb
	sudo tc qdisc add dev $(IFB_DEV) root netem rate 2mbit delay 150ms
	@echo "Simulando 3G (DOWNLOAD) em $(INTERFACE): 2mbit, 150ms delay."

4g: reset setup_ifb
	sudo tc qdisc add dev $(IFB_DEV) root netem rate 20mbit delay 50ms
	@echo "Simulando 4G (DOWNLOAD) em $(INTERFACE): 20mbit, 50ms delay."

5g: reset setup_ifb
	sudo tc qdisc add dev $(IFB_DEV) root netem rate 100mbit delay 20ms
	@echo "Simulando 5G (DOWNLOAD) em $(INTERFACE): 100mbit, 20ms delay."

banda_larga: reset
	@echo "Perfil BANDA LARGA ativado (sem reduções)."

status:
	@echo "--- [INGRESSO] Estatísticas em $(INTERFACE) ---"
	sudo tc -s qdisc show dev $(INTERFACE) ingress
	@echo ""
	@echo "--- [GARGALO] Estatísticas em $(IFB_DEV) ---"
	sudo tc -s qdisc show dev $(IFB_DEV) root
	@echo ""
	@echo "--- [SAÍDA] Estatísticas em $(INTERFACE) ---"
	sudo tc -s qdisc show dev $(INTERFACE) root

test:
	./test_speed.sh $(SERVER_IP) $(PORT) $(TEST_FILE)
