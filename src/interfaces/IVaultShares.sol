// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {IERC4626} from "@openzeppelin/contracts/interfaces/IERC4626.sol";
import {IVaultData} from "./IVaultData.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/**
 * @dev Interface para um vault de ativos que implementa o padrão ERC-4626 (Yield-bearing Tokens)
 * e adiciona funcionalidades específicas de alocação de ativos e governança.
 */
interface IVaultShares is IERC4626, IVaultData {
    /**
     * @notice Estrutura de dados utilizada na construção do vault, contendo todas as informações
     * necessárias para inicialização e configuração.
     * @param asset Token subjacente que o vault gerencia
     * @param vaultName Nome do token do vault
     * @param vaultSymbol Símbolo do token do vault
     * @param guardian Endereço do guardian responsável pelo vault
     * @param allocationData Dados de alocação que definem como os ativos são distribuídos
     * (manter, Uniswap, Aave)
     * @param aavePool Endereço do pool do Aave para operações de empréstimo
     * @param uniswapRouter Endereço do roteador do Uniswap para operações de liquidez
     * @param guardianAndDaoCut Percentual de ganhos destinado ao guardian e ao DAO
     * @param vaultGuardians Endereço do contrato principal que gerencia os guardians
     * @param weth Endereço do token WETH na rede
     * @param usdc Endereço do token USDC na rede
     */
    struct ConstructorData {
        IERC20 asset;
        string vaultName;
        string vaultSymbol;
        address guardian;
        AllocationData allocationData;
        address aavePool;
        address uniswapRouter;
        uint256 guardianAndDaoCut;
        address vaultGuardians;
        address weth;
        address usdc;
    }

    /**
     * @notice Atualiza a alocação de ativos mantidos no vault (não investidos)
     * @param tokenAllocationData Nova configuração de alocação para os ativos
     */
    function updateHoldingAllocation(AllocationData memory tokenAllocationData) external;

    /**
     * @notice Marca o vault como inativo, impedindo novos depósitos ou operações
     */
    function setNotActive() external;
}