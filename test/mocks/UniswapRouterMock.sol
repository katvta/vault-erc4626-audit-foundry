// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

// import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {ERC20Mock} from "./ERC20Mock.sol";
import {IUniswapV2Router01} from "../../src/vendor/IUniswapV2Router01.sol";

/**
 * @title UniswapRouterMock
 * @dev Contrato mock que simula o comportamento do roteador do Uniswap V2 para testes.
 * Permite simular a adição/remoção de liquidez e a realização de swaps de tokens.
 * Herda de ERC20Mock para emitir tokens LP simulados.
 */
contract UniswapRouterMock is IUniswapV2Router01, ERC20Mock {
    // Endereço da fábrica do Uniswap
    address s_factory;
    // Endereço do token WETH
    address s_weth;

    /**
     * @notice Construtor do mock do roteador
     * @param newFactory Endereço da fábrica do Uniswap
     * @param weth Endereço do token WETH
     */
    constructor(address newFactory, address weth) {
        s_factory = newFactory;
        s_weth = weth;
    }

    /**
     * @notice Atualiza o endereço da fábrica do Uniswap
     * @param newFactory Novo endereço da fábrica
     */
    function updateFactory(address newFactory) public {
        s_factory = newFactory;
    }

    /**
     * @notice Retorna o endereço da fábrica do Uniswap
     * @return O endereço da fábrica
     */
    function factory() external view returns (address) {
        return s_factory;
    }

    /**
     * @notice Retorna o endereço do token WETH
     * @return O endereço do WETH
     */
    function WETH() external view returns (address) {
        return s_weth;
    }

    /**
     * @notice Simula a adição de liquidez a um par de tokens
     * @param tokenA Endereço do primeiro token
     * @param tokenB Endereço do segundo token
     * @param amountADesired Montante desejado do token A
     * @param amountBDesired Montante desejado do token B
     * @param amountAMin (não utilizado) Montante mínimo aceitável do token A
     * @param amountBMin (não utilizado) Montante mínimo aceitável do token B
     * @param to (não utilizado) Endereço que receberá os tokens LP
     * @param deadline (não utilizado) Timestamp após o qual a transação não será mais válida
     * @return amountA Montante de token A adicionado
     * @return amountB Montante de token B adicionado
     * @return liquidity Quantidade de tokens LP gerados (sempre 0 neste mock)
     */
    function addLiquidity(
        address tokenA,
        address tokenB,
        uint256 amountADesired,
        uint256 amountBDesired,
        uint256,
        uint256,
        address,
        uint256
    ) external returns (uint256 amountA, uint256 amountB, uint256 liquidity) {
        ERC20Mock(tokenA).transferFrom(msg.sender, address(this), amountADesired);
        ERC20Mock(tokenB).transferFrom(msg.sender, address(this), amountBDesired);
        _mint(msg.sender, liquidity);
        return (amountADesired, amountBDesired, 0);
    }

    /**
     * @notice Simula a remoção de liquidez de um par de tokens
     * @param tokenA Endereço do primeiro token
     * @param tokenB Endereço do segundo token
     * @param liquidity (não utilizado) Quantidade de tokens LP a serem queimados
     * @param amountAMin (não utilizado) Montante mínimo aceitável do token A
     * @param amountBMin (não utilizado) Montante mínimo aceitável do token B
     * @param to Endereço que receberá os tokens retirados
     * @param deadline (não utilizado) Timestamp após o qual a transação não será mais válida
     * @return amountA Montante de token A retirado
     * @return amountB Montante de token B retirado
     */
    function removeLiquidity(address tokenA, address tokenB, uint256, uint256, uint256, address to, uint256)
        external
        returns (uint256 amountA, uint256 amountB)
    {
        uint256 tokenABalance = ERC20Mock(tokenA).balanceOf(address(this));
        uint256 tokenBBalance = ERC20Mock(tokenB).balanceOf(address(this));

        ERC20Mock(tokenA).transfer(to, tokenABalance);
        ERC20Mock(tokenB).transfer(to, tokenBBalance);
        return (tokenABalance, tokenBBalance);
    }

    /**
     * @notice Simula um swap fornecendo um montante exato de tokens de saída
     * @param amountOut Montante exato de tokens de saída desejado
     * @param amountInMax Montante máximo de tokens de entrada permitido
     * @param path Caminho de troca (array de endereços de tokens)
     * @param to Endereço que receberá os tokens de saída
     * @param deadline (não utilizado) Timestamp após o qual a transação não será mais válida
     * @return amounts Array com os montantes de entrada e saída
     */
    function swapTokensForExactTokens(
        uint256 amountOut,
        uint256 amountInMax,
        address[] calldata path,
        address to,
        uint256
    ) external returns (uint256[] memory amounts) {
        ERC20Mock(path[0]).transferFrom(msg.sender, address(this), amountInMax);
        ERC20Mock(path[1]).mint(amountOut, to);
        amounts = new uint256[](2);
        amounts[0] = amountInMax;
        amounts[1] = amountOut;
    }

    /**
     * @notice Simula um swap fornecendo um montante exato de tokens de entrada
     * @param amountIn Montante exato de tokens de entrada
     * @param amountOutMin Montante mínimo aceitável de tokens de saída
     * @param path Caminho de troca (array de endereços de tokens)
     * @param to Endereço que receberá os tokens de saída
     * @param deadline (não utilizado) Timestamp após o qual a transação não será mais válida
     * @return amounts Array com os montantes de entrada e saída
     */
    function swapExactTokensForTokens(
        uint256 amountIn,
        uint256 amountOutMin,
        address[] calldata path,
        address to,
        uint256
    ) external returns (uint256[] memory amounts) {
        ERC20Mock(path[0]).transferFrom(msg.sender, address(this), amountIn);
        ERC20Mock(path[1]).mint(amountOutMin, to);
        amounts = new uint256[](2);
        amounts[0] = amountIn;
        amounts[1] = amountOutMin;
    }

    // adicione isso para ser excluído do relatório de cobertura
    function testA() public {}
}