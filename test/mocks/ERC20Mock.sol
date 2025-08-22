// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/**
 * @title ERC20Mock
 * @dev Contrato mock que simula um token ERC20 para testes.
 * Permite cunhagem e queima de tokens por qualquer chamador.
 */
contract ERC20Mock is ERC20 {
    /**
     * @notice Construtor do token mock
     * Define o nome "Mock ERC20" e o símbolo "ME"
     */
    constructor() ERC20("Mock ERC20", "ME") {}

    /**
     * @notice Cunha uma quantidade específica de tokens para um endereço
     * @param amount Quantidade de tokens a serem cunhados
     * @param to Endereço que receberá os tokens
     */
    function mint(uint256 amount, address to) external {
        _mint(to, amount);
    }

    /**
     * @notice Queima uma quantidade específica de tokens de um endereço
     * @param amount Quantidade de tokens a serem queimados
     * @param from Endereço do qual os tokens serão queimados
     */
    function burn(uint256 amount, address from) external {
        _burn(from, amount);
    }

    // adicione isso para ser excluído do relatório de cobertura
    function test() public {}
}