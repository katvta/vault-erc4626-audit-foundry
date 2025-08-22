// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {DataTypes} from "./DataTypes.sol";

/**
 * @dev Interface parcial do contrato Pool do Aave V3.
 * Define os métodos necessários para fornecer e retirar ativos, além de consultar dados da reserva.
 * Fonte: https://github.com/aave/aave-v3-core/blob/master/contracts/interfaces/IPool.sol
 */
interface IPool {
    /**
     * @notice Fornece um montante (`amount`) de um ativo subjacente à reserva, recebendo em troca tokens aTokens correspondentes.
     * - Ex: O usuário fornece 100 USDC e recebe 100 aUSDC.
     * @param asset O endereço do ativo subjacente a ser fornecido.
     * @param amount O montante a ser fornecido.
     * @param onBehalfOf O endereço que receberá os aTokens. Pode ser o mesmo que `msg.sender` se o usuário desejar recebê-los em sua própria carteira,
     * ou um endereço diferente se o beneficiário dos aTokens for outra carteira.
     * @param referralCode Código usado para registrar o integrador que originou a operação, com potenciais recompensas.
     *   Use 0 se a ação for executada diretamente pelo usuário, sem intermediários.
     */
    function supply(address asset, uint256 amount, address onBehalfOf, uint16 referralCode) external;

    /**
     * @notice Retira um montante (`amount`) de um ativo subjacente da reserva, queimando os aTokens equivalentes de propriedade do usuário.
     * - Ex: O usuário possui 100 aUSDC, chama withdraw() e recebe 100 USDC, queimando os 100 aUSDC.
     * @param asset O endereço do ativo subjacente a ser retirado.
     * @param amount O montante subjacente a ser retirado.
     *   - Envie o valor type(uint256).max para retirar todo o saldo de aTokens.
     * @param to O endereço que receberá o ativo subjacente. Pode ser o mesmo que `msg.sender` se o usuário desejar recebê-lo em sua própria carteira,
     * ou um endereço diferente se o beneficiário for outra carteira.
     * @return O montante final retirado.
     */
    function withdraw(address asset, uint256 amount, address to) external returns (uint256);

    /**
     * @notice Retorna o estado e a configuração da reserva.
     * @param asset O endereço do ativo subjacente da reserva.
     * @return Os dados de estado e configuração da reserva.
     */
    function getReserveData(address asset) external view returns (DataTypes.ReserveData memory);
}