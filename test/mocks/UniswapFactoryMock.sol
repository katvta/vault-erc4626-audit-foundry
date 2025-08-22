// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IUniswapV2Factory} from "../../src/vendor/IUniswapV2Factory.sol";

/**
 * @title UniswapFactoryMock
 * @dev Contrato mock que simula o comportamento da fábrica do Uniswap V2 para testes.
 * Permite simular a criação de pares e a consulta de pares existentes.
 */
contract UniswapFactoryMock is IUniswapV2Factory {
    address zero = address(0);
    uint256 zero_value = 0;
    uint256 doSomething = 0;

    // Armazena o endereço do par a ser retornado pelo getPair
    address pairToReturn;

    /**
     * @notice Atualiza o endereço do par que será retornado pelo método getPair
     * @param pair O endereço do contrato do par
     */
    function updatePairToReturn(address pair) public {
        pairToReturn = pair;
    }

    /**
     * @notice Função reservada para atualizar endereços de pares (implementação futura)
     */
    function updatePairsAddress() public {}

    /**
     * @notice Retorna o endereço para onde as taxas são enviadas (sempre zero neste mock)
     */
    function feeTo() external view returns (address) {
        return zero;
    }

    /**
     * @notice Retorna o endereço autorizado a alterar o destinatário das taxas (sempre zero neste mock)
     */
    function feeToSetter() external view returns (address) {
        return zero;
    }

    /**
     * @notice Retorna o endereço de um par para dois tokens
     * @return O endereço do contrato do par (definido por updatePairToReturn)
     */
    function getPair(address, /*tokenA*/ address /*tokenB*/ ) external view returns (address pair) {
        return pairToReturn;
    }

    /**
     * @notice Retorna o endereço de um par na posição especificada (não implementado)
     */
    function allPairs(uint256) external view returns (address pair) {}

    /**
     * @notice Retorna o número total de pares criados (sempre zero neste mock)
     */
    function allPairsLength() external view returns (uint256) {
        return zero_value;
    }

    /**
     * @notice Simula a criação de um novo par
     * @dev Incrementa um contador para rastrear chamadas
     * @return O endereço zero (não cria um par real)
     */
    function createPair(address, /* tokenA */ address /* tokenB */ ) external returns (address pair) {
        doSomething = doSomething + 1;
        return zero;
    }

    /**
     * @notice Simula a definição do endereço para onde as taxas são enviadas
     */
    function setFeeTo(address) external {}

    /**
     * @notice Simula a definição do endereço autorizado a alterar o destinatário das taxas
     */
    function setFeeToSetter(address) external {}

    // adicione isso para ser excluído do relatório de cobertura
    function test() public {}
}