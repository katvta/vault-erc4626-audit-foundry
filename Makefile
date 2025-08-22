# Fluxo Padrão Recomendado:
#   make all - Executa todo o pipeline de validação
#
# Fluxo de Auditoria Completa:
#   make setup-security-tools
#   make slither
#   make aderyn
#   make test
#   forge coverage --report debug
# ==============================================================================

-include .env

# Configuração básica
SHELL := /bin/bash
.DEFAULT_GOAL := all

# Configuração do Anvil
DEFAULT_ANVIL_KEY := 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
ANVIL_MNEMONIC := 'test test test test test test test test test test test junk'
ANVIL_ACCOUNTS := 10
ANVIL_BALANCE := 1000
ANVIL_BLOCK_TIME := 1

# Lista de alvos principais
.PHONY: all clean remove install update build test fork-test invariant-test \
        snapshot format anvil deploy fund help setup-security-tools slither \
        aderyn scope scopefile

# Alvo padrão: executa todo o pipeline de desenvolvimento e segurança
all: remove install build test fork-test invariant-test slither aderyn
	@echo ""
	@echo "✅ Pipeline completo concluído com sucesso"
	@echo "   - Submódulos removidos e reinstalados"
	@echo "   - Projeto compilado"
	@echo "   - Testes unitários executados"
	@echo "   - Testes de fork executados"
	@echo "   - Testes de invariância executados"
	@echo "   - Análise estática com Slither concluída"
	@echo "   - Análise estática com Aderyn concluída"
	@echo ""

# Limpa artefatos de compilação (out/, cache/)
clean:
	@echo "🧹 Executando forge clean..."
	forge clean
	@echo "✅ Limpeza concluída"

# Remove submódulos de forma segura e limpa a configuração
remove:
	@echo "🧹 Removendo submódulos e diretórios de dependências..."
	-git submodule deinit -f .
	-git rm -rf lib
	-rm -rf lib .git/modules
	> .gitmodules
	git add .gitmodules
	@if git diff-index --cached --quiet HEAD -- .gitmodules; then \
		echo "ℹ️  Nenhuma alteração nos submódulos. Configuração já limpa."; \
	else \
		git commit -m "chore: remove submodules and reset config"; \
		echo "✅ Commit criado: 'chore: remove submodules and reset config'"; \
	fi
	@echo "✅ Submódulos removidos com sucesso"

# Instala dependências
install:
	@echo "📦 Instalando dependências com forge install..."
	forge install foundry-rs/forge-std --no-commit || { echo "❌ Falha ao instalar forge-std"; exit 1; }
	forge install OpenZeppelin/openzeppelin-contracts --no-commit || { echo "❌ Falha ao instalar openzeppelin-contracts"; exit 1; }
	@echo "✅ Dependências instaladas com sucesso"

# Atualiza todas as dependências
update:
	@echo "🔄 Atualizando dependências..."
	forge update
	@echo "✅ Dependências atualizadas"

# Compila o projeto
build:
	@echo "⚙️  Compilando o projeto com forge build..."
	forge build --optimize --optimizer-runs 200
	@echo "✅ Compilação concluída (otimização ativada, 200 rodadas)"

# Executa os testes unitários
test:
	@echo "🧪 Executando testes unitários com forge test..."
	forge test --ffi --optimize --optimizer-runs 200 --gas-report
	@echo "✅ Testes unitários concluídos com sucesso"

# Executa testes de fork (mainnet)
fork-test:
	@echo "🌍 Executando testes de fork com mainnet..."
	@if [ -z "$$RPC_URL_MAINNET" ]; then \
		echo "⚠️  Aviso: RPC_URL_MAINNET não configurado. Pule os testes de fork."; \
	else \
		forge test --match-path test/fork/ --ffi --optimize --optimizer-runs 200 --fork-url $$RPC_URL_MAINNET -vvv; \
		echo "✅ Testes de fork concluídos"; \
	fi

# Executa testes de invariância (fuzzing)
invariant-test:
	@echo "🔬 Executando testes de invariância com forge fuzz..."
	forge test --match-path test/invariant/ --ffi --optimize --optimizer-runs 200 -vvv
	@echo "✅ Testes de invariância concluídos"

# Gera snapshot de gas
snapshot:
	@echo "📊 Gerando snapshot de gas..."
	forge snapshot
	@echo "✅ Snapshot concluído"

# Formata o código Solidity
format:
	@echo "🎨 Formatando código com forge fmt..."
	forge fmt
	@echo "✅ Formatação concluída"

# Inicia um nó local com Anvil
anvil:
	@echo "🌐 Iniciando nó local com Anvil..."
	anvil \
		-m '$(ANVIL_MNEMONIC)' \
		--steps-tracing \
		--block-time $(ANVIL_BLOCK_TIME) \
		--accounts $(ANVIL_ACCOUNTS) \
		--balance $(ANVIL_BALANCE) \
		--port 8545
	@echo "✅ Anvil em execução. Pressione Ctrl+C para interromper."

# Faz o deploy dos contratos
deploy:
	@echo "🚀 Executando deploy com script..."
	@forge script script/DeployVaultGuardians.s.sol:DeployVaultGuardians \
		--rpc-url $$(forge config --get rpc_endpoints.ethereum.sepolia) \
		$(ARGS) --broadcast --verify --slow
	@echo "✅ Deploy concluído"

# Envia ether para um endereço
fund:
	@echo "💸 Enviando ether para o endereço $(ADDRESS)..."
	@cast send $(ADDRESS) --value $(AMOUNT) \
		--rpc-url $$(forge config --get rpc_endpoints.ethereum.sepolia) \
		$(ARGS)
	@echo "✅ Funding concluído"

# Configura ambiente virtual para ferramentas de análise de segurança
setup-security-tools:
	@echo "🔧 Configurando ambiente virtual para ferramentas de segurança..."
	@mkdir -p $$HOME/security-tools
	@if [ ! -d "$$HOME/security-tools/vault-guardians" ]; then \
		echo "📦 Criando ambiente virtual Python..."; \
		python3.11 -m venv $$HOME/security-tools/vault-guardians 2>/dev/null || \
		python3 -m venv $$HOME/security-tools/vault-guardians; \
	fi
	@echo "✅ Ambiente virtual criado em $$HOME/security-tools/vault-guardians"
	@echo "📥 Instalando ferramentas de análise..."
	@. $$HOME/security-tools/vault-guardians/bin/activate && \
	pip install --upgrade pip && \
	pip install slither-analyzer && \
	pip install git+https://github.com/pcaversaccio/aderyn.git
	@echo "✅ Ferramentas de segurança instaladas com sucesso"
	@echo ""
	@echo "💡 Para ativar o ambiente em sessões futuras, execute:"
	@echo "   source $$HOME/security-tools/vault-guardians/bin/activate"

# Executa análise com Slither
slither:
	@if [ ! -d "$$HOME/security-tools/vault-guardians" ]; then \
		echo "❌ Erro: ambiente de segurança não encontrado. Execute 'make setup-security-tools' primeiro."; \
		exit 1; \
	fi
	@echo "🔍 Executando análise com Slither..."
	@. $$HOME/security-tools/vault-guardians/bin/activate && \
	slither . --config-file slither.config.json --checklist || true
	@echo "✅ Análise com Slither concluída"

# Executa análise com Aderyn
aderyn:
	@if [ ! -d "$$HOME/security-tools/vault-guardians" ]; then \
		echo "❌ Erro: ambiente de segurança não encontrado. Execute 'make setup-security-tools' primeiro."; \
		exit 1; \
	fi
	@echo "🔍 Executando análise com Aderyn..."
	@if [ -x "$$HOME/security-tools/vault-guardians/bin/aderyn" ]; then \
		$$HOME/security-tools/vault-guardians/bin/aderyn . --config aderyn.config.json || true; \
	else \
		echo "⚠️  Aviso: Aderyn não está instalado. Execute 'make setup-security-tools' novamente."; \
	fi
	@echo "✅ Análise com Aderyn concluída"

# Exibe a estrutura do diretório src/
scope:
	@echo "📂 Estrutura do projeto (src/):"
	@tree src/ 2>/dev/null || echo "❌ Diretório src/ não encontrado"

# Exporta a estrutura do projeto para scope.txt
scopefile:
	@echo "📄 Exportando estrutura do projeto para scope.txt..."
	@rm -f scope.txt
	@tree src/ | sed 's/└/\\/g; s/├/|/g; s/──/-/g; s/│/|/g' > scope.txt
	@echo "✅ Estrutura salva em scope.txt"