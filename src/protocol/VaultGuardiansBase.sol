// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {VaultShares} from "./VaultShares.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IVaultShares, IVaultData} from "../interfaces/IVaultShares.sol";
import {AStaticTokenData, IERC20} from "../abstract/AStaticTokenData.sol";
import {VaultGuardianToken} from "../dao/VaultGuardianToken.sol";

/*
 * @title VaultGuardiansBase
 * @author Vault Guardian
 * @notice Este contrato é o contrato base para o contrato VaultGuardians.
 * @notice Ele inclui toda a funcionalidade de um usuário ou guardian interagindo com o protocolo.
 */

contract VaultGuardiansBase is AStaticTokenData, IVaultData {
    using SafeERC20 for IERC20;

    error VaultGuardiansBase__NotEnoughWeth(uint256 amount, uint256 amountNeeded);
    error VaultGuardiansBase__NotAGuardian(address guardianAddress, IERC20 token);
    error VaultGuardiansBase__CantQuitGuardianWithNonWethVaults(address guardianAddress);
    error VaultGuardiansBase__CantQuitWethWithThisFunction();
    error VaultGuardiansBase__TransferFailed();
    error VaultGuardiansBase__FeeTooSmall(uint256 fee, uint256 requiredFee);
    error VaultGuardiansBase__NotApprovedToken(address token);

    /*//////////////////////////////////////////////////////////////
                           DECLARAÇÕES DE TIPOS
    //////////////////////////////////////////////////////////////*/

    /*//////////////////////////////////////////////////////////////
                            VARIÁVEIS DE ESTADO
    //////////////////////////////////////////////////////////////*/
    address private immutable i_aavePool;
    address private immutable i_uniswapV2Router;
    VaultGuardianToken private immutable i_vgToken;

    uint256 private constant GUARDIAN_FEE = 0.1 ether;

    // Valores atualizáveis pelo DAO
    uint256 internal s_guardianStakePrice = 10 ether;
    uint256 internal s_guardianAndDaoCut = 1000;

    // Endereço do guardian mapeado para o ativo, mapeado para os dados de alocação
    mapping(address guardianAddress => mapping(IERC20 asset => IVaultShares vaultShares)) private s_guardians;
    mapping(address token => bool approved) private s_isApprovedToken;

    /*//////////////////////////////////////////////////////////////
                                 EVENTOS
    //////////////////////////////////////////////////////////////*/
    event GuardianAdded(address guardianAddress, IERC20 token);
    event GaurdianRemoved(address guardianAddress, IERC20 token);
    event InvestedInGuardian(address guardianAddress, IERC20 token, uint256 amount);
    event DinvestedFromGuardian(address guardianAddress, IERC20 token, uint256 amount);
    event GuardianUpdatedHoldingAllocation(address guardianAddress, IERC20 token);

    /*//////////////////////////////////////////////////////////////
                               MODIFICADORES
    //////////////////////////////////////////////////////////////*/
    modifier onlyGuardian(IERC20 token) {
        if (address(s_guardians[msg.sender][token]) == address(0)) {
            revert VaultGuardiansBase__NotAGuardian(msg.sender, token);
        }
        _;
    }

    /*//////////////////////////////////////////////////////////////
                               FUNÇÕES
    //////////////////////////////////////////////////////////////*/
    constructor(
        address aavePool,
        address uniswapV2Router,
        address weth,
        address tokenOne, // USDC
        address tokenTwo, // LINK
        address vgToken
    ) AStaticTokenData(weth, tokenOne, tokenTwo) {
        s_isApprovedToken[weth] = true;
        s_isApprovedToken[tokenOne] = true;
        s_isApprovedToken[tokenTwo] = true;

        i_aavePool = aavePool;
        i_uniswapV2Router = uniswapV2Router;
        i_vgToken = VaultGuardianToken(vgToken);
    }

    /*//////////////////////////////////////////////////////////////
                           FUNÇÕES EXTERNAS
    //////////////////////////////////////////////////////////////*/
    /*
     * @notice Permite que um usuário torne-se um guardian
     * @notice Ele deve enviar um valor em ETH igual à taxa e um valor em WETH igual ao preço do stake
     * 
     * @param wethAllocationData Os dados de alocação para o vault de WETH
     */
    function becomeGuardian(AllocationData memory wethAllocationData) external returns (address) {
        VaultShares wethVault =
        new VaultShares(IVaultShares.ConstructorData({
            asset: i_weth,
            vaultName: WETH_VAULT_NAME,
            vaultSymbol: WETH_VAULT_SYMBOL,
            guardian: msg.sender,
            allocationData: wethAllocationData,
            aavePool: i_aavePool,
            uniswapRouter: i_uniswapV2Router,
            guardianAndDaoCut: s_guardianAndDaoCut,
            vaultGuardians: address(this),
            weth: address(i_weth),
            usdc: address(i_tokenOne)
        }));
        return _becomeTokenGuardian(i_weth, wethVault);
    }

    /**
     * @notice Permite que qualquer pessoa torne-se um guardian de vault para qualquer um dos outros tokens suportados (USDC, LINK)
     * @notice No entanto, apenas guardians de vault de WETH podem se tornar guardians para outros tokens
     * @param allocationData Uma estrutura indicando a proporção de tokens do ativo a manter, investir no Aave e no Uniswap (com base na estratégia do Vault Guardian)
     * @param token O token para o qual se tornar um Guardian de Vault
     */
    function becomeTokenGuardian(AllocationData memory allocationData, IERC20 token)
        external
        onlyGuardian(i_weth)
        returns (address)
    {
        //slither-disable-next-line uninitialized-local
        VaultShares tokenVault;
        if (address(token) == address(i_tokenOne)) {
            tokenVault =
            new VaultShares(IVaultShares.ConstructorData({
                asset: token,
                vaultName: TOKEN_ONE_VAULT_NAME,
                vaultSymbol: TOKEN_ONE_VAULT_SYMBOL,
                guardian: msg.sender,
                allocationData: allocationData,
                aavePool: i_aavePool,
                uniswapRouter: i_uniswapV2Router,
                guardianAndDaoCut: s_guardianAndDaoCut,
                vaultGuardians: address(this),
                weth: address(i_weth),
                usdc: address(i_tokenOne)
            }));
        } else if (address(token) == address(i_tokenTwo)) {
            tokenVault =
            new VaultShares(IVaultShares.ConstructorData({
                asset: token,
                vaultName: TOKEN_TWO_VAULT_NAME,
                vaultSymbol: TOKEN_TWO_VAULT_SYMBOL,
                guardian: msg.sender,
                allocationData: allocationData,
                aavePool: i_aavePool,
                uniswapRouter: i_uniswapV2Router,
                guardianAndDaoCut: s_guardianAndDaoCut,
                vaultGuardians: address(this),
                weth: address(i_weth),
                usdc: address(i_tokenOne)
            }));
        } else {
            revert VaultGuardiansBase__NotApprovedToken(address(token));
        }
        return _becomeTokenGuardian(token, tokenVault);
    }

    /*
     * @notice Permite que um guardian saia
     * @dev Isso só funcionará se ele tiver apenas um vault de WETH restante; um guardian não pode sair se tiver outros vaults
     * @dev Ele precisará aprovar este contrato para gastar seus tokens de shares
     * @dev Isso definirá o vault como não ativo, o que significa que os usuários só poderão retirar tokens, e não mais depositar no vault
     * @dev Os tokens também não deverão mais ser investidos nos protocolos
     */
    function quitGuardian() external onlyGuardian(i_weth) returns (uint256) {
        if (_guardianHasNonWethVaults(msg.sender)) {
            revert VaultGuardiansBase__CantQuitGuardianWithNonWethVaults(msg.sender);
        }
        return _quitGuardian(i_weth);
    }

    /*
     * Veja VaultGuardiansBase::quitGuardian()
     * A única diferença aqui é que esta função é para vaults não-WETH
     */
    function quitGuardian(IERC20 token) external onlyGuardian(token) returns (uint256) {
        if (token == i_weth) {
            revert VaultGuardiansBase__CantQuitWethWithThisFunction();
        }
        return _quitGuardian(token);
    }

    /**
     * @notice Allows Vault Guardians to update their allocation ratio (and thus, their strategy of investment)
     * @param token The token vault whose allocation ratio is to be updated
     * @param tokenAllocationData The new allocation data
     */
    function updateHoldingAllocation(IERC20 token, AllocationData memory tokenAllocationData)
        external
        onlyGuardian(token)
    {
        emit GuardianUpdatedHoldingAllocation(msg.sender, token);
        s_guardians[msg.sender][token].updateHoldingAllocation(tokenAllocationData);
    }

    /*//////////////////////////////////////////////////////////////
                            PUBLIC FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /*//////////////////////////////////////////////////////////////
                           INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /*//////////////////////////////////////////////////////////////
                           PRIVATE FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    function _quitGuardian(IERC20 token) private returns (uint256) {
        IVaultShares tokenVault = IVaultShares(s_guardians[msg.sender][token]);
        s_guardians[msg.sender][token] = IVaultShares(address(0));
        emit GaurdianRemoved(msg.sender, token);
        tokenVault.setNotActive();
        uint256 maxRedeemable = tokenVault.maxRedeem(msg.sender);
        uint256 numberOfAssetsReturned = tokenVault.redeem(maxRedeemable, msg.sender, msg.sender);
        return numberOfAssetsReturned;
    }

    /**
     * @notice Checks if the vault guardian is owner of vaults other than WETH vaults
     * @param guardian the vault guardian
     */
    function _guardianHasNonWethVaults(address guardian) private view returns (bool) {
        if (address(s_guardians[guardian][i_tokenOne]) != address(0)) {
            return true;
        } else {
            return address(s_guardians[guardian][i_tokenTwo]) != address(0);
        }
    }

    // slither-disable-start reentrancy-eth
    /*
     * @notice allows a user to become a guardian
     * @notice guardians are given a VaultGuardianToken as payment
     * @param token the token that the guardian will be guarding
     * @param tokenVault the vault that the guardian will be guarding
     */
    function _becomeTokenGuardian(IERC20 token, VaultShares tokenVault) private returns (address) {
        s_guardians[msg.sender][token] = IVaultShares(address(tokenVault));
        emit GuardianAdded(msg.sender, token);
        i_vgToken.mint(msg.sender, s_guardianStakePrice);
        token.safeTransferFrom(msg.sender, address(this), s_guardianStakePrice);
        bool succ = token.approve(address(tokenVault), s_guardianStakePrice);
        if (!succ) {
            revert VaultGuardiansBase__TransferFailed();
        }
        uint256 shares = tokenVault.deposit(s_guardianStakePrice, msg.sender);
        if (shares == 0) {
            revert VaultGuardiansBase__TransferFailed();
        }
        return address(tokenVault);
    }
    // slither-disable-end reentrancy-eth

    /*//////////////////////////////////////////////////////////////
                   INTERNAL AND PRIVATE VIEW AND PURE
    //////////////////////////////////////////////////////////////*/

    /*//////////////////////////////////////////////////////////////
                   EXTERNAL AND PUBLIC VIEW AND PURE
    //////////////////////////////////////////////////////////////*/
    /**
     * @notice Gets the vault for a given vault guardian and a given asset token
     * @param guardian the vault guardian
     * @param token the vault's underlying asset token
     */
    function getVaultFromGuardianAndToken(address guardian, IERC20 token) external view returns (IVaultShares) {
        return s_guardians[guardian][token];
    }

    /**
     * @notice Checks if the given token is supported by the protocol
     * @param token the token to check for
     */
    function isApprovedToken(address token) external view returns (bool) {
        return s_isApprovedToken[token];
    }

    /**
     * @return Address of the Aave pool
     */
    function getAavePool() external view returns (address) {
        return i_aavePool;
    }

    /**
     * @return Address of the Uniswap v2 router
     */
    function getUniswapV2Router() external view returns (address) {
        return i_uniswapV2Router;
    }

    /**
     * @return Retrieves the stake price that users have to stake to become vault guardians
     */
    function getGuardianStakePrice() external view returns (uint256) {
        return s_guardianStakePrice;
    }

    /**
     * @return The ratio of the amount in vaults that goes to the vault guardians and the DAO
     */
    function getGuardianAndDaoCut() external view returns (uint256) {
        return s_guardianAndDaoCut;
    }
}
