# Deployment checklist

The contract is self-contained and has no imports or constructor dependencies beyond the two time windows.

## Before deploy
- [ ] Run ./scripts/compile.sh with solc 0.8.20 or newer.
- [ ] Confirm the ABI and bytecode files were created in build/.
- [ ] Pick a bidding window in minutes.
- [ ] Pick a reveal window in minutes.
- [ ] Test the full bid, reveal, finalize, and withdraw flow on a local chain.

## Deploy
- [ ] Deploy SealedBidAuction with the two window values.
- [ ] Record the contract address and deployment block.
- [ ] Share the address and the commitment formula with bidders.
- [ ] Tell bidders to keep the same address for bid and reveal.

## After deploy
- [ ] Watch BidPlaced events during bidding.
- [ ] Watch BidRevealed events during the reveal window.
- [ ] Call finalize after revealEnd.
- [ ] Remind bidders to call withdrawRefund.
- [ ] Do not send ETH directly to the contract.

## Limits
- [ ] This contract is unaudited.
- [ ] Use test funds only.
