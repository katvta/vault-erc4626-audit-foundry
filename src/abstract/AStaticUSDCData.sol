// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {AStaticWethData} from "./AStaticWethData.sol";

/**
 * @dev Contrato abstrato que estende AStaticWethData para incluir dados e configurações
 * para um segundo token, especificamente o USDC.
 * Define o token USDC aceito pelo protocolo e constantes associadas ao seu vault.
 */
abstract contract AStaticUSDCData is AStaticWethData {
    // Token ERC20 imutável (destinado a ser o USDC)
    IERC20 internal immutable i_tokenOne;
    // Nome do vault para o token um
    string public constant TOKEN_ONE_VAULT_NAME = "Vault Guardian USDC";
    // Símbolo do vault para o token um
    string public constant TOKEN_ONE_VAULT_SYMBOL = "vgUSDC";

    /**
     * @notice Construtor que inicializa os endereços do WETH e do tokenOne
     * @param weth Endereço do contrato do token WETH
     * @param tokenOne Endereço do primeiro token (geralmente USDC)
     */
    constructor(address weth, address tokenOne) AStaticWethData(weth) {
        i_tokenOne = IERC20(tokenOne);
    }

    /**
     * @return O token USDC utilizado pelo protocolo
     */
    function getTokenOne() external view returns (IERC20) {
        return i_tokenOne;
    }
}