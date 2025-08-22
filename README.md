# # Vault Guardians – Protocolo de Vaults ERC4626 com Governança Descentralizada

## Visão Geral do Projeto

O Vault Guardians é um protocolo de vaults ERC4626 inovador que permite aos usuários depositar tokens ERC20 em vaults gerenciados por "guardiães" (vault guardians). Diferente de vaults tradicionais, este projeto implementa um mecanismo de seleção competitiva de gestores, onde vários guardiães competem para oferecer o melhor rendimento para os depositantes.

O protocolo é composto por três componentes principais:

1. **Sistema de Vaults ERC4626**: Implementação padrão do EIP-4626 para tokenização de participações
2. **Estrutura de Governança DAO**: Permite aos guardiães governar parâmetros do protocolo
3. **Universo Investível Controlado**: Restringe movimentações de fundos a protocolos específicos

Os guardiães são responsáveis por gerenciar os fundos depositados, movendo-os entre:
- **Aave v3**: Para empréstimos e ganhos de juros
- **Uniswap v2**: Para fornecimento de liquidez e ganhos de taxas
- **Hold**: Simplesmente mantendo os ativos em custódia

Esta abordagem combina a segurança de um universo investível controlado com a flexibilidade de múltiplos gestores competindo para maximizar o rendimento.

---

## Fluxo Operacional Detalhado

### Tornando-se um Guardião
1. Um usuário deposita um montante mínimo de token ERC20 (o "guardian stake")
2. O protocolo cria um novo vault associado a este guardião
3. O guardião recebe direitos de gerenciar este vault específico
4. O guardião pode configurar sua estratégia de investimento (Aave, Uniswap, Hold)

### Deposito de Usuários
1. Um usuário escolhe um vault de guardião para depositar fundos
2. O usuário chama `deposit()` ou `mint()` no contrato do vault
3. O usuário recebe tokens de participação (shares) proporcional ao valor depositado
4. O guardião recebe notificação e pode imediatamente aplicar sua estratégia

### Gerenciamento de Fundos
1. O guardião move fundos entre os protocolos permitidos (Aave, Uniswap)
2. O guardião pode atualizar sua estratégia a qualquer momento
3. O guardião recebe uma taxa de desempenho baseada no rendimento gerado
4. Todos os movimentos são registrados e auditáveis

### Resgate de Fundos
1. Um usuário chama `redeem()` ou `withdraw()` no contrato do vault
2. O protocolo calcula o valor em tokens subjacentes devido
3. O usuário recebe seus tokens subjacentes
4. O guardião deve garantir liquidez suficiente para resgates

---

## Mecanismos de Segurança Implementados

### Universo Investível Controlado
- Restrição rigorosa de movimentações apenas para protocolos aprovados
- Adapters especializados para cada protocolo (AaveAdapter, UniswapAdapter)
- Validação de endereços antes de qualquer transferência
- Proteção contra transferências para endereços não autorizados

### Taxa de Desempenho Justa
- Cálculo preciso de rendimento gerado
- Proteção contra manipulação de preço
- Arredondamento controlado para evitar perdas
- Taxa só é cobrada quando há ganho real

### Governança Segura
- DAO com votação baseada em tokens específicos
- Propostas com período de carência para análise
- Limite de velocidade para mudanças críticas
- Mecanismo de atualização controlado

### Proteção contra Reentrância
- Uso de `ReentrancyGuard` do OpenZeppelin
- Padrão Checks-Effects-Interactions em todas as funções críticas
- Validações de estado antes de transferências
- Limites de gas configuráveis para evitar ataques

### Proteção MEV
- Implementação de mecanismos contra front-running
- Estratégias de mitigação de MEV documentadas
- Testes específicos para cenários de MEV
- Documentação clara em `RETURN_BACK_FOR_MEV.md`

---

## Detalhes Técnicos da Implementação

### Contratos Principais
- **VaultGuardians.sol**: Contrato principal do protocolo
  - Gerencia a criação de vaults
  - Coordena o sistema de guardiães
  - Processa depósitos e resgates
- **VaultShares.sol**: Implementação ERC4626 do vault
  - Tokenização de participações
  - Conversão entre shares e ativos subjacentes
  - Lógica de taxas de desempenho
- **VaultGuardiansBase.sol**: Funcionalidades base compartilhadas
- **VaultGuardianGovernor.sol**: Contrato de governança DAO
- **VaultGuardianToken.sol**: Token de governança

### Adapters de Protocolo
- **AaveAdapter.sol**: Interface com Aave v3
  - Depósito e resgate em pools Aave
  - Consulta de taxas de juros
  - Gestão de posições
- **UniswapAdapter.sol**: Interface com Uniswap v2
  - Fornecimento de liquidez
  - Remoção de liquidez
  - Consulta de taxas de swap

### Estrutura de Dados
- **DataTypes.sol**: Definições de tipos estruturados
- **IVaultData.sol**: Interface para dados do vault
- **AStaticTokenData.sol**: Dados estáticos para tokens genéricos
- **AStaticUSDCData.sol**: Dados específicos para USDC
- **AStaticWethData.sol**: Dados específicos para WETH

**Versão do Solidity:** 0.8.20  
**Modo de Otimização:** Ativado (200 rodadas)

---

# Configuração do Ambiente

## 1. Git

Necessário para clonar o repositório e gerenciar submódulos.

**Instalação (Linux - Debian/Ubuntu):**
```bash
sudo apt update && sudo apt install git -y
```

**Verificação:**
```bash
git --version
# Deve retornar algo como: git version 2.34.1
```

## 2. Foundry (Forge, Anvil, Cast)

Kit de desenvolvimento profissional para Solidity.

**Instalação:**
```bash
curl -L https://foundry.paradigm.xyz | bash
```

**Carregar no shell:**
```bash
source ~/.bashrc  # Para bash
# OU
source ~/.zshrc   # Para zsh
```

**Instalar Foundry:**
```bash
foundryup
```

**Verificação:**
```bash
forge --version
# Deve retornar algo como: forge 0.10.0 (a12bc3d 2023-09-15T12:30:45.123456Z)
```

## 3. Python 3.11+

Usado para análise de segurança com Slither e Aderyn.

**Instalação (Debian/Ubuntu):**
```bash
sudo apt install python3.11 python3.11-venv python3.11-dev -y
```

**Verificação:**
```bash
python3.11 --version
# Deve retornar algo como: Python 3.11.4
```

---

# Inicialização do Projeto

```bash
git clone https://github.com/Cyfrin/8-vault-guardians-audit
cd 8-vault-guardians-audit
make
```

O comando `make` executa sequencialmente:
1. Remoção segura de submódulos existentes
2. Instalação de dependências (forge-std, OpenZeppelin)
3. Compilação do projeto
4. Execução de testes unitários
5. Análise estática com Slither
6. Análise estática com Aderyn

Este é o fluxo padrão recomendado para validação completa do projeto após o clone.

---

# Comandos Principais

## Testes
```bash
make test
```

Para testes específicos:
```bash
make test ARGS="--match-test testDeposit"
```

## Testes de Fork (Mainnet)
```bash
# Configure RPC_URL_MAINNET no seu .env
make test ARGS="--fork-url $RPC_URL_MAINNET"
```

## Testes de Invariância (Fuzzing)
```bash
forge test --match-path test/invariant/ -vvv
```

## Cobertura de código
```bash
forge coverage
forge coverage --report debug
```

## Formatação de código
```bash
make format
```

## Estrutura do projeto
```bash
make scope
```

Exporta a estrutura para um arquivo:
```bash
make scopefile
```

## Nó local (Anvil)
```bash
make anvil
```

Inicia um nó local com:
- 10 contas pré-carregadas
- Tempo de bloco de 1s
- 1000 ETH em cada conta

---

# Análise de Segurança

### Configurar ambiente
```bash
make setup-security-tools
```

Este comando:
1. Cria um ambiente virtual isolado
2. Instala Slither e Aderyn
3. Configura dependências necessárias

### Executar Slither
```bash
make slither
```

Analisa o projeto com foco em:
- Vulnerabilidades críticas
- Problemas de lógica
- Padrões inseguros
- Compatibilidade com upgrade

### Executar Aderyn
```bash
make aderyn
```

Realiza análise mais profunda com foco em:
- Fluxo de controle
- Tensões de upgrade
- Vulnerabilidades específicas de ERC4626
- Verificação de invariantes

---

# Arquitetura Detalhada

## Contratos (`./src/`)

### Abstratos
- `AStaticTokenData.sol`: Dados estáticos para tokens genéricos
- `AStaticUSDCData.sol`: Dados específicos para USDC
- `AStaticWethData.sol`: Dados específicos para WETH

### DAO
- `VaultGuardianGovernor.sol`: Contrato de governança DAO
  - Sistema de votação
  - Gestão de propostas
  - Execução de ações aprovadas
- `VaultGuardianToken.sol`: Token de governança
  - Distribuição de tokens
  - Controle de votação

### Interfaces
- `InvestableUniverseAdapter.sol`: Interface para adapters de protocolo
- `IVaultData.sol`: Interface para dados do vault
- `IVaultGuardians.sol`: Interface principal do protocolo
- `IVaultShares.sol`: Interface para tokens de participação

### Protocolo Principal
- `investableUniverseAdapters/`
  - `AaveAdapter.sol`: Interface com Aave v3
  - `UniswapAdapter.sol`: Interface com Uniswap v2
- `VaultGuardiansBase.sol`: Funcionalidades base compartilhadas
- `VaultGuardians.sol`: Contrato principal do protocolo
- `VaultShares.sol`: Implementação ERC4626 do vault

### Vendor
- `DataTypes.sol`: Definições de tipos estruturados
- `IPool.sol`: Interface para pools Aave
- `IUniswapV2Factory.sol`: Interface para fábrica Uniswap
- `IUniswapV2Router01.sol`: Interface para roteador Uniswap

**Versão do Solidity:** 0.8.20  
**Modo de Otimização:** Ativado (200 rodadas)

---

# Atores e Permissões

| Atores | Permissões | Responsabilidades |
|--------|------------|-------------------|
| **Guardião** | - Criar vaults<br>- Mover fundos entre protocolos<br>- Configurar estratégias | - Maximizar rendimento<br>- Garantir liquidez para resgates<br>- Cobrar taxas de desempenho |
| **Depositante** | - Depositar em vaults<br>- Resgatar participações | - Escolher melhor guardião<br>- Monitorar desempenho<br>- Mover fundos entre vaults |
| **DAO** | - Atualizar parâmetros<br>- Adicionar novos protocolos | - Governar protocolo<br>- Definir taxas<br>- Aprovar mudanças |

---

# Limitações Técnicas Conhecidas

### USDC como Token Subjacente
- USDC é um token com proxy que pode ser pausado ou atualizado
- **Mitigação**: Assumir que USDC não será pausado para esta auditoria

### Front-Running e MEV
- Operações de depósito/resgate podem ser alvo de MEV
- **Mitigação**: Documentação em `RETURN_BACK_FOR_MEV.md` com estratégias de mitigação

### Precisão de Cálculos
- Cálculos complexos de rendimento podem ter pequenos erros de arredondamento
- **Mitigação**: Testes rigorosos para limites de precisão

### Dependência de Oráculos Externos
- Valores de ativos dependem de oráculos externos
- **Mitigação**: Uso de múltiplas fontes e validação rigorosa

---

# Escopo Completo da Auditoria

| Categoria | Detalhes |
|-----------|----------|
| **Commit Hash** | xx |
| **Rede Alvo** | Ethereum (mainnet) |
| **Tokens Suportados** | <pre>weth: 0xc02aaa39b223fe8d0a0e5c4f27ead9083c756cc2<br>link: 0x514910771af9ca656af840dff83e8264ecf986ca<br>usdc: 0xa0b86991c6218b36c1d19d4a2e9eb0ce3606eb48</pre> |
| **Contratos em Escopo** | <pre>src/abstract/<br>  ├── AStaticTokenData.sol<br>  ├── AStaticUSDCData.sol<br>  └── AStaticWethData.sol<br>src/dao/<br>  ├── VaultGuardianGovernor.sol<br>  └── VaultGuardianToken.sol<br>src/interfaces/<br>  ├── InvestableUniverseAdapter.sol<br>  ├── IVaultData.sol<br>  ├── IVaultGuardians.sol<br>  └── IVaultShares.sol<br>src/protocol/<br>  ├── investableUniverseAdapters/<br>  │   ├── AaveAdapter.sol<br>  │   └── UniswapAdapter.sol<br>  ├── VaultGuardiansBase.sol<br>  ├── VaultGuardians.sol<br>  └── VaultShares.sol<br>src/vendor/<br>  ├── DataTypes.sol<br>  ├── IPool.sol<br>  ├── IUniswapV2Factory.sol<br>  └── IUniswapV2Router01.sol</pre> |
| **Versão do Solidity** | 0.8.20 |
| **Modo de Otimização** | Ativado (200 rodadas) |
| **Testes Incluídos** | <pre>test/<br>  ├── Base.t.sol<br>  ├── fork/<br>  │   ├── Fork.t.sol<br>  │   └── WethFork.t.sol<br>  ├── integration/<br>  │   └── IntegrationTest.t.sol<br>  ├── invariant/<br>  │   ├── Handler.t.sol<br>  │   └── Invariant.t.sol<br>  ├── mocks/<br>  │   ├── AavePoolMock.sol<br>  │   ├── ERC20Mock.sol<br>  │   ├── UniswapFactoryMock.sol<br>  │   └── UniswapRouterMock.sol<br>  └── unit/<br>      ├── concrete/<br>      │   ├── VaultGuardiansBaseTest.t.sol<br>      │   ├── VaultGuardiansDaoTest.t.sol<br>      │   ├── VaultGuardiansTest.t.sol<br>      │   └── VaultSharesTest.t.sol<br>      └── fuzz/<br>          └── VaultGuardiansFuzzTest.t.sol</pre> |

---

# Fluxo de Auditoria Recomendado

Para uma auditoria completa, siga esta sequência:

1. **Análise Estática Inicial**
   ```bash
   make slither
   make aderyn
   ```

2. **Testes Unitários**
   ```bash
   make test
   ```

3. **Testes de Fork (Mainnet)**
   ```bash
   make test ARGS="--fork-url $RPC_URL_MAINNET"
   ```

4. **Testes de Invariância**
   ```bash
   forge test --match-path test/invariant/ -vvv
   ```

5. **Análise de Cobertura**
   ```bash
   forge coverage --report debug
   ```
