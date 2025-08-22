// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {ERC4626, ERC20, IERC20} from "@openzeppelin/contracts/token/ERC20/extensions/ERC4626.sol";
import {IVaultShares, IERC4626} from "../interfaces/IVaultShares.sol";
import {AaveAdapter, IPool} from "./investableUniverseAdapters/AaveAdapter.sol";
import {UniswapAdapter} from "./investableUniverseAdapters/UniswapAdapter.sol";
import {DataTypes} from "../vendor/DataTypes.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title VaultShares
 * @dev Contrato que representa tokens de participação (shares) em um vault, baseado no padrão ERC-4626.
 * Gerencia a alocação de ativos entre manter (hold), Uniswap e Aave, conforme definido por um guardian.
 * Inclui proteção contra reentrância e permite reinvestimento automático durante depósitos e saques.
 */
contract VaultShares is ERC4626, IVaultShares, AaveAdapter, UniswapAdapter, ReentrancyGuard {
    error VaultShares__DepositMoreThanMax(uint256 amount, uint256 max);
    error VaultShares__NotGuardian();
    error VaultShares__NotVaultGuardianContract();
    error VaultShares__AllocationNot100Percent(uint256 totalAllocation);
    error VaultShares__NotActive();

    /*//////////////////////////////////////////////////////////////
                            VARIÁVEIS DE ESTADO
    //////////////////////////////////////////////////////////////*/
    IERC20 internal immutable i_uniswapLiquidityToken; // Token LP do Uniswap
    IERC20 internal immutable i_aaveAToken; // Token aToken do Aave
    address private immutable i_guardian; // Endereço do guardian do vault
    address private immutable i_vaultGuardians; // Endereço do contrato VaultGuardians
    uint256 private immutable i_guardianAndDaoCut; // Porcentagem de corte para guardian e DAO
    bool private s_isActive; // Indica se o vault está ativo

    AllocationData private s_allocationData; // Dados de alocação atuais

    uint256 private constant ALLOCATION_PRECISION = 1_000; // Precisão para cálculos de alocação (ex: 1000 = 100%)

    /*//////////////////////////////////////////////////////////////
                                 EVENTOS
    //////////////////////////////////////////////////////////////*/
    event UpdatedAllocation(AllocationData allocationData); // Emitido quando a alocação é atualizada
    event NoLongerActive(); // Emitido quando o vault é desativado
    event FundsInvested(); // Emitido quando os fundos são investidos

    /*//////////////////////////////////////////////////////////////
                               MODIFICADORES
    //////////////////////////////////////////////////////////////*/

    /**
     * @dev Restringe a função apenas ao guardian do vault
     */
    modifier onlyGuardian() {
        if (msg.sender != i_guardian) {
            revert VaultShares__NotGuardian();
        }
        _;
    }

    /**
     * @dev Restringe a função apenas ao contrato VaultGuardians
     */
    modifier onlyVaultGuardians() {
        if (msg.sender != i_vaultGuardians) {
            revert VaultShares__NotVaultGuardianContract();
        }
        _;
    }

    /**
     * @dev Garante que o vault esteja ativo
     */
    modifier isActive() {
        if (!s_isActive) {
            revert VaultShares__NotActive();
        }
        _;
    }

    // slither-disable-start reentrancy-eth
    /**
     * @dev Modificador que desinveste de Uniswap e Aave antes da execução da função
     * e reinveste os fundos após, se o vault ainda estiver ativo.
     * Usado para garantir que o saldo reflita corretamente os ativos antes de operações de saque.
     */
    modifier divestThenInvest() {
        uint256 uniswapLiquidityTokensBalance = i_uniswapLiquidityToken.balanceOf(address(this));
        uint256 aaveAtokensBalance = i_aaveAToken.balanceOf(address(this));

        // Desinveste
        if (uniswapLiquidityTokensBalance > 0) {
            _uniswapDivest(IERC20(asset()), uniswapLiquidityTokensBalance);
        }
        if (aaveAtokensBalance > 0) {
            _aaveDivest(IERC20(asset()), aaveAtokensBalance);
        }

        _;

        // Reinveste
        if (s_isActive) {
            _investFunds(IERC20(asset()).balanceOf(address(this)));
        }
    }
    // slither-disable-end reentrancy-eth

    /*//////////////////////////////////////////////////////////////
                               FUNÇÕES
    //////////////////////////////////////////////////////////////*/
    // Usamos uma struct para evitar erros de "stack too deep". Obrigado, Solidity
    constructor(ConstructorData memory constructorData)
        ERC4626(constructorData.asset)
        ERC20(constructorData.vaultName, constructorData.vaultSymbol)
        AaveAdapter(constructorData.aavePool)
        UniswapAdapter(constructorData.uniswapRouter, constructorData.weth, constructorData.usdc)
    {
        i_guardian = constructorData.guardian;
        i_guardianAndDaoCut = constructorData.guardianAndDaoCut;
        i_vaultGuardians = constructorData.vaultGuardians;
        s_isActive = true;
        updateHoldingAllocation(constructorData.allocationData);

        // Chamadas externas
        i_aaveAToken =
            IERC20(IPool(constructorData.aavePool).getReserveData(address(constructorData.asset)).aTokenAddress);
        i_uniswapLiquidityToken = IERC20(i_uniswapFactory.getPair(address(constructorData.asset), address(i_weth)));
    }

    /**
     * @notice Define o vault como inativo, indicando que o guardian saiu.
     * @notice Os usuários não poderão mais investir neste vault, mas poderão retirar seus ativos depositados.
     */
    function setNotActive() public onlyVaultGuardians isActive {
        s_isActive = false;
        emit NoLongerActive();
    }

    /**
     * @notice Permite que os Vault Guardians atualizem sua proporção de alocação (e, portanto, sua estratégia de investimento).
     * @param tokenAllocationData Os novos dados de alocação.
     */
    function updateHoldingAllocation(AllocationData memory tokenAllocationData) public onlyVaultGuardians isActive {
        uint256 totalAllocation = tokenAllocationData.holdAllocation + tokenAllocationData.uniswapAllocation
            + tokenAllocationData.aaveAllocation;
        if (totalAllocation != ALLOCATION_PRECISION) {
            revert VaultShares__AllocationNot100Percent(totalAllocation);
        }
        s_allocationData = tokenAllocationData;
        emit UpdatedAllocation(tokenAllocationData);
    }

    /**
     * @dev Veja {IERC4626-deposit}. Sobrescreve a implementação do OpenZeppelin.
     *
     * @notice Cunha shares para o DAO e o guardian como taxa.
     */
    // slither-disable-start reentrancy-eth
    function deposit(uint256 assets, address receiver)
        public
        override(ERC4626, IERC4626)
        isActive
        nonReentrant
        returns (uint256)
    {
        if (assets > maxDeposit(receiver)) {
            revert VaultShares__DepositMoreThanMax(assets, maxDeposit(receiver));
        }

        uint256 shares = previewDeposit(assets);
        _deposit(_msgSender(), receiver, assets, shares);

        _mint(i_guardian, shares / i_guardianAndDaoCut);
        _mint(i_vaultGuardians, shares / i_guardianAndDaoCut);

        _investFunds(assets);
        return shares;
    }

    /**
     * @notice Investe os ativos depositados pelo usuário no universo investível (manter, Uniswap ou Aave)
     * com base nos dados de alocação definidos pelo guardian do vault.
     * @param assets A quantidade de ativos a serem investidos.
     */
    function _investFunds(uint256 assets) private {
        uint256 uniswapAllocation = (assets * s_allocationData.uniswapAllocation) / ALLOCATION_PRECISION;
        uint256 aaveAllocation = (assets * s_allocationData.aaveAllocation) / ALLOCATION_PRECISION;

        emit FundsInvested();

        _uniswapInvest(IERC20(asset()), uniswapAllocation);
        _aaveInvest(IERC20(asset()), aaveAllocation);
    }

    // slither-disable-start reentrancy-benign
    /* 
     * @notice Desinveste de tudo e depois reinveste tudo novamente.
     * @notice Qualquer pessoa pode chamar esta função e pagar os custos de gás para rebalancear a carteira a qualquer momento.
     * @dev Entendemos que isso é ruim para os custos de gás.
     */
    function rebalanceFunds() public isActive divestThenInvest nonReentrant {}

    /**
     * @dev Veja {IERC4626-withdraw}.
     *
     * Primeiro desinvestimos nossos ativos para obter uma boa estimativa de quantos ativos possuímos.
     * Em seguida, resgatamos para o usuário e reinvestimos automaticamente.
     */
    function withdraw(uint256 assets, address receiver, address owner)
        public
        override(IERC4626, ERC4626)
        divestThenInvest
        nonReentrant
        returns (uint256)
    {
        uint256 shares = super.withdraw(assets, receiver, owner);
        return shares;
    }

    /**
     * @dev Veja {IERC4626-redeem}.
     *
     * Primeiro desinvestimos nossos ativos para obter uma boa estimativa de quantos ativos possuímos.
     * Em seguida, resgatamos para o usuário e reinvestimos automaticamente.
     */
    function redeem(uint256 shares, address receiver, address owner)
        public
        override(IERC4626, ERC4626)
        divestThenInvest
        nonReentrant
        returns (uint256)
    {
        uint256 assets = super.redeem(shares, receiver, owner);
        return assets;
    }
    // slither-disable-end reentrancy-eth
    // slither-disable-end reentrancy-benign

    /*//////////////////////////////////////////////////////////////
                             FUNÇÕES VIEW E PURE
    //////////////////////////////////////////////////////////////*/
    /**
     * @return O guardian do vault
     */
    function getGuardian() external view returns (address) {
        return i_guardian;
    }

    /**
     * @return A proporção do montante nos vaults que vai para os guardians do vault e o DAO
     */
    function getGuardianAndDaoCut() external view returns (uint256) {
        return i_guardianAndDaoCut;
    }

    /**
     * @return O endereço do protocolo Vault Guardians
     */
    function getVaultGuardians() external view returns (address) {
        return i_vaultGuardians;
    }

    /**
     * @return Um booleano indicando se o vault está ativo (tem um guardian ativo e aceita depósitos) ou não
     */
    function getIsActive() external view returns (bool) {
        return s_isActive;
    }

    /**
     * @return O token aToken do Aave para o ativo subjacente do vault
     */
    function getAaveAToken() external view returns (address) {
        return address(i_aaveAToken);
    }

    /**
     * @return O token LP do Uniswap
     */
    function getUniswapLiquidtyToken() external view returns (address) {
        return address(i_uniswapLiquidityToken);
    }

    /**
     * @return Os dados de alocação definidos pelo guardian do vault
     */
    function getAllocationData() external view returns (AllocationData memory) {
        return s_allocationData;
    }
}