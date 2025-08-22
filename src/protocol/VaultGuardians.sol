// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {VaultGuardiansBase, IERC20, SafeERC20} from "./VaultGuardiansBase.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/* 
 * @title VaultGuardians
 * @author Vault Guardian
 * @notice Este contrato é o ponto de entrada para o sistema Vault Guardian.
 * @notice Ele inclui todas as funcionalidades sobre as quais o DAO tem controle.
 * @notice O VaultGuardiansBase contém toda a funcionalidade para usuários e guardians.
 */
contract VaultGuardians is Ownable, VaultGuardiansBase {
    using SafeERC20 for IERC20;

    error VaultGuardians__TransferFailed();

    /*//////////////////////////////////////////////////////////////
                                 EVENTOS
    //////////////////////////////////////////////////////////////*/
    event VaultGuardians__UpdatedStakePrice(uint256 oldStakePrice, uint256 newStakePrice);
    event VaultGuardians__UpdatedFee(uint256 oldFee, uint256 newFee);
    event VaultGuardians__SweptTokens(address asset);

    /*//////////////////////////////////////////////////////////////
                               FUNÇÕES
    //////////////////////////////////////////////////////////////*/
    constructor(
        address aavePool,
        address uniswapV2Router,
        address weth,
        address tokenOne,
        address tokenTwo,
        address vaultGuardiansToken
    )
        Ownable(msg.sender)
        VaultGuardiansBase(aavePool, uniswapV2Router, weth, tokenOne, tokenTwo, vaultGuardiansToken)
    {}

    /*
     * @notice Atualiza o preço do stake para os guardians.
     * @param newStakePrice O novo preço do stake em wei
     */
    function updateGuardianStakePrice(uint256 newStakePrice) external onlyOwner {
        uint256 oldStakePrice = s_guardianStakePrice;
        s_guardianStakePrice = newStakePrice;
        emit VaultGuardians__UpdatedStakePrice(oldStakePrice, newStakePrice);
    }

    /*
     * @notice Atualiza a porcentagem de participação que guardians e DAOs recebem em novos vaults.
     * @param newCut a nova porcentagem
     * @dev este valor será dividido pelo número de cotas sempre que um usuário fizer um depósito em um vault
     * @dev vaults anteriores não terão suas porcentagens atualizadas, apenas os futuros
     */
    function updateGuardianAndDaoCut(uint256 newCut) external onlyOwner {
        uint256 oldCut = s_guardianAndDaoCut;
        s_guardianAndDaoCut = newCut;
        emit VaultGuardians__UpdatedFee(oldCut, newCut);
    }

    /*
     * @notice Quaisquer ERC20s excedentes podem ser recolhidos pelo DAO.
     * @notice Isso geralmente são pequenas quantias deixadas de swaps ou erros de arredondamento
     * @dev Como este contrato é de propriedade do DAO, os fundos sempre irão para o DAO.
     * @param asset O ERC20 a ser recolhido
     */
    function sweepErc20s(IERC20 asset) external onlyOwner {
        uint256 amount = asset.balanceOf(address(this));
        if (amount == 0) return;
        emit VaultGuardians__SweptTokens(address(asset));
        if (!asset.transfer(owner(), amount)) {
            revert VaultGuardians__TransferFailed();
        }
    }
}