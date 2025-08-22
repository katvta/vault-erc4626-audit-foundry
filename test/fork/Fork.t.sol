// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.19 <0.9.0;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IERC20Metadata} from "@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol";

import {Base_Test} from "../Base.t.sol";

/**
 * @dev Contrato abstrato de teste que realiza um fork da rede principal do Ethereum.
 * Utilizado para testar interações com contratos reais em um ambiente simulado.
 */
abstract contract Fork_Test is Base_Test {
    // Endereço do pool do Aave na rede Ethereum Mainnet
    address constant AAVE_POOL = 0x87870Bca3F3fD6335C3F4ce8392D69350B4fA4E2;

    /*//////////////////////////////////////////////////////////////////////////
                                  FUNÇÃO DE CONFIGURAÇÃO
    //////////////////////////////////////////////////////////////////////////*/

    /**
     * @notice Configura o ambiente de teste realizando um fork da Ethereum Mainnet
     * em um número de bloco específico.
     */
    function setUp() public virtual override {
        // Realiza um fork da Ethereum Mainnet em um bloco específico
        vm.createSelectFork({blockNumber: 18_377_723, urlOrAlias: "mainnet"});

        // A configuração base é executada após a seleção do fork para garantir
        // que os contratos de teste sejam implantados na rede bifurcada
        Base_Test.setUp();

        // Função opcional para rotular contratos (atualmente comentada)
        // labelContracts();
    }

    /**
     * @notice Testa se o fork foi configurado corretamente verificando o chainId
     */
    function testForkWorks() public {
        assertEq(block.chainid, 1);
    }

    /**
     * @notice Testa se o fork está acessando os endereços corretos dos contratos
     */
    function testForkGetsCorrectAddresses() public {
        assertEq(AAVE_POOL, vaultGuardians.getAavePool());
    }

    // // Adicione isso para ser excluído do relatório de cobertura
    // function testA() public {}
}