// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

/**
 * @dev Interface que define a estrutura de dados para configuração de alocação de ativos em um vault.
 * Permite especificar como os tokens do vault devem ser distribuídos entre manutenção, liquidez no Uniswap
 * e empréstimos no Aave.
 */
interface IVaultData {
    /**
     * @notice A proporção de tokens do ativo subjacente do vault que será alocada é definida pelo guardian do vault
     * e armazenada nesta estrutura.
     * @notice holdAllocation é a proporção de tokens a ser mantida no vault. Esses tokens não são investidos
     * no Uniswap v2 nem no Aave v3.
     * @notice uniswapAllocation é a proporção de tokens a ser adicionada como liquidez no Uniswap v2.
     * @notice aaveAllocation é a proporção de tokens a ser fornecida como montante de empréstimo no Aave v3.
     */
    struct AllocationData {
        uint256 holdAllocation; // hodl (manter)
        uint256 uniswapAllocation; // Similar ao T-Swap
        uint256 aaveAllocation; // Similar ao Thunder Loan
    }
}