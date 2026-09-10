# Gas and storage notes

This is a learning contract, so the notes focus on shape rather than exact gas numbers.

## Storage touched by bid
- The bidder's commitment, deposit, and reveal flag are written once.
- A bidder address is appended to the bidder list.
- The bidder count is incremented.

## Storage touched by reveal
- The revealed amount and revealed flag are written.
- The highest bid and highest bidder are updated only when the new amount is larger.
- Ties do not update the winner.

## Finalization and refunds
- finalize sends the winning amount to the seller once.
- Refunds are pull-based. Each bidder calls withdrawRefund separately.
- The winner receives deposit minus winning amount.
- Losing bidders and unrevealed bidders receive their full deposit.

## Practical notes
- More bidders means more independent withdraw calls, not a loop in finalize.
- The bidder list is only for views and does not need to be iterated for payouts.
- Keep the bidding and reveal windows long enough for users to transact.
