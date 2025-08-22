// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {IPool, DataTypes} from "../../src/vendor/IPool.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/**
 * @title AavePoolMock
 * @dev Contrato mock que simula o comportamento do Pool do Aave v3 para testes.
 * Permite simular depósitos (supply), saques (withdraw) e consulta de dados da reserva.
 * Mapeia ativos para seus respectivos aTokens.
 */
contract AavePoolMock is IPool {
    // Mapeia um ativo para o endereço do seu aToken correspondente
    mapping(address => address) public s_assetToAtoken;

    /**
     * @notice Atualiza o endereço do aToken para um ativo específico
     * @param asset O endereço do ativo subjacente
     * @param aToken O endereço do aToken correspondente
     */
    function updateAtokenAddress(address asset, address aToken) public {
        s_assetToAtoken[asset] = aToken;
    }

    /**
     * @notice Simula o fornecimento de um ativo ao pool (como empréstimo)
     * @param asset O endereço do ativo a ser fornecido
     * @param amount A quantidade do ativo a ser fornecida
     * @param onBehalfOf (não utilizado) Endereço que receberá os aTokens
     * @param referralCode (não utilizado) Código de indicação
     */
    function supply(address asset, uint256 amount, address, /* onBehalfOf */ uint16 /* referralCode */ ) external {
        IERC20(asset).transferFrom(msg.sender, address(this), amount);
    }

    /**
     * @notice Simula a retirada de um ativo do pool
     * @param asset O endereço do ativo a ser retirado
     * @param amount A quantidade do ativo a ser retirada
     * @param to O endereço que receberá os fundos
     * @return A quantidade retirada (mesma que a solicitada)
     */
    function withdraw(address asset, uint256 amount, address to) external returns (uint256) {
        IERC20(asset).transfer(to, amount);
        return amount;
    }

    /**
     * @notice Retorna dados simulados da reserva para um ativo
     * @param asset O endereço do ativo subjacente da reserva
     * @return Um objeto ReserveData com dados mockados, incluindo o endereço do aToken
     */
    function getReserveData(address asset) external view returns (DataTypes.ReserveData memory) {
        DataTypes.ReserveConfigurationMap memory map = DataTypes.ReserveConfigurationMap({data: 0});
        return DataTypes.ReserveData({
            // armazena a configuração da reserva
            configuration: map,
            // índice de liquidez. Exprimido em ray
            liquidityIndex: 0,
            // taxa de fornecimento atual. Exprimida em ray
            currentLiquidityRate: 0,
            // índice de empréstimo variável. Exprimido em ray
            variableBorrowIndex: 0,
            // taxa de empréstimo variável atual. Exprimida em ray
            currentVariableBorrowRate: 0,
            // taxa de empréstimo estável atual. Exprimida em ray
            currentStableBorrowRate: 0,
            // timestamp da última atualização
            lastUpdateTimestamp: 0,
            // id da reserva. Representa a posição na lista de reservas ativas
            id: 0,
            // endereço do aToken
            aTokenAddress: s_assetToAtoken[asset],
            // endereço do token de dívida estável
            stableDebtTokenAddress: address(0),
            // endereço do token de dívida variável
            variableDebtTokenAddress: address(0),
            // endereço da estratégia de taxa de juros
            interestRateStrategyAddress: address(0),
            // saldo acumulado no tesouro, escalonado
            accruedToTreasury: 0,
            // aTokens desacompanhados pendentes cunhados através do recurso de ponte
            unbacked: 0,
            // dívida pendente tomada contra este ativo no modo de isolamento
            isolationModeTotalDebt: 0
        });
    }

    // adicione isso para ser excluído do relatório de cobertura
    function test() public {}
}
