# Teste de Rede: Simulação e Performance

Guia resumido para simular condições de rede (3G, 4G, 5G) e medir velocidade entre um servidor e a Raspberry Pi.

---

## 1. No Host (PC/Servidor)
Prepare o arquivo de teste e inicie o servidor:
```bash
# Cria arquivo de 10MB
dd if=/dev/zero of=arquivo_10mb.dat bs=1M count=10

# Inicia o servidor Python
python3 -m http.server 8080
```

## 2. Na Raspberry Pi (Cliente)
Execute a simulação e os testes de download:

### Automação Total (Recomendado)
```bash
./run_all_tests.sh
```
*Gera um relatório CSV com médias de todos os perfis.*

### Manual (Passo a Passo)
```bash
make 3g        # Aplica perfil 3G (2Mbps, 150ms delay)
make test      # Baixa o arquivo e mede a velocidade
make reset     # Remove as limitações
```

## Comandos do Makefile
- `make 3g|4g|5g`: Ativa simulação específica.
- `make banda_larga`: Remove limites (perfil limpo).
- `make status`: Mostra as regras atuais do `tc`.
- `make reset`: Limpa todas as configurações de rede.
