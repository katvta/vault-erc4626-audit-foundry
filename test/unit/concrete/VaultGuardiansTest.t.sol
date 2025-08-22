// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {Base_Test} from "../../Base.t.sol";
import {VaultShares} from "../../../src/protocol/VaultShares.sol";
import {ERC20Mock} from "../../mocks/ERC20Mock.sol";
import {VaultGuardians, IERC20} from "../../../src/protocol/VaultGuardians.sol";

/**
 * @title VaultGuardiansTest
 * @dev Contrato de teste para as funcionalidades administrativas do contrato VaultGuardians.
 * Testa funções de atualização de parâmetros e recuperação de fundos, acessíveis apenas ao proprietário (DAO).
 */
contract VaultGuardiansTest is Base_Test {
    // Endereço de um usuário comum
    address user = makeAddr("user");

    // Quantidade de tokens para testes
    uint256 mintAmount = 100 ether;

    /**
     * @notice Configura o ambiente de teste chamando a configuração da classe base
     */
    function setUp() public override {
        Base_Test.setUp();
    }

    /**
     * @notice Testa se o preço do stake do guardian pode ser atualizado corretamente pelo proprietário
     */
    function testUpdateGuardianStakePrice() public {
        uint256 newStakePrice = 10;
        vm.prank(vaultGuardians.owner());
        vaultGuardians.updateGuardianStakePrice(newStakePrice);
        assertEq(vaultGuardians.getGuardianStakePrice(), newStakePrice);
    }

    /**
     * @notice Testa que apenas o proprietário pode atualizar o preço do stake do guardian
     */
    function testUpdateGuardianStakePriceOnlyOwner() public {
        uint256 newStakePrice = 10;
        vm.prank(user);
        vm.expectRevert();
        vaultGuardians.updateGuardianStakePrice(newStakePrice);
    }

    /**
     * @notice Testa se a porcentagem de corte do guardian e DAO pode ser atualizada corretamente pelo proprietário
     */
    function testUpdateGuardianAndDaoCut() public {
        uint256 newGuardianAndDaoCut = 10;
        vm.prank(vaultGuardians.owner());
        vaultGuardians.updateGuardianAndDaoCut(newGuardianAndDaoCut);
        assertEq(vaultGuardians.getGuardianAndDaoCut(), newGuardianAndDaoCut);
    }

    /**
     * @notice Testa que apenas o proprietário pode atualizar a porcentagem de corte do guardian e DAO
     */
    function testUpdateGuardianAndDaoCutOnlyOwner() public {
        uint256 newGuardianAndDaoCut = 10;
        vm.prank(user);
        vm.expectRevert();
        vaultGuardians.updateGuardianAndDaoCut(newGuardianAndDaoCut);
    }

    /**
     * @notice Testa se tokens ERC20 excedentes podem ser recuperados (sweep) pelo proprietário
     */
    function testSweepErc20s() public {
        ERC20Mock mock = new ERC20Mock();
        mock.mint(mintAmount, msg.sender);
        vm.prank(msg.sender);
        mock.transfer(address(vaultGuardians), mintAmount);

        uint256 balanceBefore = mock.balanceOf(address(vaultGuardianGovernor));

        vm.prank(vaultGuardians.owner());
        vaultGuardians.sweepErc20s(IERC20(mock));

        uint256 balanceAfter = mock.balanceOf(address(vaultGuardianGovernor));

        assertEq(balanceAfter - balanceBefore, mintAmount);
    }
}