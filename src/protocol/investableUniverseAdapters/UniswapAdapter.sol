// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {IUniswapV2Router01} from "../../vendor/IUniswapV2Router01.sol";
import {IUniswapV2Factory} from "../../vendor/IUniswapV2Factory.sol";
import {AStaticUSDCData, IERC20} from "../../abstract/AStaticUSDCData.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

/**
 * @title UniswapAdapter
 * @dev Contrato que atua como adaptador para interagir com o Uniswap V2.
 * Permite que um vault de ativos forneça liquidez a um par no Uniswap,
 * convertendo metade do seu ativo subjacente em um token de contraparte (WETH ou USDC)
 * e adicionando ambos como liquidez ao pool.
 */
contract UniswapAdapter is AStaticUSDCData {
    error UniswapAdapter__TransferFailed();

    using SafeERC20 for IERC20;

    // Roteador do Uniswap V2, definido como imutável
    IUniswapV2Router01 internal immutable i_uniswapRouter;
    // Fábrica do Uniswap V2, definida como imutável
    IUniswapV2Factory internal immutable i_uniswapFactory;

    // Array temporário para armazenar o caminho de swap
    address[] private s_pathArray;

    // Eventos para auditoria
    event UniswapInvested(uint256 tokenAmount, uint256 wethAmount, uint256 liquidity);
    event UniswapDivested(uint256 tokenAmount, uint256 wethAmount);

    /**
     * @notice Construtor do adaptador Uniswap
     * @param uniswapRouter Endereço do roteador do Uniswap V2
     * @param weth Endereço do token WETH
     * @param tokenOne Endereço do primeiro token (geralmente USDC)
     */
    constructor(address uniswapRouter, address weth, address tokenOne) AStaticUSDCData(weth, tokenOne) {
        i_uniswapRouter = IUniswapV2Router01(uniswapRouter);
        i_uniswapFactory = IUniswapV2Factory(IUniswapV2Router01(i_uniswapRouter).factory());
    }

    // slither-disable-start reentrancy-eth
    // slither-disable-start reentrancy-benign
    // slither-disable-start reentrancy-events
    /**
     * @notice O vault possui apenas um tipo de token de ativo. No entanto, precisamos fornecer liquidez no Uniswap em um par.
     * @notice Portanto, trocamos metade do token subjacente do vault por WETH se o ativo for USDC ou WETH.
     * @notice Se o ativo for WETH, trocamos metade por USDC (tokenOne).
     * @notice Os tokens obtidos são então adicionados como liquidez ao pool do Uniswap, e os tokens LP são cunhados para o vault.
     * @param token O token subjacente do vault
     * @param amount A quantidade do token subjacente do vault a ser usada para o investimento
     */
    function _uniswapInvest(IERC20 token, uint256 amount) internal {
        // Define o token de contraparte: se o token for WETH, usa USDC; caso contrário, usa WETH
        IERC20 counterPartyToken = token == i_weth ? i_tokenOne : i_weth;
        // Metade do montante será trocado
        uint256 amountOfTokenToSwap = amount / 2;
        // Define o caminho de troca: [token de entrada, token de saída]
        s_pathArray = [address(token), address(counterPartyToken)];

        // Aprova o roteador do Uniswap para gastar o token
        bool succ = token.approve(address(i_uniswapRouter), amountOfTokenToSwap);
        if (!succ) {
            revert UniswapAdapter__TransferFailed();
        }

        // Realiza a troca de tokens
        uint256[] memory amounts = i_uniswapRouter.swapExactTokensForTokens({
            amountIn: amountOfTokenToSwap,
            amountOutMin: 0,
            path: s_pathArray,
            to: address(this),
            deadline: block.timestamp
        });

        // Aprova o token de contraparte para adicionar liquidez
        succ = counterPartyToken.approve(address(i_uniswapRouter), amounts[1]);
        if (!succ) {
            revert UniswapAdapter__TransferFailed();
        }
        // Aprova a parte restante do token original
        succ = token.approve(address(i_uniswapRouter), amountOfTokenToSwap + amounts[0]);
        if (!succ) {
            revert UniswapAdapter__TransferFailed();
        }

        // Adiciona liquidez ao par no Uniswap
        (uint256 tokenAmount, uint256 counterPartyTokenAmount, uint256 liquidity) = i_uniswapRouter.addLiquidity({
            tokenA: address(token),
            tokenB: address(counterPartyToken),
            amountADesired: amountOfTokenToSwap + amounts[0],
            amountBDesired: amounts[1],
            amountAMin: 0,
            amountBMin: 0,
            to: address(this),
            deadline: block.timestamp
        });

        // Emite evento de investimento
        emit UniswapInvested(tokenAmount, counterPartyTokenAmount, liquidity);
    }

    /**
     * @notice Os tokens LP da liquidez fornecida são queimados.
     * @notice O outro token (que não é o ativo subjacente do vault) é trocado de volta pelo ativo subjacente.
     * @param token O token subjacente do vault
     * @param liquidityAmount A quantidade de tokens LP a serem queimados
     * @return amountOfAssetReturned A quantidade do ativo subjacente retornada após o desinvestimento
     */
    function _uniswapDivest(IERC20 token, uint256 liquidityAmount) internal returns (uint256 amountOfAssetReturned) {
        IERC20 counterPartyToken = token == i_weth ? i_tokenOne : i_weth;

        // Remove a liquidez do pool
        (uint256 tokenAmount, uint256 counterPartyTokenAmount) = i_uniswapRouter.removeLiquidity({
            tokenA: address(token),
            tokenB: address(counterPartyToken),
            liquidity: liquidityAmount,
            amountAMin: 0,
            amountBMin: 0,
            to: address(this),
            deadline: block.timestamp
        });

        // Define o caminho para trocar o token de contraparte de volta
        s_pathArray = [address(counterPartyToken), address(token)];

        // Realiza a troca de volta
        uint256[] memory amounts = i_uniswapRouter.swapExactTokensForTokens({
            amountIn: counterPartyTokenAmount,
            amountOutMin: 0,
            path: s_pathArray,
            to: address(this),
            deadline: block.timestamp
        });

        // Emite evento de desinvestimento
        emit UniswapDivested(tokenAmount, amounts[1]);
        amountOfAssetReturned = amounts[1];
    }
    // slither-disable-end reentrancy-benign
    // slither-disable-end reentrancy-events
    // slither-disable-end reentrancy-eth
}