// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @notice Minimal ERC-20 interface used by the fixed-price XIQ sale.
interface IXIQSaleToken {
    function decimals() external view returns (uint8);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

/// @notice Minimal USDT-compatible interface.
interface IXIQSaleUSDT {
    function decimals() external view returns (uint8);
    function balanceOf(address account) external view returns (uint256);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

/**
 * @title XIQSale
 * @notice Atomic fixed-price sale: buyer pays 6 USDT per 1 XIQ.
 * @dev USDT is transferred directly from the buyer to the immutable treasury.
 *      XIQ is transferred directly from the treasury to the buyer.
 *      The treasury must approve this contract to spend the XIQ being sold.
 *      There is no owner, admin, minting, price update, or withdrawal function.
 *
 *      This contract does not create market liquidity or guarantee buyers or
 *      a secondary-market price. Verify the USDT contract address and test
 *      on a test network before any mainnet use.
 */
contract XIQSale {
    uint256 public constant PRICE_USDT_PER_XIQ = 6;

    IXIQSaleToken public immutable xiq;
    IXIQSaleUSDT public immutable usdt;
    address public immutable treasury;

    uint256 private immutable xiqUnit;
    uint256 private immutable usdtUnit;
    bool private entered;

    event XIQPurchased(
        address indexed buyer,
        uint256 xiqAmount,
        uint256 usdtPaid
    );

    constructor(address xiqAddress, address usdtAddress, address treasuryAddress) {
        require(block.chainid == 56, "XIQSale: BNB Smart Chain mainnet only");
        require(xiqAddress != address(0), "XIQSale: zero XIQ");
        require(usdtAddress != address(0), "XIQSale: zero USDT");
        require(treasuryAddress != address(0), "XIQSale: zero treasury");
        require(xiqAddress.code.length > 0, "XIQSale: XIQ has no code");
        require(usdtAddress.code.length > 0, "XIQSale: USDT has no code");

        uint8 xiqDecimals = IXIQSaleToken(xiqAddress).decimals();
        uint8 usdtDecimals = IXIQSaleUSDT(usdtAddress).decimals();
        require(xiqDecimals <= 18 && usdtDecimals <= 18, "XIQSale: unsupported decimals");

        xiq = IXIQSaleToken(xiqAddress);
        usdt = IXIQSaleUSDT(usdtAddress);
        treasury = treasuryAddress;
        xiqUnit = 10 ** uint256(xiqDecimals);
        usdtUnit = 10 ** uint256(usdtDecimals);
    }

    /// @notice Returns the exact USDT base units required for a XIQ amount.
    function quote(uint256 xiqAmount) public view returns (uint256) {
        require(xiqAmount > 0, "XIQSale: zero amount");
        uint256 numerator = xiqAmount * PRICE_USDT_PER_XIQ * usdtUnit;
        require(numerator % xiqUnit == 0, "XIQSale: amount too small");
        return numerator / xiqUnit;
    }

    /// @notice Buy XIQ at exactly 6 USDT per whole XIQ.
    /// @dev Buyer must first approve this contract to spend the quoted USDT.
    ///      Treasury must approve this contract to spend the XIQ being sold.
    function buy(uint256 xiqAmount) external {
        require(!entered, "XIQSale: reentrant call");
        entered = true;

        uint256 payment = quote(xiqAmount);
        uint256 treasuryBalanceBefore = usdt.balanceOf(treasury);

        _safeTransferFrom(
            address(xiq),
            treasury,
            msg.sender,
            xiqAmount
        );

        _safeTransferFrom(
            address(usdt),
            msg.sender,
            treasury,
            payment
        );

        uint256 treasuryBalanceAfter = usdt.balanceOf(treasury);
        require(
            treasuryBalanceAfter >= treasuryBalanceBefore &&
                treasuryBalanceAfter - treasuryBalanceBefore == payment,
            "XIQSale: incorrect USDT received"
        );

        emit XIQPurchased(msg.sender, xiqAmount, payment);
        entered = false;
    }

    function _safeTransferFrom(
        address token,
        address from,
        address to,
        uint256 amount
    ) private {
        (bool success, bytes memory data) = token.call(
            abi.encodeWithSignature(
                "transferFrom(address,address,uint256)",
                from,
                to,
                amount
            )
        );
        require(
            success && (data.length == 0 || (data.length >= 32 && abi.decode(data, (bool)))),
            "XIQSale: token transfer failed"
        );
    }
}
