```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {IPool} from "../../vendor/IPool.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

/**
 * @title AaveAdapter
 * @dev Contrato que atua como adaptador para interagir com o protocolo Aave v3.
 * Permite que um vault de ativos (como o VaultShares) deposite tokens como empréstimos
 * e retire seus fundos, facilitando a integração com a camada de rendimento do Aave.
 */
contract AaveAdapter {
    using SafeERC20 for IERC20;

    error AaveAdapter__TransferFailed();

    // Pool do Aave v3, definido como imutável
    IPool public immutable i_aavePool;

    /**
     * @notice Construtor do adaptador Aave
     * @param aavePool Endereço do contrato do pool do Aave v3
     */
    constructor(address aavePool) {
        i_aavePool = IPool(aavePool);
    }

    /**
     * @notice Utilizado pelo vault para depositar o token subjacente do vault como valor emprestado no Aave v3.
     * @param asset O token subjacente do vault
     * @param amount A quantidade do token subjacente do vault a ser investida
     */
    function _aaveInvest(IERC20 asset, uint256 amount) internal {
        bool succ = asset.approve(address(i_aavePool), amount);
        if (!succ) {
            revert AaveAdapter__TransferFailed();
        }
        i_aavePool.supply({
            asset: address(asset),
            amount: amount,
            onBehalfOf: address(this), // Define quem recebe os aTokens do Aave. Neste caso, cunha para o vault
            referralCode: 0
        });
    }

    /**
     * @notice Utilizado pelo vault para retirar o token subjacente do vault depositado como valor emprestado no Aave v3.
     * @param token O token subjacente do vault a ser retirado
     * @param amount A quantidade do token subjacente do vault a ser retirada
     * @return amountOfAssetReturned A quantidade de ativo retornada após a retirada
     */
    function _aaveDivest(IERC20 token, uint256 amount) internal returns (uint256 amountOfAssetReturned) {
        amountOfAssetReturned = i_aavePool.withdraw({
            asset: address(token),
            amount: amount,
            to: address(this)
        });
    }
}
```
