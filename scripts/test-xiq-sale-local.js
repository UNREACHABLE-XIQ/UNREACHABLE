const fs = require("fs");
const path = require("path");
const assert = require("assert");
const solc = require("solc");
const ganache = require("ganache");
const { ethers } = require("ethers");

const mockUSDT = `
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract MockUSDT {
    string public constant name = "Mock USDT";
    string public constant symbol = "USDT";
    uint8 public constant decimals = 18;
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    constructor(address holder, uint256 amount) {
        balanceOf[holder] = amount;
        emit Transfer(address(0), holder, amount);
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        require(to != address(0) && balanceOf[msg.sender] >= amount, "transfer failed");
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        emit Transfer(msg.sender, to, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        require(to != address(0), "zero recipient");
        require(allowance[from][msg.sender] >= amount, "allowance");
        require(balanceOf[from] >= amount, "balance");
        allowance[from][msg.sender] -= amount;
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        emit Transfer(from, to, amount);
        return true;
    }
}
`;

async function main() {
  const contractsDir = path.join(process.cwd(), "contracts");
  const sources = {
    "XIQ.sol": { content: fs.readFileSync(path.join(contractsDir, "XIQ.sol"), "utf8") },
    "XIQSale.sol": { content: fs.readFileSync(path.join(contractsDir, "XIQSale.sol"), "utf8") },
    "MockUSDT.sol": { content: mockUSDT }
  };
  const input = {
    language: "Solidity",
    sources,
    settings: {
      optimizer: { enabled: true, runs: 200 },
      outputSelection: { "*": { "*": ["abi", "evm.bytecode.object"] } }
    }
  };
  const output = JSON.parse(solc.compile(JSON.stringify(input)));
  const errors = (output.errors || []).filter(e => e.severity === "error");
  if (errors.length) throw new Error(errors.map(e => e.formattedMessage).join("\n"));

  const rawProvider = ganache.provider({ chain: { chainId: 56 }, logging: { quiet: true } });
  try {
    const provider = new ethers.BrowserProvider(rawProvider);
    const deployer = await provider.getSigner(0);
    const treasury = await provider.getSigner(1);
    const buyer = await provider.getSigner(2);
    const treasuryAddress = await treasury.getAddress();
    const buyerAddress = await buyer.getAddress();

    async function deploy(file, name, args = []) {
      const artifact = output.contracts[file][name];
      assert(artifact.evm.bytecode.object.length > 0, name + " bytecode is empty");
      const factory = new ethers.ContractFactory(artifact.abi, "0x" + artifact.evm.bytecode.object, deployer);
      const instance = await factory.deploy(...args);
      await instance.waitForDeployment();
      return instance;
    }

    const supply = 3_500_000n * 10n ** 6n;
    const xiq = await deploy("XIQ.sol", "XIQ", [treasuryAddress]);
    const usdt = await deploy("MockUSDT.sol", "MockUSDT", [buyerAddress, 100n * 10n ** 18n]);
    const sale = await deploy("XIQSale.sol", "XIQSale", [
      await xiq.getAddress(),
      await usdt.getAddress(),
      treasuryAddress
    ]);

    assert.equal(await xiq.totalSupply(), supply);
    assert.equal(await xiq.balanceOf(treasuryAddress), supply);
    assert.equal(await sale.PRICE_USDT_PER_XIQ(), 6n);
    assert.equal(await sale.quote(1n * 10n ** 6n), 6n * 10n ** 18n);
    assert.equal(await sale.quote(2n * 10n ** 6n), 12n * 10n ** 18n);

    await (await xiq.connect(treasury).approve(await sale.getAddress(), supply)).wait();
    await (await usdt.connect(buyer).approve(await sale.getAddress(), 12n * 10n ** 18n)).wait();
    await (await sale.connect(buyer).buy(2n * 10n ** 6n)).wait();

    assert.equal(await xiq.balanceOf(buyerAddress), 2n * 10n ** 6n);
    assert.equal(await xiq.balanceOf(treasuryAddress), supply - 2n * 10n ** 6n);
    assert.equal(await usdt.balanceOf(treasuryAddress), 12n * 10n ** 18n);
    assert.equal(await usdt.balanceOf(buyerAddress), 88n * 10n ** 18n);
    assert.equal(await xiq.totalSupply(), supply);

    const saleFunctions = sale.interface.fragments
      .filter(x => x.type === "function")
      .map(x => x.name);
    assert(!saleFunctions.some(name => /owner|withdraw|setPrice|mint|pause/i.test(name)));

    console.log("PASS: XIQ and XIQSale compile with Solidity 0.8.20");
    console.log("PASS: fixed supply is 3,500,000 XIQ with 6 decimals");
    console.log("PASS: quote is exactly 6 USDT per whole XIQ (18-decimal USDT test)");
    console.log("PASS: buyer pays 12 USDT for 2 XIQ");
    console.log("PASS: USDT goes directly to treasury; XIQ goes directly to buyer");
    console.log("PASS: total supply stays fixed; sale has no owner/admin/withdraw/price setter");
  } finally {
    await rawProvider.disconnect();
  }
}

main().catch(error => {
  console.error(error);
  process.exit(1);
});
