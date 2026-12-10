# XIQ BNB Smart Chain Mainnet Deployment

This is a deployment checklist, not a claim that XIQ is already deployed.

## Fixed configuration

- Network: BNB Smart Chain mainnet
- Chain ID: 56
- Treasury: `0xac05aaa3Fc1a3a9bf623E1442482CF4223c325b6`
- XIQ name/symbol: XIQ / XIQ
- XIQ fixed supply: 3,500,000
- XIQ decimals: 6
- Direct-sale price: 6 USDT per 1 whole XIQ
- Sale contract: no owner, no mint, no price setter, no withdrawal function

## USDT asset on BNB Chain

The commonly used BEP-20 asset credited by exchanges for BNB Chain USDT deposits is:

`0x55d398326f99059fF775485246999027B3197955`

It reports 18 decimals. BscScan labels it Binance-Peg BSC-USD. Tether's own supported-protocols page does not list a native USDt contract for BNB Smart Chain; therefore this is the Binance-pegged BSC representation, not a native USDt contract issued directly by Tether. Confirm that the exchanges where you expect to receive deposits accept this exact asset before deploying.

## Constructor arguments

1. Deploy `XIQ.sol` with:
   - `treasury`: `0xac05aaa3Fc1a3a9bf623E1442482CF4223c325b6`

2. Deploy `XIQSale.sol` with:
   - `xiqAddress`: the XIQ token contract address returned in step 1
   - `usdtAddress`: `0x55d398326f99059fF775485246999027B3197955`
   - `treasuryAddress`: `0xac05aaa3Fc1a3a9bf623E1442482CF4223c325b6`

The sale constructor rejects deployment unless the chain ID is 56.

## Required wallet approvals

After both contracts are deployed, the treasury must call XIQ `approve(saleContract, 3500000000000)` to allow the sale contract to distribute the full 3.5 million XIQ (6 decimals). This is a separate on-chain transaction and costs BNB.

Each buyer must approve the sale contract to spend the required USDT amount before calling `buy(xiqAmount)`. The buyer pays their own BNB network fee unless a trusted sponsor covers it.

## Important limitations

- Deployment, treasury approval, and buyer transactions require BNB gas. No free mainnet deployment is guaranteed.
- A fixed direct-sale price does not guarantee buyers, exchange liquidity, or a $6 market price.
- Do not deploy until the USDT asset above is confirmed as the exact asset you intend to accept.
- The contracts have passed local simulated tests only; they have not had an independent security audit or a live BNB Chain test.
- Never share a wallet seed phrase or private key. Sign transactions yourself in MetaMask.
