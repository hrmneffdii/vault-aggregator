// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title IPool (Aave V3)
 * @notice Minimal interface for the Aave V3 Pool.
 * @dev Contains core functions for supplying, borrowing, withdrawing, repaying,
 * liquidating, and fetching user/reserve data.
 */
interface IPool {
    /**
     * @notice A bitmap structure packing reserve configuration data.
     */
    struct ReserveConfigurationMap {
        uint256 data;
    }

    /**
     * @notice Main data structure for a specific reserve.
     */
    struct ReserveData {
        ReserveConfigurationMap configuration;
        uint128 liquidityIndex;
        uint128 currentLiquidityRate;
        uint128 variableBorrowIndex;
        uint128 currentVariableBorrowRate;
        uint128 currentStableBorrowRate;
        uint40 lastUpdateTimestamp;
        uint16 id;
        address aTokenAddress;
        address stableDebtTokenAddress;
        address variableDebtTokenAddress;
        address interestRateStrategyAddress;
        uint128 accruedToTreasury;
        uint128 unbacked;
        uint128 isolationModeTotalDebt;
    }

    /**
     * @notice Supplies an asset to the protocol.
     * @dev Mints aTokens to the `onBehalfOf` address.
     * @param asset The address of the asset to supply.
     * @param amount The amount to supply.
     * @param onBehalfOf The address that will receive the aTokens.
     * @param referralCode A referral code (0 for no referral).
     */
    function supply(address asset, uint256 amount, address onBehalfOf, uint16 referralCode) external;

    /**
     * @notice Withdraws an asset from the protocol.
     * @dev Burns aTokens from the caller's balance.
     * @param asset The address of the asset to withdraw.
     * @param amount The amount to withdraw. Use type(uint256).max to withdraw all.
     * @param to The address that will receive the withdrawn asset.
     * @return withdrawn The actual amount withdrawn.
     */
    function withdraw(address asset, uint256 amount, address to) external returns (uint256 withdrawn);

    /**
     * @notice Borrows an asset from the protocol.
     * @param asset The address of the asset to borrow.
     * @param amount The amount to borrow.
     * @param interestRateMode The interest rate mode: 1 for Stable, 2 for Variable.
     * @param referralCode A referral code (0 for no referral).
     * @param onBehalfOf The address that will receive the debt and borrowed asset.
     */
    function borrow(address asset, uint256 amount, uint256 interestRateMode, uint16 referralCode, address onBehalfOf)
        external;

    /**
     * @notice Repays a borrowed asset.
     * @param asset The address of the asset to repay.
     * @param amount The amount to repay. Use type(uint256).max to repay all.
     * @param interestRateMode The interest rate mode of the debt to repay: 1 for Stable, 2 for Variable.
     * @param onBehalfOf The address whose debt is being repaid.
     * @return repaid The actual amount repaid.
     */
    function repay(address asset, uint256 amount, uint256 interestRateMode, address onBehalfOf)
        external
        returns (uint256 repaid);

    /**
     * @notice Returns the account data for a specific user.
     * @param user The address of the user.
     * @return totalCollateralBase Total collateral in the base currency (e.g., USD, 8 decimals).
     * @return totalDebtBase Total debt in the base currency (e.g., USD, 8 decimals).
     * @return availableBorrowsBase Available borrows in the base currency (e.g., USD, 8 decimals).
     * @return currentLiquidationThreshold The user's weighted liquidation threshold.
     * @return ltv The user's weighted loan-to-value ratio.
     * @return healthFactor The user's health factor. A value below 1e18 indicates
     * the position is subject to liquidation.
     */
    function getUserAccountData(address user)
        external
        view
        returns (
            uint256 totalCollateralBase,
            uint256 totalDebtBase,
            uint256 availableBorrowsBase,
            uint256 currentLiquidationThreshold,
            uint256 ltv,
            uint256 healthFactor
        );

    /**
     * @notice Returns the configuration and state data for a specific reserve.
     * @param asset The address of the asset (reserve).
     * @return ReserveData A struct containing all data for the reserve.
     */
    function getReserveData(address asset) external view returns (ReserveData memory);
}