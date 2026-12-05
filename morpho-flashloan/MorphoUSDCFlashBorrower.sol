
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/*
 * Minimal Morpho Blue USDC Flash Loan Borrower.
 *
 * Network: Ethereum Mainnet
 * Morpho Blue: 0xBBBBBbbBBb9cC5e90e3b3Af64bdAF62C37EEFFCb
 * Native USDC: 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48
 *
 * This is an educational no-op example:
 * borrow -> callback -> approve repayment -> repay.
 */

interface IERC20Minimal {
    function balanceOf(address account)
        external
        view
        returns (uint256);

    function approve(address spender, uint256 amount)
        external
        returns (bool);
}

interface IMorphoBlue {
    function flashLoan(
        address token,
        uint256 assets,
        bytes calldata data
    ) external;
}

interface IMorphoFlashLoanCallback {
    function onMorphoFlashLoan(
        uint256 assets,
        bytes calldata data
    ) external;
}

contract MorphoUSDCFlashBorrower
    is IMorphoFlashLoanCallback
{
    // Ethereum Mainnet Morpho Blue
    address public constant MORPHO =
        0xBBBBBbbBBb9cC5e90e3b3Af64bdAF62C37EEFFCb;

    // Ethereum Mainnet native USDC (6 decimals)
    address public constant USDC =
        0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48;

    // Contract deployer
    address public immutable OWNER;

    modifier onlyOwner() {
        require(msg.sender == OWNER, "Not owner");
        _;
    }

    constructor() {
        OWNER = msg.sender;
    }

    /*
     * Start a USDC flash loan.
     *
     * Input is expressed in whole USDC:
     * 100       = 100 USDC
     * 1000000   = 1 million USDC
     * 50000000  = 50 million USDC
     */
    function startFlashLoan(
        uint256 amountUsdc
    ) external onlyOwner {

        require(amountUsdc > 0, "Amount is zero");

        // USDC has 6 decimal places.
        uint256 amount = amountUsdc * 1e6;

        // Check Morpho's actual USDC balance.
        uint256 available =
            IERC20Minimal(USDC).balanceOf(MORPHO);

        require(
            available >= amount,
            "Insufficient Morpho USDC balance"
        );

        // Initiate the flash loan.
        // The callback receives the requested amount
        // and the original owner address.
        IMorphoBlue(MORPHO).flashLoan(
            USDC,
            amount,
            abi.encode(amount, msg.sender)
        );
    }

    /*
     * Morpho calls this function after transferring USDC.
     */
    function onMorphoFlashLoan(
        uint256 assets,
        bytes calldata data
    ) external override {

        // Only Morpho can invoke this callback.
        require(
            msg.sender == MORPHO,
            "Only Morpho"
        );

        // Validate the requested amount and initiator.
        (
            uint256 expectedAmount,
            address initiator
        ) = abi.decode(data, (uint256, address));

        require(
            initiator == OWNER,
            "Invalid initiator"
        );

        require(
            assets == expectedAmount,
            "Unexpected loan amount"
        );

        // No additional operation in this example.
        // Approve Morpho to collect the principal.
        //
        // Reset allowance first for compatibility
        // with tokens requiring zero-before-nonzero approval.
        require(
            IERC20Minimal(USDC).approve(MORPHO, 0),
            "Approval reset failed"
        );

        require(
            IERC20Minimal(USDC).approve(MORPHO, assets),
            "Repayment approval failed"
        );
    }
}
