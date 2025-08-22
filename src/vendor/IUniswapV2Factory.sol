// SPDX-License-Identifier: MIT

pragma solidity 0.8.20;

/**
 * @dev Interface para a fábrica do Uniswap V2.
 * Permite a criação de pares de tokens e consulta de pares existentes.
 * Fonte: https://github.com/Uniswap/v2-core/blob/master/contracts/interfaces/IUniswapV2Factory.sol
 */
interface IUniswapV2Factory {
    /// @notice Evento emitido quando um novo par é criado
    event PairCreated(address indexed token0, address indexed token1, address pair, uint256);

    /// @notice Retorna o endereço para onde as taxas são enviadas
    function feeTo() external view returns (address);

    /// @notice Retorna o endereço autorizado a alterar o destinatário das taxas
    function feeToSetter() external view returns (address);

    /// @notice Retorna o endereço do par para dois tokens
    /// @param tokenA Endereço do primeiro token
    /// @param tokenB Endereço do segundo token
    /// @return O endereço do contrato do par
    function getPair(address tokenA, address tokenB) external view returns (address pair);

    /// @notice Retorna o endereço do par na posição especificada da lista
    /// @param index Índice do par na lista de todos os pares
    /// @return O endereço do contrato do par
    function allPairs(uint256) external view returns (address pair);

    /// @notice Retorna o número total de pares criados
    /// @return O comprimento da lista de pares
    function allPairsLength() external view returns (uint256);

    /// @notice Cria um novo par para dois tokens
    /// @param tokenA Endereço do primeiro token
    /// @param tokenB Endereço do segundo token
    /// @return O endereço do contrato do par recém-criado
    function createPair(address tokenA, address tokenB) external returns (address pair);

    /// @notice Define o endereço para onde as taxas são enviadas
    /// @param _feeTo Novo endereço do destinatário das taxas
    function setFeeTo(address) external;

    /// @notice Define o endereço autorizado a alterar o destinatário das taxas
    /// @param _feeToSetter Novo endereço do controlador
    function setFeeToSetter(address) external;
}