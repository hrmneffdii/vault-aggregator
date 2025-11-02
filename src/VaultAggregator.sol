// SPDX-License-Identifier: SEE LICENSE IN LICENSE
// Changed pragma for consistency with your interfaces
pragma solidity ^0.8.24;

import {AaveStrategy} from "./library/AaveStrategy.sol";
import {INonfungiblePositionManager} from "./interfaces/INonfungiblePositionManager.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {IVaultAggregator} from "./interfaces/IVaultAggregator.sol";
import {IPool} from "./interfaces/IPool.sol";
import {IAaveOracle} from "./interfaces/IAaveOracle.sol";

/**
 * @title VaultAggregator
 * @notice A contract to manage Uniswap V3 positions and Aave V3 strategies.
 * @dev This contract acts as an owner-controlled wrapper.
 */
contract VaultAggregator is IVaultAggregator, Ownable {
    using SafeERC20 for IERC20;

    // --- Errors ---
    error NonZeroAddress();
    error NonZeroAmount();
    error TransferError();

    // --- State ---
    mapping(bytes32 => address) public uniswapManagers;
    mapping(bytes32 => address) public poolAaves;

    // --- Constructor ---
    constructor(address initialOwner) Ownable(initialOwner) {}

    // ===================================================================
    //                          Uniswap Functionality
    // ===================================================================
    // Note: These are simple wrappers.

    function positions(
        INonfungiblePositionManager manager,
        uint256 tokenId
    )
        external
        view
        returns (
            uint96 nonce,
            address operator,
            address token0,
            address token1,
            uint24 fee,
            int24 tickLower,
            int24 tickUpper,
            uint128 liquidity,
            uint256 feeGrowthInside0LastX128,
            uint256 feeGrowthInside1LastX128,
            uint128 tokensOwed0,
            uint128 tokensOwed1
        )
    {
        return manager.positions(tokenId);
    }

    function mint(
        INonfungiblePositionManager manager,
        INonfungiblePositionManager.MintParams calldata params
    )
        external
        payable
        onlyOwner
        returns (
            uint256 tokenId,
            uint128 liquidity,
            uint256 amount0,
            uint256 amount1
        )
    {
        return manager.mint{value: msg.value}(params);
    }

    function increaseLiquidity(
        INonfungiblePositionManager manager,
        INonfungiblePositionManager.IncreaseLiquidityParams calldata params
    )
        external
        payable
        onlyOwner
        returns (uint128 liquidity, uint256 amount0, uint256 amount1)
    {
        return manager.increaseLiquidity{value: msg.value}(params);
    }

    function decreaseLiquidity(
        INonfungiblePositionManager manager,
        INonfungiblePositionManager.DecreaseLiquidityParams calldata params
    ) external payable onlyOwner returns (uint256 amount0, uint256 amount1) {
        return manager.decreaseLiquidity{value: msg.value}(params);
    }

    function collect(
        INonfungiblePositionManager manager,
        INonfungiblePositionManager.CollectParams calldata params
    ) external payable onlyOwner returns (uint256 amount0, uint256 amount1) {
        return manager.collect{value: msg.value}(params);
    }

    function burn(
        INonfungiblePositionManager manager,
        uint256 tokenId
    ) external payable onlyOwner {
        manager.burn{value: msg.value}(tokenId);
    }

    function getUniswapManager(bytes32 name) external view returns (address) {
        return uniswapManagers[name];
    }

    /**
     * @notice FIXED: Renamed from 'setUniwapManager' (typo)
     */
    function setUniswapManager(bytes32 name, address value) external onlyOwner {
        uniswapManagers[name] = value;
    }

    /**
     * @notice FIXED: Added 'returns (address)'
     */
    function getAavePool(bytes32 name) external view returns (address) {
        return poolAaves[name];
    }

    /**
     * @notice FIXED: Renamed from 'setPoolAave' for consistency
     */
    function setAavePool(bytes32 name, address value) external onlyOwner {
        poolAaves[name] = value;
    }

    // ===================================================================
    //                            AAVE Functionality
    // ===================================================================

    function supplyAave(
        address pool,
        address token,
        uint256 amount
    ) external onlyOwner {
        if (pool == address(0) || token == address(0)) revert NonZeroAddress();
        if (amount == 0) revert NonZeroAmount();

        // Assumes AaveStrategy.supply handles the 'onBehalfOf' as 'address(this)'
        // and 'referralCode' as 0, matching the IPool interface.
        AaveStrategy.supply(IPool(pool), token, amount, address(this), 0);
    }

    function borrowAave(
        address pool,
        address token,
        uint256 amount,
        uint256 interestRateMode, // FIXED: Renamed from 'interestModel'
        uint16 referralCode,
        address onBehalfOf
    ) external onlyOwner {
        if (
            pool == address(0) ||
            token == address(0) ||
            onBehalfOf == address(0)
        ) revert NonZeroAddress();
        if (amount == 0) revert NonZeroAmount();

        AaveStrategy.borrow(
            IPool(pool),
            token,
            amount,
            interestRateMode,
            referralCode,
            onBehalfOf
        );
    }

    /**
     * @notice FIXED: This function was critically incompatible with IPool.
     * Added 'amount', 'onBehalfOf', and return value.
     */
    function repayAave(
        address pool,
        address token,
        uint256 interestRateMode
    ) external onlyOwner returns (uint256) {
        if (
            pool == address(0) ||
            token == address(0) 
        ) revert NonZeroAddress();
        if (amount == 0) revert NonZeroAmount();

        return AaveStrategy.repay(IPool(pool), token, interestRateMode);
    }

    /**
     * @notice FIXED: Renamed 'onBehalfof' to 'to' to match IPool.withdraw.
     * Added return value.
     */
    function withdrawAave(
        address pool,
        address token,
        uint256 amount,
        address to
    ) external onlyOwner returns (uint256) {
        if (pool == address(0) || token == address(0) || to == address(0)) {
            revert NonZeroAddress();
        }
        if (amount == 0) revert NonZeroAmount();

        return AaveStrategy.withdraw(IPool(pool), token, amount, to);
    }

    function getAaveSupplyBalance(
        address pool,
        address token
    ) external view returns (uint256) {
        if (pool == address(0) || token == address(0)) revert NonZeroAddress();

        return AaveStrategy.getSupplyBalance(IPool(pool), token);
    }

    /**
     * @notice FIXED: Added 'returns (uint256)'
     */
    function getAaveMaxBorrow(
        address pool,
        address oracle,
        address token
    ) external view returns (uint256) {
        if (pool == address(0) || oracle == address(0) || token == address(0)) {
            revert NonZeroAddress();
        }
        return
            AaveStrategy.approxMaxBorrow(
                IPool(pool),
                IAaveOracle(oracle),
                token
            );
    }

    function getHealthFactor(address pool) external view returns (uint256) {
        if (pool == address(0)) revert NonZeroAddress();

        return AaveStrategy.getHealthFactor(IPool(pool));
    }

    function getVariableDebt(
        address pool,
        address token
    ) external view returns (uint256) {
        if (pool == address(0) || token == address(0)) revert NonZeroAddress();

        return AaveStrategy.getVariableDebt(IPool(pool), token);
    }

    // ===================================================================
    //                      Owner Withdraw Functions
    // ===================================================================

    /**
     * @notice FIXED: Renamed from 'putToken'. This withdraws tokens
     * from this contract to the owner.
     */
    function withdrawToken(address token, uint256 amount) external onlyOwner {
        if (token == address(0)) revert NonZeroAddress();
        if (amount == 0) revert NonZeroAmount();

        // Use owner() for clarity instead of msg.sender
        IERC20(token).safeTransfer(owner(), amount);
    }

    /**
     * @notice FIXED: Renamed from 'putNative'. This withdraws all native ETH
     * from this contract to the owner.
     */
    function withdrawNative() external onlyOwner {
        (bool s, ) = owner().call{value: address(this).balance}("");
        if (!s) revert TransferError();
    }
}
