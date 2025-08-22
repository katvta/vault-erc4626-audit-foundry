// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {Governor} from "@openzeppelin/contracts/governance/Governor.sol";
import {GovernorCountingSimple} from "@openzeppelin/contracts/governance/extensions/GovernorCountingSimple.sol";
import {GovernorVotes, IVotes} from "@openzeppelin/contracts/governance/extensions/GovernorVotes.sol";
import {GovernorVotesQuorumFraction} from
    "@openzeppelin/contracts/governance/extensions/GovernorVotesQuorumFraction.sol";

/**
 * @title VaultGuardianGovernor
 * @dev Contrato de governança baseado no módulo Governor do OpenZeppelin.
 * Permite votação utilizando um token de votação (IVotes), com atraso de votação de 1 dia,
 * período de votação de 7 dias e quórum definido como uma fração (4%).
 */
contract VaultGuardianGovernor is Governor, GovernorCountingSimple, GovernorVotes, GovernorVotesQuorumFraction {
    /**
     * @notice Construtor do contrato de governança
     * @param _voteToken O token usado para votação (implementa a interface IVotes)
     */
    constructor(IVotes _voteToken)
        Governor("VaultGuardianGovernor")
        GovernorVotes(_voteToken)
        GovernorVotesQuorumFraction(4) // Define o quórum como 4%
    {}

    /**
     * @notice Define o atraso antes que uma proposta possa ser votada
     * @return O tempo de atraso em segundos (1 dia)
     */
    function votingDelay() public pure override returns (uint256) {
        return 1 days;
    }

    /**
     * @notice Define o período durante o qual uma proposta pode ser votada
     * @return O tempo do período de votação em segundos (7 dias)
     */
    function votingPeriod() public pure override returns (uint256) {
        return 7 days;
    }

    // As seguintes funções são sobrescritas conforme exigido pelo Solidity.

    /**
     * @notice Calcula o número mínimo de votos necessários para atingir o quórum em um bloco específico
     * @param blockNumber O número do bloco para o qual calcular o quórum
     * @return A quantidade de votos necessária para o quórum
     */
    function quorum(uint256 blockNumber)
        public
        view
        override(Governor, GovernorVotesQuorumFraction)
        returns (uint256)
    {
        return super.quorum(blockNumber);
    }
}