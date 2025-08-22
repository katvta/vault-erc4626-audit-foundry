// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {Base_Test} from "../../Base.t.sol";
import {VaultShares} from "../../../src/protocol/VaultShares.sol";
import {IERC20} from "../../../src/protocol/VaultGuardians.sol";
import {ERC20Mock} from "../../mocks/ERC20Mock.sol";
import {VaultGuardiansBase} from "../../../src/protocol/VaultGuardiansBase.sol";

/**
 * @title VaultGuardiansDaoTest
 * @dev Contrato de teste para validar a configuração inicial do módulo de governança (DAO) do VaultGuardians.
 * Verifica a propriedade e o saldo inicial do token de governança (VaultGuardianToken).
 */
contract VaultGuardiansDaoTest is Base_Test {
    /**
     * @notice Configura o ambiente de teste chamando a configuração da classe base
     */
    function setUp() public override {
        Base_Test.setUp();
    }

    /**
     * @notice Testa se a configuração inicial do DAO está correta
     * Verifica que:
     * - O saldo inicial do token de governança para o remetente da mensagem é zero
     * - O proprietário do token de governança é o contrato VaultGuardians
     */
    function testDaoSetupIsCorrect() public {
        assertEq(vaultGuardianToken.balanceOf(msg.sender), 0);
        assertEq(vaultGuardianToken.owner(), address(vaultGuardians));
    }
}