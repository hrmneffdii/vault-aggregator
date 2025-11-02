// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import {IPool} from "../interfaces/IPool.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IERC20Metadata} from "@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol";
import {IAaveOracle} from "../interfaces/IAaveOracle.sol";

/**
 * @title Aave V3 Strategy Library
 * @notice A library to simplify common interactions with the Aave V3 Pool.
 * @dev All actions (supply, borrow, repay, etc.) are performed by
 * and on behalf of the *calling contract* (address(this)).
 * Token-pulling functions (supply, repay, liquidate) pull funds
 * from the `msg.sender` of the call.
 */
library AaveStrategy {
    /**
     * @notice Supplies an asset to the Aave V3 pool.
     * @dev Pulls tokens from `msg.sender`, approves the pool,
     * and supplies them on behalf of the calling contract.
     * @param pool The Aave V3 IPool contract address.
     * @param token The address of the asset to supply.
     * @param amount The amount of the asset to supply.
     * @param onBehalfOf The address who receives the aToken.
     */
    function supply(IPool pool, address token, uint256 amount, address onBehalfOf) public {
        IERC20(token).transferFrom(msg.sender, address(this), amount);
        IERC20(token).approve(address(pool), amount);
        pool.supply(token, amount, onBehalfOf, 0);
    }

    /**
     * @notice Borrows an asset from the Aave V3 pool.
     * @dev Borrows on behalf of the calling contract (address(this)).
     * @param pool The Aave V3 IPool contract address.
     * @param token The address of the asset to borrow.
     * @param amount The amount to borrow.
     * @param interestModel The interest rate mode (1 for Stable, 2 for Variable).
     * @param referralCode The referral code (0 for none).
     * @param onBehalfOf The receiver of borrowing
     */
    function borrow(
        IPool pool,
        address token,
        uint256 amount,
        uint256 interestModel,
        uint16 referralCode,
        address onBehalfOf
    ) public {
        pool.borrow({
            asset: token,
            amount: amount,
            interestRateMode: interestModel,
            referralCode: referralCode,
            onBehalfOf: onBehalfOf
        });
    }

    /**
     * @notice Repays the full variable debt for an asset to the Aave V3 pool.
     * @dev If the contract's balance is insufficient, it pulls the
     * remaining required amount from `msg.sender` to cover the full debt.
     * @param pool The Aave V3 IPool contract address.
     * @param token The address of the asset to repay.
     * @return repaid The amount actually repaid to the pool.
     */
    function repay(IPool pool, address token, uint256 interestRateMode) public returns (uint256) {
        uint256 balance = IERC20(token).balanceOf(address(this));
        uint256 debt = getVariableDebt(pool, token);

        if (debt > balance) {
            uint256 needBalance = debt - balance;
            IERC20(token).transferFrom(msg.sender, address(this), needBalance);
        }

        IERC20(token).approve(address(pool), debt);

        uint256 repaid = pool.repay(token, debt, interestRateMode, address(this));

        return repaid;
    }

    /**
     * @notice Withdraws an asset from the Aave V3 pool.
     * @dev Withdraws the specified amount of the underlying asset to
     * the calling contract (address(this)).
     * @param pool The Aave V3 IPool contract address.
     * @param token The address of the underlying asset to withdraw.
     * @param amount The amount to withdraw.
     * @return The amount actually withdrawn.
     */
    function withdraw(IPool pool, address token, uint256 amount, address onBehalfOf) public returns (uint256) {
        return pool.withdraw(token, amount, onBehalfOf);
    }

    /**
     * @notice Gets the supply balance (aToken balance) of this contract.
     * @param pool The Aave V3 IPool contract address.
     * @param token The address of the underlying supplied asset.
     * @return The aToken balance of the calling contract, which represents its supply.
     */
    function getSupplyBalance(IPool pool, address token) public view returns (uint256) {
        IPool.ReserveData memory results = pool.getReserveData(token);
        return IERC20(results.aTokenAddress).balanceOf(address(this));
    }

    /**
     * @notice Approximates the maximum amount of a specific token that can be borrowed.
     * @dev Fetches the contract's available borrow power (in USD/base currency)
     * and converts it to a token amount using the Aave oracle price.
     * @param pool The Aave V3 IPool contract address.
     * @param oracle The IAaveOracle to get asset prices.
     * @param token The address of the asset to check.
     * @return The approximate maximum borrowable amount of the specified token.
     */
    function approxMaxBorrow(IPool pool, IAaveOracle oracle, address token) public view returns (uint256) {
        uint256 price = oracle.getAssetPrice(token); // Price is in 1e8
        uint256 decimals = IERC20Metadata(token).decimals();

        // Get available borrow power in the base currency (e.g., USD or ETH)
        (,, uint256 availableBorrowsBase,,,) = pool.getUserAccountData(address(this));

        return availableBorrowsBase * (10 ** decimals) / price;
    }

    /**
     * @notice Gets the health factor of the calling contract.
     * @param pool The Aave V3 IPool contract address.
     * @return The health factor (1e18 precision).
     */
    function getHealthFactor(IPool pool) public view returns (uint256) {
        (,,,,, uint256 healthFactor) = pool.getUserAccountData(address(this));
        return healthFactor;
    }

    /**
     * @notice Gets the variable debt balance of this contract for a specific token.
     * @dev This is the balance of the variable debt token (e.g., `variableDebtUSDC`).
     * @param pool The Aave V3 IPool contract address.
     * @param token The address of the underlying borrowed asset.
     * @return The amount of variable debt owed by the calling contract.
     */
    function getVariableDebt(IPool pool, address token) public view returns (uint256) {
        IPool.ReserveData memory reserve = pool.getReserveData(token);
        return IERC20(reserve.variableDebtTokenAddress).balanceOf(address(this));
    }
}
