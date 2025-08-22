// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {Test} from "forge-std/Test.sol";
import {VaultGuardians} from "../src/protocol/VaultGuardians.sol";
import {VaultGuardianToken} from "../src/dao/VaultGuardianToken.sol";
import {VaultGuardianGovernor} from "../src/dao/VaultGuardianGovernor.sol";
import {NetworkConfig} from "../script/NetworkConfig.s.sol";
import {DeployVaultGuardians} from "../script/DeployVaultGuardians.s.sol";
import {ERC20Mock} from "./mocks/ERC20Mock.sol";
import {IVaultData} from "../src/interfaces/IVaultData.sol";
import {UniswapRouterMock} from "./mocks/UniswapRouterMock.sol";
import {UniswapFactoryMock} from "./mocks/UniswapFactoryMock.sol";
import {AavePoolMock} from "./mocks/AavePoolMock.sol";

/**
 * @title Base_Test
 * @dev Contrato abstrato de teste base que configura o ambiente para testes do protocolo VaultGuardians.
 * Implanta todos os contratos principais, configura mocks para dependências externas (Aave, Uniswap)
 * e rotula os contratos para facilitar a depuração.
 * Inspirado em: https://github.com/sablier-labs/v2-core
 */
abstract contract Base_Test is Test, IVaultData {
    // Contratos principais do protocolo
    VaultGuardians public vaultGuardians;
    VaultGuardianGovernor public vaultGuardianGovernor;
    VaultGuardianToken public vaultGuardianToken;

    // Configuração da rede
    NetworkConfig public networkConfig;

    // Endereços dos protocolos e tokens
    address public aavePool;
    address public uniswapRouter;
    address public wethAddress;
    address public usdcAddress;
    address public linkAddress;

    // Instâncias dos tokens mockados
    ERC20Mock public weth;
    ERC20Mock public usdc;
    ERC20Mock public link;

    // Tokens aTokens mockados do Aave
    ERC20Mock public awethTokenMock;
    ERC20Mock public ausdcTokenMock;
    ERC20Mock public alinkTokenMock;

    // Mocks do Uniswap
    UniswapFactoryMock public uniswapFactoryMock;

    // Contrato de implantação
    DeployVaultGuardians public deployer;

    /*//////////////////////////////////////////////////////////////////////////
                                  FUNÇÃO DE CONFIGURAÇÃO
    //////////////////////////////////////////////////////////////////////////*/

    /**
     * @notice Configura o ambiente de teste.
     * Implanta os contratos principais e inicializa os mocks para interações externas.
     */
    function setUp() public virtual {
        deployer = new DeployVaultGuardians();
        (vaultGuardians, vaultGuardianGovernor, vaultGuardianToken, networkConfig) = deployer.run();

        (aavePool, uniswapRouter, wethAddress, usdcAddress, linkAddress) = networkConfig.activeNetworkConfig();
        weth = ERC20Mock(wethAddress);
        usdc = ERC20Mock(usdcAddress);
        link = ERC20Mock(linkAddress);
        uniswapFactoryMock = UniswapFactoryMock(UniswapRouterMock(uniswapRouter).factory());

        _setupMocks();
        _labelContracts();
    }

    /**
     * @notice Configura os mocks para os protocolos Aave e Uniswap.
     * Apenas executado em redes de teste (não na Mainnet).
     */
    function _setupMocks() internal {
        if (block.chainid != 1) {
            uniswapFactoryMock.updatePairToReturn(uniswapRouter);
            awethTokenMock = new ERC20Mock();
            ausdcTokenMock = new ERC20Mock();
            alinkTokenMock = new ERC20Mock();
            AavePoolMock(aavePool).updateAtokenAddress(wethAddress, address(awethTokenMock));
            AavePoolMock(aavePool).updateAtokenAddress(usdcAddress, address(ausdcTokenMock));
            AavePoolMock(aavePool).updateAtokenAddress(linkAddress, address(alinkTokenMock));

            vm.label({account: address(awethTokenMock), newLabel: "aWETH"});
            vm.label({account: address(ausdcTokenMock), newLabel: "aUSDC"});
            vm.label({account: address(alinkTokenMock), newLabel: "aLINK"});
        }
    }

    /**
     * @notice Rotula os contratos e endereços para facilitar a leitura nos logs de teste.
     */
    function _labelContracts() internal {
        vm.label({account: wethAddress, newLabel: weth.name()});
        vm.label({account: usdcAddress, newLabel: usdc.name()});
        vm.label({account: linkAddress, link.name()});
        vm.label({account: address(vaultGuardians), newLabel: "Vault Guardians"});
        vm.label({account: address(vaultGuardianGovernor), newLabel: "Vault Guardians Governor"});
        vm.label({account: address(vaultGuardianToken), newLabel: "Vault Guardians Token"});
        vm.label({account: address(uniswapRouter), newLabel: "Uniswap Router & Liquidity Token"});
        vm.label({account: address(uniswapFactoryMock), newLabel: "Uniswap Factory"});
    }

    // adicione isso para ser excluído do relatório de cobertura
    function test() public {}
}