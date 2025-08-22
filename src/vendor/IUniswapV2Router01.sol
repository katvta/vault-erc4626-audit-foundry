// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

/**
 * @dev Interface parcial do roteador Uniswap V2 (versão 01).
 * Define os métodos essenciais para adicionar/remover liquidez e realizar swaps de tokens.
 * Fonte: https://github.com/Uniswap/v2-periphery/blob/master/contracts/interfaces/IUniswapV2Router01.sol
 */
interface IUniswapV2Router01 {
    /// @notice Retorna o endereço da fábrica do Uniswap V2
    function factory() external view returns (address);

    /// @notice Retorna o endereço do token WETH
    function WETH() external view returns (address);

    /**
     * @notice Adiciona liquidez a um par de tokens
     * @param tokenA Endereço do primeiro token
     * @param tokenB Endereço do segundo token
     * @param amountADesired Montante desejado do token A
     * @param amountBDesired Montante desejado do token B
     * @param amountAMin Montante mínimo aceitável do token A
     * @param amountBMin Montante mínimo aceitável do token B
     * @param to Endereço que receberá os tokens LP
     * @param deadline Timestamp após o qual a transação não será mais válida
     * @return amountA Montante de token A adicionado
     * @return amountB Montante de token B adicionado
     * @return liquidity Quantidade de tokens LP gerados
     */
    function addLiquidity(
        address tokenA,
        address tokenB,
        uint256 amountADesired,
        uint256 amountBDesired,
        uint256 amountAMin,
        uint256 amountBMin,
        address to,
        uint256 deadline
    ) external returns (uint256 amountA, uint256 amountB, uint256 liquidity);

    /**
     * @notice Remove liquidez de um par de tokens
     * @param tokenA Endereço do primeiro token
     * @param tokenB Endereço do segundo token
     * @param liquidity Quantidade de tokens LP a serem queimados
     * @param amountAMin Montante mínimo aceitável do token A
     * @param amountBMin Montante mínimo aceitável do token B
     * @param to Endereço que receberá os tokens retirados
     * @param deadline Timestamp após o qual a transação não será mais válida
     * @return amountA Montante de token A retirado
     * @return amountB Montante de token B retirado
     */
    function removeLiquidity(
        address tokenA,
        address tokenB,
        uint256 liquidity,
        uint256 amountAMin,
        uint256 amountBMin,
        address to,
        uint256 deadline
    ) external returns (uint256 amountA, uint256 amountB);

    // A função removeLiquidityWithPermit está comentada, indicando que não é utilizada neste contexto
    // function removeLiquidityWithPermit(
    //     address tokenA,
    //     address tokenB,
    //     uint256 liquidity,
    //     uint256 amountAMin,
    //     uint256 amountBMin,
    //     address to,
    //     uint256 deadline,
    //     bool approveMax,
    //     uint8 v,
    //     bytes32 r,
    //     bytes32 s
    // ) external returns (uint256 amountA, uint256 amountB);

    /**
     * @notice Realiza um swap fornecendo um montante exato de tokens de saída
     * @param amountOut Montante exato de tokens de saída desejado
     * @param amountInMax Montante máximo de tokens de entrada permitido
     * @param path Caminho de troca (array de endereços de tokens)
     * @param to Endereço que receberá os tokens de saída
     * @param deadline Timestamp após o qual a transação não será mais válida
     * @return amounts Array com os montantes de cada token no caminho
     */
    function swapTokensForExactTokens(
        uint256 amountOut,
        uint256 amountInMax,
        address[] calldata path,
        address to,
        uint256 deadline
    ) external returns (uint256[] memory amounts);

    /**
     * @notice Realiza um swap fornecendo um montante exato de tokens de entrada
     * @param amountIn Montante exato de tokens de entrada
     * @param amountOutMin Montante mínimo aceitável de tokens de saída
     * @param path Caminho de troca (array de endereços de tokens)
     * @param to Endereço que receberá os tokens de saída
     * @param deadline Timestamp após o qual a transação não será mais válida
     * @return amounts Array com os montantes de cada token no caminho
     */
    function swapExactTokensForTokens(
        uint256 amountIn,
        uint256 amountOutMin,
        address[] calldata path,
        address to,
        uint256 deadline
    ) external returns (uint256[] memory amounts);
}