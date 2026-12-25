# sealed-bid-auction

A small learning project for a sealed-bid auction on Ethereum. Bidders submit a hash first, then reveal the amount and salt after bidding closes. The contract keeps the logic in one file so it is easy to read and compile with plain solc.

## What happens
- The seller deploys the contract with a bidding window and a reveal window in minutes.
- Each address can place one bid by sending a commitment and a deposit.
- After bidding closes, bidders call reveal with the original amount and salt.
- The highest revealed amount wins. Ties keep the first bidder that reached that amount.
- After the reveal window, anyone can call finalize.
- Refunds use a pull pattern: bidders call withdrawRefund after finalization.

## Contract surface
- bid(bytes32 commitment) payable
- reveal(uint256 amount, bytes32 salt)
- finalize()
- withdrawRefund()
- commitmentFor(uint256 amount, bytes32 salt, address bidder)
- getBid(address bidder)
- bidderAt(uint256 index)
- timeRemaining()
- getSummary()

## Local check
```sh
./scripts/compile.sh
```
The script writes ABI and bytecode to build/ and needs solc on PATH. You can also run:
```sh
solc --bin --abi SealedBidAuction.sol
```

## Reveal walkthrough
1. Pick a bid amount and a random 32-byte salt.
2. Compute the commitment with commitmentFor(amount, salt, yourAddress).
3. Send bid(commitment) with a deposit at least as large as the amount.
4. After bidding closes, call reveal(amount, salt) from the same address.
5. After finalization, call withdrawRefund if you have a refund.

## Edge cases to remember
- A bidder must reveal from the same address that placed the bid.
- The deposit must be at least the revealed amount, otherwise reveal reverts.
- Unrevealed deposits are not slashed in this learning version; the bidder can withdraw after finalization.
- The winner can withdraw deposit - winning amount.
- Direct ETH transfers to the contract are rejected.
- Use a random 32-byte salt; a reused salt with a low amount is easier to guess.
- This is not audited and should not hold real value.

## Checks
```sh
./scripts/compile.sh
```
