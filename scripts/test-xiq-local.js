const fs = require("fs");
const path = require("path");
const assert = require("assert");
const solc = require("solc");
const ganache = require("ganache");
const { ethers } = require("ethers");

async function main() {
  const sourcePath = path.join(process.cwd(), "contracts", "XIQ.sol");
  const source = fs.readFileSync(sourcePath, "utf8");
  const input = {
    language: "Solidity",
    sources: { "XIQ.sol": { content: source } },
    settings: {
      optimizer: { enabled: true, runs: 200 },
      outputSelection: { "*": { "*": ["abi", "evm.bytecode.object"] } }
    }
  };
  const output = JSON.parse(solc.compile(JSON.stringify(input)));
  const errors = (output.errors || []).filter(e => e.severity === "error");
  if (errors.length) throw new Error(errors.map(e => e.formattedMessage).join("\n"));

  const artifact = output.contracts["XIQ.sol"].XIQ;
  assert(artifact.evm.bytecode.object.length > 0, "Bytecode is empty");
  fs.mkdirSync("build", { recursive: true });
  fs.writeFileSync("build/XIQ.abi", JSON.stringify(artifact.abi, null, 2));
  fs.writeFileSync("build/XIQ.bin", artifact.evm.bytecode.object);

  const rawProvider = ganache.provider({ logging: { quiet: true } });
  try {
    const provider = new ethers.BrowserProvider(rawProvider);
    const deployer = await provider.getSigner(0);
    const treasury = await provider.getSigner(1);
    const recipient = await provider.getSigner(2);
    const treasuryAddress = await treasury.getAddress();
    const recipientAddress = await recipient.getAddress();

    const factory = new ethers.ContractFactory(artifact.abi, "0x" + artifact.evm.bytecode.object, deployer);
    const token = await factory.deploy(treasuryAddress);
    await token.waitForDeployment();

    const expectedSupply = 3_500_000n * 10n ** 6n;
    assert.equal(await token.name(), "XIQ");
    assert.equal(await token.symbol(), "XIQ");
    assert.equal(await token.decimals(), 6n);
    assert.equal(await token.totalSupply(), expectedSupply);
    assert.equal(await token.balanceOf(treasuryAddress), expectedSupply);
    assert.equal(await token.balanceOf(recipientAddress), 0n);

    const transferAmount = 100n * 10n ** 6n;
    await (await token.connect(treasury).transfer(recipientAddress, transferAmount)).wait();
    assert.equal(await token.balanceOf(recipientAddress), transferAmount);

    const allowanceAmount = 50n * 10n ** 6n;
    await (await token.connect(treasury).approve(await deployer.getAddress(), allowanceAmount)).wait();
    await (await token.connect(deployer).transferFrom(treasuryAddress, recipientAddress, allowanceAmount)).wait();
    assert.equal(await token.balanceOf(recipientAddress), transferAmount + allowanceAmount);
    assert.equal(await token.totalSupply(), expectedSupply);

    const hasMint = artifact.abi.some(x => x.type === "function" && /mint/i.test(x.name));
    assert.equal(hasMint, false, "Unexpected mint function found");

    console.log("PASS: local EVM deployment succeeded");
    console.log("PASS: name/symbol/decimals are correct");
    console.log("PASS: 3,500,000 XIQ initial supply assigned to treasury");
    console.log("PASS: transfer and transferFrom work");
    console.log("PASS: total supply remains fixed after transfers");
    console.log("PASS: no mint function exists in ABI");
  } finally {
    await rawProvider.disconnect();
  }
}

main().catch(error => {
  console.error(error);
  process.exit(1);
});
