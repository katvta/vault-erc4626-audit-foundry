// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {Base_Test} from "../../Base.t.sol";
import {VaultShares} from "../../../src/protocol/VaultShares.sol";
import {IERC20} from "../../../src/protocol/VaultGuardians.sol";
import {ERC20Mock} from "../../mocks/ERC20Mock.sol";
import {VaultGuardiansBase} from "../../../src/protocol/VaultGuardiansBase.sol";

import {VaultGuardians} from "../../../src/protocol/VaultGuardians.sol";
import {VaultGuardianGovernor} from "../../../src/dao/VaultGuardianGovernor.sol";
import {VaultGuardianToken} from "../../../src/dao/VaultGuardianToken.sol";
import {console} from "forge-std/console.sol";

/**
 * @title VaultGuardiansBaseTest
 * @dev Contrato de teste para as funcionalidades base do VaultGuardians.
 * Testa a lógica de se tornar e sair como guardian, atualização de alocação,
 * e validações de acesso, usando tokens simulados (mocks).
 */
contract VaultGuardiansBaseTest is Base_Test {
    // Endereços dos participantes do teste
    address public guardian = makeAddr("guardian");
    address public user = makeAddr("user");

    // Instâncias dos vaults de ativos
    VaultShares public wethVaultShares;
    VaultShares public usdcVaultShares;
    VaultShares public linkVaultShares;

    // Parâmetros de configuração
    uint256 guardianAndDaoCut;
    uint256 stakePrice;
    uint256 mintAmount = 100 ether;

    // Dados de alocação: 500 para manter, 250 para Uniswap, 250 para Aave
    AllocationData allocationData = AllocationData(500, 250, 250);
    // Nova alocação: 0 para manter, 500 para Uniswap, 500 para Aave
    AllocationData newAllocationData = AllocationData(0, 500, 500);

    /*//////////////////////////////////////////////////////////////
                                 EVENTOS
    //////////////////////////////////////////////////////////////*/
    event GuardianAdded(address guardianAddress, IERC20 token);
    event GaurdianRemoved(address guardianAddress, IERC20 token);
    event InvestedInGuardian(address guardianAddress, IERC20 token, uint256 amount);
    event DinvestedFromGuardian(address guardianAddress, IERC20 token, uint256 amount);
    event GuardianUpdatedHoldingAllocation(address guardianAddress, IERC20 token);

    /**
     * @notice Configura o ambiente de teste
     */
    function setUp() public override {
        Base_Test.setUp();
        guardianAndDaoCut = vaultGuardians.getGuardianAndDaoCut();
        stakePrice = vaultGuardians.getGuardianStakePrice();
    }

    /**
     * @notice Testa se o ambiente está configurado para uma rede não-fork (teste local)
     */
    function testDefaultsToNonFork() public view {
        assert(block.chainid != 1);
    }

    /**
     * @notice Testa se a configuração inicial adiciona corretamente os tokens e pools aprovados
     */
    function testSetupAddsTokensAndPools() public {
        assertEq(vaultGuardians.isApprovedToken(usdcAddress), true);
        assertEq(vaultGuardians.isApprovedToken(linkAddress), true);
        assertEq(vaultGuardians.isApprovedToken(wethAddress), true);

        assertEq(address(vaultGuardians.getWeth()), wethAddress);
        assertEq(address(vaultGuardians.getTokenOne()), usdcAddress);
        assertEq(address(vaultGuardians.getTokenTwo()), linkAddress);

        assertEq(vaultGuardians.getAavePool(), aavePool);
        assertEq(vaultGuardians.getUniswapV2Router(), uniswapRouter);
    }

    /**
     * @notice Testa se um usuário pode se tornar um guardian do WETH
     */
    function testBecomeGuardian() public {
        weth.mint(mintAmount, guardian);
        vm.startPrank(guardian);
        weth.approve(address(vaultGuardians), mintAmount);
        address wethVault = vaultGuardians.becomeGuardian(allocationData);
        vm.stopPrank();

        assertEq(address(vaultGuardians.getVaultFromGuardianAndToken(guardian, weth)), wethVault);
    }

    /**
     * @notice Testa se o preço do stake é debitado corretamente ao se tornar guardian
     */
    function testBecomeGuardianMovesStakePrice() public {
        weth.mint(mintAmount, guardian);

        vm.startPrank(guardian);
        uint256 wethBalanceBefore = weth.balanceOf(address(guardian));
        weth.approve(address(vaultGuardians), mintAmount);
        vaultGuardians.becomeGuardian(allocationData);
        vm.stopPrank();

        uint256 wethBalanceAfter = weth.balanceOf(address(guardian));
        assertEq(wethBalanceBefore - wethBalanceAfter, vaultGuardians.getGuardianStakePrice());
    }

    /**
     * @notice Testa se o evento GuardianAdded é emitido ao se tornar guardian
     */
    function testBecomeGuardianEmitsEvent() public {
        weth.mint(mintAmount, guardian);

        vm.startPrank(guardian);
        weth.approve(address(vaultGuardians), mintAmount);
        vm.expectEmit(false, false, false, true, address(vaultGuardians));
        emit GuardianAdded(guardian, weth);
        vaultGuardians.becomeGuardian(allocationData);
        vm.stopPrank();
    }

    /**
     * @notice Testa que não é possível se tornar guardian de outro token sem ser guardian do WETH
     */
    function testCantBecomeTokenGuardianWithoutBeingAWethGuardian() public {
        usdc.mint(mintAmount, guardian);
        vm.startPrank(guardian);
        usdc.approve(address(vaultGuardians), mintAmount);
        vm.expectRevert(
            abi.encodeWithSelector(
                VaultGuardiansBase.VaultGuardiansBase__NotAGuardian.selector, guardian, address(weth)
            )
        );
        vaultGuardians.becomeTokenGuardian(allocationData, usdc);
        vm.stopPrank();
    }

    /**
     * @dev Modificador que configura um guardian do WETH para testes subsequentes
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
     * @notice Testa se o evento GuardianUpdatedHoldingAllocation é emitido ao atualizar a alocação
     */
    function testUpdatedHoldingAllocationEmitsEvent() public hasGuardian {
        vm.startPrank(guardian);
        vm.expectEmit(false, false, false, true, address(vaultGuardians));
        emit GuardianUpdatedHoldingAllocation(guardian, weth);
        vaultGuardians.updateHoldingAllocation(weth, newAllocationData);
        vm.stopPrank();
    }

    /**
     * @notice Testa que apenas o guardian pode atualizar sua alocação
     */
    function testOnlyGuardianCanUpdateHoldingAllocation() public hasGuardian {
        vm.startPrank(user);
        vm.expectRevert(
            abi.encodeWithSelector(VaultGuardiansBase.VaultGuardiansBase__NotAGuardian.selector, user, weth)
        );
        vaultGuardians.updateHoldingAllocation(weth, newAllocationData);
        vm.stopPrank();
    }

    /**
     * @notice Testa se um guardian pode sair corretamente
     */
    function testQuitGuardian() public hasGuardian {
        vm.startPrank(guardian);
        wethVaultShares.approve(address(vaultGuardians), mintAmount);
        vaultGuardians.quitGuardian();
        vm.stopPrank();

        assertEq(address(vaultGuardians.getVaultFromGuardianAndToken(guardian, weth)), address(0));
    }

    /**
     * @notice Testa se o evento GaurdianRemoved é emitido ao sair como guardian
     */
    function testQuitGuardianEmitsEvent() public hasGuardian {
        vm.startPrank(guardian);
        wethVaultShares.approve(address(vaultGuardians), mintAmount);
        vm.expectEmit(false, false, false, true, address(vaultGuardians));
        emit GaurdianRemoved(guardian, weth);
        vaultGuardians.quitGuardian();
        vm.stopPrank();
    }

    /**
     * @notice Testa se um guardian do WETH pode se tornar guardian de outro token (ex: USDC)
     */
    function testBecomeTokenGuardian() public hasGuardian {
        usdc.mint(mintAmount, guardian);
        vm.startPrank(guardian);
        usdc.approve(address(vaultGuardians), mintAmount);
        address tokenVault = vaultGuardians.becomeTokenGuardian(allocationData, usdc);
        usdcVaultShares = VaultShares(tokenVault);
        vm.stopPrank();

        assertEq(address(vaultGuardians.getVaultFromGuardianAndToken(guardian, usdc)), tokenVault);
    }

    /**
     * @notice Testa que não é possível se tornar guardian de um token não aprovado
     */
    function testBecomeTokenGuardianOnlyApprovedTokens() public hasGuardian {
        ERC20Mock mockToken = new ERC20Mock();
        mockToken.mint(mintAmount, guardian);
        vm.startPrank(guardian);
        mockToken.approve(address(vaultGuardians), mintAmount);

        vm.expectRevert(
            abi.encodeWithSelector(VaultGuardiansBase.VaultGuardiansBase__NotApprovedToken.selector, address(mockToken))
        );
        vaultGuardians.becomeTokenGuardian(allocationData, mockToken);
        vm.stopPrank();
    }

    /**
     * @notice Testa se o nome e símbolo do vault são corretos para o token USDC
     */
    function testBecomeTokenGuardianTokenOneName() public hasGuardian {
        usdc.mint(mintAmount, guardian);
        vm.startPrank(guardian);
        usdc.approve(address(vaultGuardians), mintAmount);
        address tokenVault = vaultGuardians.becomeTokenGuardian(allocationData, usdc);
        usdcVaultShares = VaultShares(tokenVault);
        vm.stopPrank();

        assertEq(usdcVaultShares.name(), vaultGuardians.TOKEN_ONE_VAULT_NAME());
        assertEq(usdcVaultShares.symbol(), vaultGuardians.TOKEN_ONE_VAULT_SYMBOL());
    }

    /**
     * @notice Testa se o evento GuardianAdded é emitido ao se tornar guardian de um token secundário (ex: LINK)
     */
    function testBecomeTokenGuardianTokenTwoNameEmitsEvent() public hasGuardian {
        link.mint(mintAmount, guardian);
        vm.startPrank(guardian);
        link.approve(address(vaultGuardians), mintAmount);

        vm.expectEmit(false, false, false, true, address(vaultGuardians));
        emit GuardianAdded(guardian, link);
        vaultGuardians.becomeTokenGuardian(allocationData, link);
        vm.stopPrank();
    }

    /**
     * @dev Modificador que configura um guardian de token secundário (ex: USDC) para testes subsequentes
     */
    modifier hasTokenGuardian() {
        usdc.mint(mintAmount, guardian);
        vm.startPrank(guardian);
        usdc.approve(address(vaultGuardians), mintAmount);
        address tokenVault = vaultGuardians.becomeTokenGuardian(allocationData, usdc);
        usdcVaultShares = VaultShares(tokenVault);
        vm.stopPrank();
        _;
    }

    /**
     * @notice Testa que não é possível sair do WETH se ainda possui outros vaults
     */
    function testCantQuitWethGuardianWithTokens() public hasGuardian hasTokenGuardian {
        vm.startPrank(guardian);
        usdcVaultShares.approve(address(vaultGuardians), mintAmount);
        vm.expectRevert(
            abi.encodeWithSelector(VaultGuardiansBase.VaultGuardiansBase__CantQuitWethWithThisFunction.selector)
        );
        vaultGuardians.quitGuardian(weth);
        vm.stopPrank();
    }

    /**
     * @notice Testa que não é possível usar quitGuardian(weth) para sair do WETH
     */
    function testCantQuitWethGuardianWithTokenQuit() public hasGuardian {
        vm.startPrank(guardian);
        wethVaultShares.approve(address(vaultGuardians), mintAmount);
        vm.expectRevert(
            abi.encodeWithSelector(VaultGuardiansBase.VaultGuardiansBase__CantQuitWethWithThisFunction.selector)
        );
        vaultGuardians.quitGuardian(weth);
        vm.stopPrank();
    }

    /**
     * @notice Testa que não é possível sair do WETH com quitGuardian() se possui outros tokens
     */
    function testCantQuitWethWithOtherTokens() public hasGuardian hasTokenGuardian {
        vm.startPrank(guardian);
        usdcVaultShares.approve(address(vaultGuardians), mintAmount);
        vm.expectRevert(
            abi.encodeWithSelector(VaultGuardiansBase.VaultGuardiansBase__CantQuitWethWithThisFunction.selector)
        );
        vaultGuardians.quitGuardian();
        vm.stopPrank();
    }

    /*//////////////////////////////////////////////////////////////
                               TESTES DE VISÃO
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Testa se getVaultFromGuardianAndToken retorna os vaults corretos
     */
    function testGetVault() public hasGuardian hasTokenGuardian {
        assertEq(address(vaultGuardians.getVaultFromGuardianAndToken(guardian, weth)), address(wethVaultShares));
        assertEq(address(vaultGuardians.getVaultFromGuardianAndToken(guardian, usdc)), address(usdcVaultShares));
    }

    /**
     * @notice Testa se os tokens padrão são aprovados
     */
    function testIsApprovedToken() public {
        assertEq(vaultGuardians.isApprovedToken(usdcAddress), true);
        assertEq(vaultGuardians.isApprovedToken(linkAddress), true);
        assertEq(vaultGuardians.isApprovedToken(wethAddress), true);
    }

    /**
     * @notice Testa que um token mock não é aprovado
     */
    function testIsNotApprovedToken() public {
        ERC20Mock mock = new ERC20Mock();
        assertEq(vaultGuardians.isApprovedToken(address(mock)), false);
    }

    /**
     * @notice Testa se o endereço do pool do Aave é retornado corretamente
     */
    function testGetAavePool() public {
        assertEq(vaultGuardians.getAavePool(), aavePool);
    }

    /**
     * @notice Testa se o endereço do roteador do Uniswap é retornado corretamente
     */
    function testGetUniswapV2Router() public {
        assertEq(vaultGuardians.getUniswapV2Router(), uniswapRouter);
    }

    /**
     * @notice Testa se o preço do stake do guardian é retornado corretamente
     */
    function testGetGuardianStakePrice() public {
        assertEq(vaultGuardians.getGuardianStakePrice(), stakePrice);
    }

    /**
     * @notice Testa se o corte do guardian e DAO é retornado corretamente
     */
    function testGetGuardianDaoAndCut() public {
        assertEq(vaultGuardians.getGuardianAndDaoCut(), guardianAndDaoCut);
    }
}
