// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title SealedBidAuction
/// @notice A single-contract sealed-bid auction with hashed bids and later reveals.
/// @dev Bidders place one commitment, reveal an amount and salt, and withdraw refunds after finalization.
contract SealedBidAuction {
    /// @notice A single bidder's commitment and escrow state.
    struct Bid {
        bytes32 commitment;
        uint256 deposit;
        uint256 revealedAmount;
        bool revealed;
        bool claimed;
    }

    /// @notice Address that receives the winning bid.
    address public immutable seller;
    /// @notice Timestamp when the auction was deployed.
    uint256 public immutable startTime;
    /// @notice Timestamp when bidding closes.
    uint256 public immutable biddingEnd;
    /// @notice Timestamp when revealing closes.
    uint256 public immutable revealEnd;

    /// @notice True after finalize has run.
    bool public finalized;
    /// @notice Address with the highest revealed bid.
    address public highestBidder;
    /// @notice Highest revealed bid amount.
    uint256 public highestBid;
    /// @notice Number of addresses that placed a bid.
    uint256 public bidderCount;

    mapping(address => Bid) private _bids;
    address[] private _bidders;

    event BidPlaced(address indexed bidder, bytes32 commitment, uint256 deposit);
    event BidRevealed(address indexed bidder, uint256 amount);
    event AuctionFinalized(address indexed winner, uint256 amount);
    event RefundWithdrawn(address indexed bidder, uint256 amount);

    error InvalidWindow();
    error BiddingClosed();
    error RevealNotOpen();
    error RevealClosed();
    error RevealNotEnded();
    error EmptyCommitment();
    error AlreadyBid();
    error DepositRequired();
    error NoBid();
    error AlreadyRevealed();
    error InvalidAmount();
    error InvalidReveal();
    error DepositTooLow();
    error AlreadyFinalized();
    error NotFinalized();
    error NothingToWithdraw();
    error PayoutFailed();
    error RefundFailed();
    error DirectPaymentNotAllowed();

    /// @notice Creates an auction with fixed bidding and reveal windows.
    /// @param biddingMinutes Number of minutes bidders can place commitments.
    /// @param revealMinutes Number of minutes bidders can reveal after bidding closes.
    constructor(uint256 biddingMinutes, uint256 revealMinutes) {
        if (biddingMinutes == 0 || biddingMinutes > 43_200) revert InvalidWindow();
        if (revealMinutes == 0 || revealMinutes > 43_200) revert InvalidWindow();
        seller = msg.sender;
        startTime = block.timestamp;
        biddingEnd = block.timestamp + biddingMinutes * 60;
        revealEnd = biddingEnd + revealMinutes * 60;
    }

    /// @notice Places a sealed bid commitment.
    /// @dev The deposit must cover the amount revealed later.
    /// @param commitment keccak256(abi.encode(amount, salt, bidder)).
    function bid(bytes32 commitment) external payable {
        if (block.timestamp >= biddingEnd) revert BiddingClosed();
        if (commitment == bytes32(0)) revert EmptyCommitment();
        Bid storage existing = _bids[msg.sender];
        if (existing.commitment != bytes32(0)) revert AlreadyBid();
        if (msg.value == 0) revert DepositRequired();

        existing.commitment = commitment;
        existing.deposit = msg.value;
        _bidders.push(msg.sender);
        bidderCount += 1;

        emit BidPlaced(msg.sender, commitment, msg.value);
    }

    /// @notice Reveals a bid after bidding closes.
    /// @param amount The bid amount that was committed to.
    /// @param salt The random value used in the commitment.
    function reveal(uint256 amount, bytes32 salt) external {
        if (block.timestamp < biddingEnd) revert RevealNotOpen();
        if (block.timestamp >= revealEnd) revert RevealClosed();
        Bid storage bidder = _bids[msg.sender];
        if (bidder.commitment == bytes32(0)) revert NoBid();
        if (bidder.revealed) revert AlreadyRevealed();
        if (amount == 0) revert InvalidAmount();
        if (commitmentFor(amount, salt, msg.sender) != bidder.commitment) revert InvalidReveal();
        if (amount > bidder.deposit) revert DepositTooLow();

        bidder.revealed = true;
        bidder.revealedAmount = amount;

        if (amount > highestBid) {
            highestBid = amount;
            highestBidder = msg.sender;
        }

        emit BidRevealed(msg.sender, amount);
    }

    /// @notice Finalizes the auction after the reveal window.
    /// @dev Anyone can call this once revealEnd has passed.
    function finalize() external {
        if (block.timestamp < revealEnd) revert RevealNotEnded();
        if (finalized) revert AlreadyFinalized();
        finalized = true;

        if (highestBidder == address(0)) {
            emit AuctionFinalized(address(0), 0);
            return;
        }

        (bool ok, ) = payable(seller).call{value: highestBid}("");
        if (!ok) revert PayoutFailed();

        emit AuctionFinalized(highestBidder, highestBid);
    }

    /// @notice Withdraws the caller's refund after finalization.
    /// @dev The winner receives deposit minus winning amount; others receive the full deposit.
    function withdrawRefund() external {
        if (!finalized) revert NotFinalized();
        Bid storage bidder = _bids[msg.sender];
        if (bidder.commitment == bytes32(0)) revert NothingToWithdraw();
        if (bidder.claimed) revert NothingToWithdraw();

        uint256 amount = bidder.deposit;
        if (msg.sender == highestBidder && bidder.revealed) {
            amount = bidder.deposit - bidder.revealedAmount;
        }
        if (amount == 0) revert NothingToWithdraw();

        bidder.claimed = true;
        (bool ok, ) = payable(msg.sender).call{value: amount}("");
        if (!ok) revert RefundFailed();

        emit RefundWithdrawn(msg.sender, amount);
    }

    /// @notice Builds the commitment expected by bid and reveal.
    /// @param amount Bid amount.
    /// @param salt Random value chosen by the bidder.
    /// @param bidder Address that will place and reveal the bid.
    function commitmentFor(uint256 amount, bytes32 salt, address bidder) public pure returns (bytes32) {
        return keccak256(abi.encode(amount, salt, bidder));
    }

    /// @notice Returns the stored bid state for an address.
    function getBid(address bidder)
        external
        view
        returns (bytes32 commitment, uint256 deposit, uint256 revealedAmount, bool revealed, bool claimed)
    {
        Bid storage stored = _bids[bidder];
        return (stored.commitment, stored.deposit, stored.revealedAmount, stored.revealed, stored.claimed);
    }

    /// @notice Returns a bidder address by index.
    function bidderAt(uint256 index) external view returns (address) {
        return _bidders[index];
    }

    /// @notice Returns seconds left in bidding and revealing.
    function timeRemaining() external view returns (uint256 bidding, uint256 revealing) {
        bidding = block.timestamp < biddingEnd ? biddingEnd - block.timestamp : 0;
        revealing = block.timestamp < revealEnd ? revealEnd - block.timestamp : 0;
    }

    /// @notice Returns a compact view of the auction state.
    function getSummary()
        external
        view
        returns (
            address seller_,
            uint256 startTime_,
            uint256 biddingEnd_,
            uint256 revealEnd_,
            address highestBidder_,
            uint256 highestBid_,
            uint256 bidderCount_,
            bool finalized_
        )
    {
        return (seller, startTime, biddingEnd, revealEnd, highestBidder, highestBid, bidderCount, finalized);
    }

    /// @dev Reject accidental ETH transfers.
    receive() external payable {
        revert DirectPaymentNotAllowed();
    }
}
