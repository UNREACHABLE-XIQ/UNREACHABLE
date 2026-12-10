// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title XIQ
 * @notice Fixed-supply TRC-20-compatible token.
 * @dev Mints the entire supply exactly once in the constructor to the
 *      treasury address. There is deliberately no mint, owner, pause,
 *      blacklist, upgrade, or administrative supply-change function.
 *
 *      Review and test this contract on a TRON test network before mainnet.
 */
contract XIQ {
    string public constant name = "XIQ";
    string public constant symbol = "XIQ";
    uint8 public constant decimals = 6;

    uint256 public totalSupply;

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    uint256 private constant INITIAL_SUPPLY = 3_500_000 * 10 ** 6;

    constructor(address treasury) {
        require(treasury != address(0), "XIQ: zero treasury");

        totalSupply = INITIAL_SUPPLY;
        balanceOf[treasury] = INITIAL_SUPPLY;

        emit Transfer(address(0), treasury, INITIAL_SUPPLY);
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        require(to != address(0), "XIQ: zero recipient");
        uint256 senderBalance = balanceOf[msg.sender];
        require(senderBalance >= amount, "XIQ: insufficient balance");

        unchecked {
            balanceOf[msg.sender] = senderBalance - amount;
            balanceOf[to] += amount;
        }

        emit Transfer(msg.sender, to, amount);
        return true;
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        require(spender != address(0), "XIQ: zero spender");
        allowance[msg.sender][spender] = amount;

        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(
        address from,
        address to,
        uint256 amount
    ) external returns (bool) {
        require(from != address(0), "XIQ: zero sender");
        require(to != address(0), "XIQ: zero recipient");

        uint256 permitted = allowance[from][msg.sender];
        require(permitted >= amount, "XIQ: allowance exceeded");

        uint256 senderBalance = balanceOf[from];
        require(senderBalance >= amount, "XIQ: insufficient balance");

        unchecked {
            allowance[from][msg.sender] = permitted - amount;
            balanceOf[from] = senderBalance - amount;
            balanceOf[to] += amount;
        }

        emit Transfer(from, to, amount);
        return true;
    }
}
