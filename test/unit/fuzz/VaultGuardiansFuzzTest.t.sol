// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {Base_Test} from "../../Base.t.sol";
import {VaultShares} from "../../../src/protocol/VaultShares.sol";
import {IERC20} from "../../../src/protocol/VaultGuardians.sol";
import {ERC20Mock} from "../../mocks/ERC20Mock.sol";
import {VaultGuardiansBase} from "../../../src/protocol/VaultGuardiansBase.sol";

/**
 * @title VaultGuardiansFuzzTest
 * @dev Contrato de teste para validação da função de transferência de propriedade (transferOwnership)
 * do contrato VaultGuardians usando testes de fuzzing.
 */
contract VaultGuardiansFuzzTest is Base_Test {
    // Evento emitido quando a propriedade é transferida
    event OwnershipTransferred(address oldOwner, address newOwner);

    /**
     * @notice Configura o ambiente de teste chamando a configuração da classe base
     */
    function setUp() public override {
        Base_Test.setUp();
    }

    /**
     * @notice Teste de fuzzing para validar a transferência de propriedade
     * @param newOwner Endereço para o qual a propriedade será transferida
     * @dev Assume que o novo proprietário não é o endereço zero
     */
    function testFuzz_transferOwner(address newOwner) public {
        vm.assume(newOwner != address(0));

        vm.startPrank(vaultGuardians.owner());
        vaultGuardians.transferOwnership(newOwner);
        vm.stopPrank();

        assertEq(vaultGuardians.owner(), newOwner);
    }
}