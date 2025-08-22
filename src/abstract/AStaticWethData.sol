// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/**
 * @dev Contrato abstrato que fornece dados e configurações relacionados ao WETH.
 * Define o token WETH aceito pelo protocolo e constantes associadas ao seu vault.
 */
abstract contract AStaticWethData {
    // Os quatro tokens a seguir são os tokens aprovados que o protocolo aceita
    // Os valores padrão são para a rede Mainnet
    IERC20 internal immutable i_weth;
    // slither-disable-next-line unused-state
    string internal constant WETH_VAULT_NAME = "Vault Guardian WETH";
    // slither-disable-next-line unused-state
    string internal constant WETH_VAULT_SYMBOL = "vgWETH";

    /**
     * @notice Construtor que inicializa o endereço do token WETH
     * @param weth Endereço do contrato do token WETH
     */
    constructor(address weth) {
        i_weth = IERC20(weth);
    }

    /**
     * @return O token WETH utilizado pelo protocolo
     */
    function getWeth() external view returns (IERC20) {
        return i_weth;
    }
}