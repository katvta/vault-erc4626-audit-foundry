// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {AStaticUSDCData} from "./AStaticUSDCData.sol";

/**
 * @dev Contrato abstrato que estende AStaticUSDCData para incluir dados e configurações
 * para um segundo token, especificamente o LINK.
 * Define o token LINK aceito pelo protocolo e constantes associadas ao seu vault.
 */
abstract contract AStaticTokenData is AStaticUSDCData {
    // Token ERC20 imutável (destinado a ser o LINK)
    IERC20 internal immutable i_tokenTwo;
    // Nome do vault para o token dois
    string public constant TOKEN_TWO_VAULT_NAME = "Vault Guardian LINK";
    // Símbolo do vault para o token dois
    string public constant TOKEN_TWO_VAULT_SYMBOL = "vgLINK";

    /**
     * @notice Construtor que inicializa os endereços do WETH, tokenOne e tokenTwo
     * @param weth Endereço do contrato do token WETH
     * @param tokenOne Endereço do primeiro token (geralmente USDC)
     * @param tokenTwo Endereço do segundo token (geralmente LINK)
     */
    constructor(address weth, address tokenOne, address tokenTwo) AStaticUSDCData(weth, tokenOne) {
        i_tokenTwo = IERC20(tokenTwo);
    }

    /**
     * @return O token LINK utilizado pelo protocolo
     */
    function getTokenTwo() external view returns (IERC20) {
        return i_tokenTwo;
    }
}