// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IERC721} from "@openzeppelin/contracts/token/ERC721/IERC721.sol";

/**
 * @title INonfungiblePositionManager
 * @notice Minimal interface for Uniswap V3's Nonfungible Position Manager.
 * @dev This interface includes all core mutative functions.
 * It inherits from IERC721 as each position is an NFT.
 */
interface INonfungiblePositionManager is IERC721 {
    /**
     * @notice Returns the position information for a given token ID.
     * @param tokenId The ID of the token (position) to query.
     * @return nonce The nonce for permits.
     * @return operator The address approved for this token ID.
     * @return token0 The address of the first token in the pool.
     * @return token1 The address of the second token in the pool.
     * @return fee The fee tier of the pool.
     * @return tickLower The lower tick of the position.
     * @return tickUpper The upper tick of the position.
     * @return liquidity The amount of liquidity in the position.
     * @return feeGrowthInside0LastX128 The fee growth inside the range (token0).
     * @return feeGrowthInside1LastX128 The fee growth inside the range (token1).
     * @return tokensOwed0 The uncollected fees (token0).
     * @return tokensOwed1 The uncollected fees (token1).
     */
    function positions(uint256 tokenId)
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
        );

    /**
     * @notice Parameters for creating a new position.
     * @param token0 Address of the first token.
     * @param token1 Address of the second token.
     * @param fee The pool fee tier.
     * @param tickLower The lower tick boundary.
     * @param tickUpper The upper tick boundary.
     * @param amount0Desired The desired amount of token0 to deposit.
     * @param amount1Desired The desired amount of token1 to deposit.
     * @param amount0Min The minimum amount of token0 to deposit.
     * @param amount1Min The minimum amount of token1 to deposit.
     * @param recipient The address to receive the minted NFT.
     * @param deadline The timestamp after which the transaction will revert.
     */
    struct MintParams {
        address token0;
        address token1;
        uint24 fee;
        int24 tickLower;
        int24 tickUpper;
        uint256 amount0Desired;
        uint256 amount1Desired;
        uint256 amount0Min;
        uint256 amount1Min;
        address recipient;
        uint256 deadline;
    }

    /**
     * @notice Creates a new liquidity position.
     * @dev This function is payable to handle minting with native ETH (which
     * is wrapped into WETH).
     * @param params The parameters for minting the new position.
     * @return tokenId The ID of the newly minted NFT position.
     * @return liquidity The amount of liquidity minted.
     * @return amount0 The actual amount of token0 deposited.
     * @return amount1 The actual amount of token1 deposited.
     */
    function mint(MintParams calldata params)
        external
        payable
        returns (uint256 tokenId, uint128 liquidity, uint256 amount0, uint256 amount1);

    /**
     * @notice Parameters for increasing liquidity in an existing position.
     * @param tokenId The ID of the position to increase liquidity for.
     * @param amount0Desired The desired amount of token0 to add.
     * @param amount1Desired The desired amount of token1 to add.
     * @param amount0Min The minimum amount of token0 to add.
     * @param amount1Min The minimum amount of token1 to add.
     * @param deadline The timestamp after which the transaction will revert.
     */
    struct IncreaseLiquidityParams {
        uint256 tokenId;
        uint256 amount0Desired;
        uint256 amount1Desired;
        uint256 amount0Min;
        uint256 amount1Min;
        uint256 deadline;
    }

    /**
     * @notice Increases the liquidity of an existing position.
     * @dev This function is payable to handle adding liquidity with
     * native ETH (wrapped into WETH).
     * @param params The parameters for increasing liquidity.
     * @return liquidity The new total liquidity of the position.
     * @return amount0 The actual amount of token0 added.
     * @return amount1 The actual amount of token1 added.
     */
    function increaseLiquidity(IncreaseLiquidityParams calldata params)
        external
        payable
        returns (uint128 liquidity, uint256 amount0, uint256 amount1);

    /**
     * @notice Parameters for decreasing liquidity in an existing position.
     * @param tokenId The ID of the position to decrease liquidity from.
     * @param liquidity The amount of liquidity to remove.
     * @param amount0Min The minimum amount of token0 to receive.
     * @param amount1Min The minimum amount of token1 to receive.
     * @param deadline The timestamp after which the transaction will revert.
     */
    struct DecreaseLiquidityParams {
        uint256 tokenId;
        uint128 liquidity;
        uint256 amount0Min;
        uint256 amount1Min;
        uint256 deadline;
    }

    /**
     * @notice Decreases the liquidity of an existing position.
     * @dev This function is payable to handle unwrapping WETH to native ETH
     * when withdrawing liquidity.
     * @param params The parameters for decreasing liquidity.
     * @return amount0 The actual amount of token0 withdrawn.
     * @return amount1 The actual amount of token1 withdrawn.
     */
    function decreaseLiquidity(DecreaseLiquidityParams calldata params)
        external
        payable
        returns (uint256 amount0, uint256 amount1);

    /**
     * @notice Parameters for collecting fees from a position.
     * @param tokenId The ID of the position to collect fees from.
     * @param recipient The address to send the collected fees to.
     * @param amount0Max The max amount of token0 to collect.
     * @param amount1Max The max amount of token1 to collect.
     * @dev Set amount to type(uint128).max to collect all fees.
     */
    struct CollectParams {
        uint256 tokenId;
        address recipient;
        uint128 amount0Max;
        uint128 amount1Max;
    }

    /**
     * @notice Collects all owed fees from a position.
     * @dev This function is payable to handle unwrapping WETH to native ETH
     * when collecting fees.
     * @param params The parameters for collecting fees.
     * @return amount0 The amount of token0 fees collected.
     * @return amount1 The amount of token1 fees collected.
     */
    function collect(CollectParams calldata params) external payable returns (uint256 amount0, uint256 amount1);

    /**
     * @notice Burns a position NFT.
     * @dev This function is payable. It is used to clear a position
     * that has zero liquidity.
     * @param tokenId The ID of the position to burn.
     */
    function burn(uint256 tokenId) external payable;
}