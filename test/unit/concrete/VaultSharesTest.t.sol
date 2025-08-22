// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {Base_Test} from "../../Base.t.sol";
import {console} from "forge-std/console.sol";
import {VaultShares} from "../../../src/protocol/VaultShares.sol";
import {ERC20Mock} from "../../mocks/ERC20Mock.sol";
import {VaultShares, IERC20} from "../../../src/protocol/VaultShares.sol";

/**
 * @title VaultSharesTest
 * @dev Contrato de teste para validar a funcionalidade do contrato VaultShares.
 * Testa a configuração inicial, depósitos, saques, atualização de alocação,
 * e a lógica de reinvestimento de fundos.
 */
contract VaultSharesTest is Base_Test {
    // Quantidade de tokens para testes
    uint256 mintAmount = 100 ether;
    // Endereço do guardian
    address guardian = makeAddr("guardian");
    // Endereço do usuário
    address user = makeAddr("user");
    // Dados de alocação iniciais: 500 para manter, 250 para Uniswap, 250 para Aave
    AllocationData allocationData = AllocationData(
        500, // hold
        250, // uniswap
        250  // aave
    );
    // Instância do vault de WETH
    VaultShares public wethVaultShares;
    // Valor padrão do corte para guardian e DAO
    uint256 public defaultGuardianAndDaoCut = 1000;

    // Nova alocação: 0 para manter, 500 para Uniswap, 500 para Aave
    AllocationData newAllocationData = AllocationData(
        0, // hold
        500, // uniswap
        500 // aave
    );

    /**
     * @notice Configura o ambiente de teste chamando a configuração da classe base
     */
    function setUp() public override {
        Base_Test.setUp();
    }

    /**
     * @dev Modificador que configura um guardian do WETH
     * Realiza a cunhagem de WETH, aprovação e criação do vault do guardian
     */
    modifier hasGuardian() {
        weth.mint(mintAmount, guardian);
        vm.startPrank(guardian);
        weth.approve(address(vaultGuardians), mintAmount);
        address wethVault = vaultGuardians.becomeGuardian(allocationData);
        wethVaultShares = VaultShares(wethVault);
        vm.stopPrank();
        _;
    }

    /**
     * @notice Testa se o vault de shares é configurado corretamente
     */
    function testSetupVaultShares() public hasGuardian {
        assertEq(wethVaultShares.getGuardian(), guardian);
        assertEq(wethVaultShares.getGuardianAndDaoCut(), defaultGuardianAndDaoCut);
        assertEq(wethVaultShares.getVaultGuardians(), address(vaultGuardians));
        assertEq(wethVaultShares.getIsActive(), true);
        assertEq(wethVaultShares.getAaveAToken(), address(awethTokenMock));
        assertEq(
            address(wethVaultShares.getUniswapLiquidtyToken()), uniswapFactoryMock.getPair(address(weth), address(weth))
        );
    }

    /**
     * @notice Testa se o vault pode ser desativado corretamente pelo contrato VaultGuardians
     */
    function testSetNotActive() public hasGuardian {
        vm.prank(wethVaultShares.getVaultGuardians());
        wethVaultShares.setNotActive();
        assertEq(wethVaultShares.getIsActive(), false);
    }

    /**
     * @notice Testa que apenas o contrato VaultGuardians pode desativar o vault
     */
    function testOnlyVaultGuardiansCanSetNotActive() public hasGuardian {
        vm.prank(user);
        vm.expectRevert(abi.encodeWithSelector(VaultShares.VaultShares__NotVaultGuardianContract.selector));
        wethVaultShares.setNotActive();
    }

    /**
     * @notice Testa que o vault só pode ser desativado se estiver ativo
     */
    function testOnlyCanSetNotActiveIfActive() public hasGuardian {
        vm.startPrank(wethVaultShares.getVaultGuardians());
        wethVaultShares.setNotActive();
        vm.expectRevert(abi.encodeWithSelector(VaultShares.VaultShares__NotActive.selector));
        wethVaultShares.setNotActive();
        vm.stopPrank();
    }

    /**
     * @notice Testa se a alocação de ativos pode ser atualizada corretamente
     */
    function testUpdateHoldingAllocation() public hasGuardian {
        vm.startPrank(wethVaultShares.getVaultGuardians());
        wethVaultShares.updateHoldingAllocation(newAllocationData);
        assertEq(wethVaultShares.getAllocationData().holdAllocation, newAllocationData.holdAllocation);
        assertEq(wethVaultShares.getAllocationData().uniswapAllocation, newAllocationData.uniswapAllocation);
        assertEq(wethVaultShares.getAllocationData().aaveAllocation, newAllocationData.aaveAllocation);
    }

    /**
     * @notice Testa que apenas o contrato VaultGuardians pode atualizar os dados de alocação
     */
    function testOnlyVaultGuardiansCanUpdateAllocationData() public hasGuardian {
        vm.prank(user);
        vm.expectRevert(abi.encodeWithSelector(VaultShares.VaultShares__NotVaultGuardianContract.selector));
        wethVaultShares.updateHoldingAllocation(newAllocationData);
    }

    /**
     * @notice Testa que os dados de alocação só podem ser atualizados se o vault estiver ativo
     */
    function testOnlyupdateAllocationDataWhenActive() public hasGuardian {
        vm.startPrank(wethVaultShares.getVaultGuardians());
        wethVaultShares.setNotActive();
        vm.expectRevert(abi.encodeWithSelector(VaultShares.VaultShares__NotActive.selector));
        wethVaultShares.updateHoldingAllocation(newAllocationData);
        vm.stopPrank();
    }

    /**
     * @notice Testa que os dados de alocação devem somar 100% (precisão de 1000)
     */
    function testMustUpdateAllocationDataWithCorrectPrecision() public hasGuardian {
        AllocationData memory badAllocationData = AllocationData(0, 200, 500);
        uint256 totalBadAllocationData =
            badAllocationData.holdAllocation + badAllocationData.aaveAllocation + badAllocationData.uniswapAllocation;

        vm.startPrank(wethVaultShares.getVaultGuardians());
        vm.expectRevert(
            abi.encodeWithSelector(VaultShares.VaultShares__AllocationNot100Percent.selector, totalBadAllocationData)
        );
        wethVaultShares.updateHoldingAllocation(badAllocationData);
        vm.stopPrank();
    }

    /**
     * @notice Testa se um usuário pode depositar fundos no vault
     */
    function testUserCanDepositFunds() public hasGuardian {
        weth.mint(mintAmount, user);
        vm.startPrank(user);
        weth.approve(address(wethVaultShares), mintAmount);
        wethVaultShares.deposit(mintAmount, user);

        assert(wethVaultShares.balanceOf(user) > 0);
    }

    /**
     * @notice Testa se o guardian e o DAO recebem shares ao depósito de um usuário
     */
    function testUserDepositsFundsAndDaoAndGuardianGetShares() public hasGuardian {
        uint256 startingGuardianBalance = wethVaultShares.balanceOf(guardian);
        uint256 startingDaoBalance = wethVaultShares.balanceOf(address(vaultGuardians));

        weth.mint(mintAmount, user);
        vm.startPrank(user);
        console.log(wethVaultShares.totalSupply());
        weth.approve(address(wethVaultShares), mintAmount);
        wethVaultShares.deposit(mintAmount, user);

        assert(wethVaultShares.balanceOf(guardian) > startingGuardianBalance);
        assert(wethVaultShares.balanceOf(address(vaultGuardians)) > startingDaoBalance);
    }

    /**
     * @dev Modificador que configura um usuário com depósito no vault
     */
    modifier userIsInvested() {
        weth.mint(mintAmount, user);
        vm.startPrank(user);
        weth.approve(address(wethVaultShares), mintAmount);
        wethVaultShares.deposit(mintAmount, user);
        vm.stopPrank();
        _;
    }

    /**
     * @notice Testa se o reinvestimento de fundos (rebalance) mantém o mesmo resultado
     */
    function testRebalanceResultsInTheSameOutcome() public hasGuardian userIsInvested {
        uint256 startingUniswapLiquidityTokensBalance =
            IERC20(wethVaultShares.getUniswapLiquidtyToken()).balanceOf(address(wethVaultShares));
        uint256 startingAaveAtokensBalance = IERC20(wethVaultShares.getAaveAToken()).balanceOf(address(wethVaultShares));

        wethVaultShares.rebalanceFunds();

        assertEq(
            IERC20(wethVaultShares.getUniswapLiquidtyToken()).balanceOf(address(wethVaultShares)),
            startingUniswapLiquidityTokensBalance
        );
        assertEq(
            IERC20(wethVaultShares.getAaveAToken()).balanceOf(address(wethVaultShares)), startingAaveAtokensBalance
        );
    }

    /**
     * @notice Testa se um usuário pode retirar fundos do vault
     */
    function testWithdraw() public hasGuardian userIsInvested {
        uint256 startingBalance = weth.balanceOf(user);
        uint256 startingSharesBalance = wethVaultShares.balanceOf(user);
        uint256 amoutToWithdraw = 1 ether;

        vm.prank(user);
        wethVaultShares.withdraw(amoutToWithdraw, user, user);

        assertEq(weth.balanceOf(user), startingBalance + amoutToWithdraw);
        assert(wethVaultShares.balanceOf(user) < startingSharesBalance);
    }

    /**
     * @notice Testa se um usuário pode resgatar shares por ativos subjacentes
     */
    function testRedeem() public hasGuardian userIsInvested {
        uint256 startingBalance = weth.balanceOf(user);
        uint256 startingSharesBalance = wethVaultShares.balanceOf(user);
        uint256 amoutToRedeem = 1 ether;

        vm.prank(user);
        wethVaultShares.redeem(amoutToRedeem, user, user);

        assert(weth.balanceOf(user) > startingBalance);
        assertEq(wethVaultShares.balanceOf(user), startingSharesBalance - amoutToRedeem);
    }
}