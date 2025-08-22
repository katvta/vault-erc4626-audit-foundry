// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {ERC20Permit, Nonces} from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Permit.sol";
import {ERC20Votes} from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Votes.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title VaultGuardianToken
 * @dev Token de governança ERC20 que combina funcionalidades de permit (assinaturas EIP-2612),
 * votação (ERC20Votes) e controle de propriedade (Ownable).
 * Permite ao proprietário cunhar novos tokens.
 */
contract VaultGuardianToken is ERC20, ERC20Permit, ERC20Votes, Ownable {
    /**
     * @notice Construtor do token de governança
     * Inicializa o nome e símbolo do token, configura o permit e define o proprietário.
     */
    constructor() ERC20("VaultGuardianToken", "VGT") ERC20Permit("VaultGuardianToken") Ownable(msg.sender) {}

    // As seguintes funções são sobrescritas conforme exigido pelo Solidity.

    /**
     * @dev Atualiza o estado do token (saldo e checkpoints de votação).
     * Sobrescreve as implementações de ERC20 e ERC20Votes.
     * @param from Conta de origem (pode ser address(0) para mint)
     * @param to Conta de destino (pode ser address(0) para burn)
     * @param value Quantidade de tokens a transferir
     */
    function _update(address from, address to, uint256 value) internal override(ERC20, ERC20Votes) {
        super._update(from, to, value);
    }

    /**
     * @dev Retorna o nonce atual para um endereço, usado em assinaturas EIP-2612.
     * Combina a funcionalidade de ERC20Permit e Nonces.
     * @param ownerOfNonce Endereço do proprietário do nonce
     * @return O valor do nonce
     */
    function nonces(address ownerOfNonce) public view override(ERC20Permit, Nonces) returns (uint256) {
        return super.nonces(ownerOfNonce);
    }

    /**
     * @notice Permite ao proprietário cunhar uma quantidade específica de tokens para um endereço.
     * @param to Endereço que receberá os tokens cunhados
     * @param amount Quantidade de tokens a serem cunhados
     */
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
}