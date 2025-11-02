// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title Interface for the Aave V3 Price Oracle
 * @notice Provides a function to get asset prices in USD.
 * @dev This is a minimal interface. Prices are returned with 8 decimals.
 */
interface IAaveOracle {
    /**
     * @notice Returns the price of an asset in USD.
     * @dev The price is formatted with 8 decimal places (1 USD = 1e8).
     * @param asset The address of the ERC20 token to price check.
     * @return uint256 The asset's price in USD (with 8 decimals).
     */
    function getAssetPrice(address asset) external view returns (uint256);
}