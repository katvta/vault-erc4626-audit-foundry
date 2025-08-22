// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.19 <0.9.0;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IERC20Metadata} from "@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol";
import {VaultShares} from "../../src/protocol/VaultShares.sol";

import {Fork_Test} from "./Fork.t.sol";

/**
 * @title WethForkTest
 * @dev Teste que valida o comportamento do protocolo VaultGuardians usando um fork da rede principal,
 * focado especificamente no vault de WETH.
 */
contract WethForkTest is Fork_Test {
    address public guardian = makeAddr("guardian");
    address public user = makeAddr("user");

    VaultShares public wethVaultShares;

    uint256 guardianAndDaoCut;
    uint256 stakePrice;
    uint256 mintAmount = 100 ether;

    // Dados de alocação: 500 para manter, 250 para Uniswap, 250 para Aave
    AllocationData allocationData = AllocationData(500, 250, 250);
    // Nova alocação: 0 para manter, 500 para Uniswap, 500 para Aave
    AllocationData newAllocationData = AllocationData(0, 500, 500);

    /**
     * @notice Configura o ambiente de teste chamando a configuração do Fork_Test
     */
    function setUp() public virtual override {
        Fork_Test.setUp();
    }

    /**
     * @dev Modificador que configura um guardian no sistema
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
     * @notice Teste para validar depósitos e saques no vault de WETH
     * (Implementação futura)
     */
    function testDepositAndWithdraw() public {}
}