// SPDX-License-Identifier: MIT
pragma solidity ^0.8.17;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

contract SupplyChainFinance is Ownable, ReentrancyGuard {
    struct Trade {
        uint256 tradeId;
        address buyer;
        address seller;
        string product;
        uint256 quantity;
        uint256 unitPrice;
        uint256 totalAmount;
        uint256 deliveryDate;
        TradeStatus status;
        uint256 creationTime;
        string terms;
    }

    struct Invoice {
        uint256 invoiceId;
        uint256 tradeId;
        address issuer;
        address recipient;
        uint256 amount;
        uint256 dueDate;
        InvoiceStatus status;
        uint256 creationTime;
        string description;
    }

    struct FinancingRequest {
        uint256 requestId;
        address borrower;
        uint256 invoiceId;
        uint256 requestedAmount;
        uint256 interestRate;
        uint256 duration;
        RequestStatus status;
        uint256 creationTime;
        address lender;
    }

    struct Lender {
        address lenderAddress;
        string name;
        uint256 totalLent;
        uint256 activeLoans;
        uint256 reputation;
        bool isActive;
    }

    enum TradeStatus { Created, Confirmed, InTransit, Delivered, Completed, Cancelled }
    enum InvoiceStatus { Pending, Approved, Paid, Overdue }
    enum RequestStatus { Pending, Approved, Rejected, Funded, Repaid }

    mapping(uint256 => Trade) public trades;
    mapping(uint256 => Invoice) public invoices;
    mapping(uint256 => FinancingRequest) public financingRequests;
    mapping(address => Lender) public lenders;
    mapping(address => uint256[]) public userTrades;
    mapping(address => uint256[]) public userInvoices;
    mapping(address => uint256[]) public userFinancingRequests;
    
    uint256 public totalTrades;
    uint256 public totalInvoices;
    uint256 public totalFinancingRequests;
    uint256 public totalLenders;
    uint256 public platformFeePercentage;
    uint256 public totalVolume;
    
    address[] public lenderList;
    uint256[] public tradeList;
    uint256[] public invoiceList;
    uint256[] public requestList;
    
    event TradeCreated(uint256 indexed tradeId, address indexed buyer, address indexed seller);
    event TradeStatusUpdated(uint256 indexed tradeId, TradeStatus newStatus);
    event InvoiceCreated(uint256 indexed invoiceId, uint256 indexed tradeId, address indexed issuer);
    event InvoicePaid(uint256 indexed invoiceId, address indexed payer, uint256 amount);
    event FinancingRequestCreated(uint256 indexed requestId, address indexed borrower, uint256 invoiceId);
    event FinancingRequestApproved(uint256 indexed requestId, address indexed lender);
    event LoanRepaid(uint256 indexed requestId, address indexed borrower, uint256 amount);
    event LenderRegistered(address indexed lender, string name);

    constructor(uint256 _platformFeePercentage) {
        platformFeePercentage = _platformFeePercentage;
    }

    function registerLender(string memory _name) external {
        require(!lenders[msg.sender].isActive, "Already registered");
        require(bytes(_name).length > 0, "Name required");

        lenders[msg.sender] = Lender({
            lenderAddress: msg.sender,
            name: _name,
            totalLent: 0,
            activeLoans: 0,
            reputation: 100,
            isActive: true
        });

        lenderList.push(msg.sender);
        totalLenders++;

        emit LenderRegistered(msg.sender, _name);
    }

    function createTrade(
        address _buyer,
        string memory _product,
        uint256 _quantity,
        uint256 _unitPrice,
        uint256 _deliveryDate,
        string memory _terms
    ) external {
        require(_buyer != address(0), "Invalid buyer address");
        require(_buyer != msg.sender, "Cannot trade with self");
        require(_quantity > 0, "Invalid quantity");
        require(_unitPrice > 0, "Invalid unit price");
        require(_deliveryDate > block.timestamp, "Invalid delivery date");

        uint256 tradeId = totalTrades;
        uint256 totalAmount = _quantity * _unitPrice;

        trades[tradeId] = Trade({
            tradeId: tradeId,
            buyer: _buyer,
            seller: msg.sender,
            product: _product,
            quantity: _quantity,
            unitPrice: _unitPrice,
            totalAmount: totalAmount,
            deliveryDate: _deliveryDate,
            status: TradeStatus.Created,
            creationTime: block.timestamp,
            terms: _terms
        });

        userTrades[_buyer].push(tradeId);
        userTrades[msg.sender].push(tradeId);
        tradeList.push(tradeId);
        totalTrades++;

        emit TradeCreated(tradeId, _buyer, msg.sender);
    }

    function confirmTrade(uint256 _tradeId) external {
        require(_tradeId < totalTrades, "Invalid trade ID");
        require(trades[_tradeId].buyer == msg.sender, "Not trade buyer");
        require(trades[_tradeId].status == TradeStatus.Created, "Trade not in created status");

        trades[_tradeId].status = TradeStatus.Confirmed;
        emit TradeStatusUpdated(_tradeId, TradeStatus.Confirmed);
    }

    function updateTradeStatus(uint256 _tradeId, TradeStatus _newStatus) external {
        require(_tradeId < totalTrades, "Invalid trade ID");
        require(
            trades[_tradeId].seller == msg.sender || trades[_tradeId].buyer == msg.sender,
            "Not trade participant"
        );

        trades[_tradeId].status = _newStatus;
        emit TradeStatusUpdated(_tradeId, _newStatus);
    }

    function createInvoice(
        uint256 _tradeId,
        address _recipient,
        uint256 _amount,
        uint256 _dueDate,
        string memory _description
    ) external {
        require(_tradeId < totalTrades, "Invalid trade ID");
        require(trades[_tradeId].seller == msg.sender, "Not trade seller");
        require(trades[_tradeId].status == TradeStatus.Delivered, "Trade not delivered");
        require(_recipient != address(0), "Invalid recipient");
        require(_amount > 0, "Invalid amount");
        require(_dueDate > block.timestamp, "Invalid due date");

        uint256 invoiceId = totalInvoices;
        invoices[invoiceId] = Invoice({
            invoiceId: invoiceId,
            tradeId: _tradeId,
            issuer: msg.sender,
            recipient: _recipient,
            amount: _amount,
            dueDate: _dueDate,
            status: InvoiceStatus.Pending,
            creationTime: block.timestamp,
            description: _description
        });

        userInvoices[msg.sender].push(invoiceId);
        userInvoices[_recipient].push(invoiceId);
        invoiceList.push(invoiceId);
        totalInvoices++;

        emit InvoiceCreated(invoiceId, _tradeId, msg.sender);
    }

    function payInvoice(uint256 _invoiceId) external payable nonReentrant {
        require(_invoiceId < totalInvoices, "Invalid invoice ID");
        require(invoices[_invoiceId].recipient == msg.sender, "Not invoice recipient");
        require(invoices[_invoiceId].status == InvoiceStatus.Pending, "Invoice not pending");
        require(msg.value >= invoices[_invoiceId].amount, "Insufficient payment");

        Invoice storage invoice = invoices[_invoiceId];
        invoice.status = InvoiceStatus.Paid;

        // Calculate fees and transfer payment
        uint256 platformFee = (msg.value * platformFeePercentage) / 100;
        uint256 sellerAmount = msg.value - platformFee;

        payable(invoice.issuer).transfer(sellerAmount);
        totalVolume += msg.value;

        emit InvoicePaid(_invoiceId, msg.sender, msg.value);
    }

    function createFinancingRequest(
        uint256 _invoiceId,
        uint256 _requestedAmount,
        uint256 _interestRate,
        uint256 _duration
    ) external {
        require(_invoiceId < totalInvoices, "Invalid invoice ID");
        require(invoices[_invoiceId].issuer == msg.sender, "Not invoice issuer");
        require(invoices[_invoiceId].status == InvoiceStatus.Pending, "Invoice not pending");
        require(_requestedAmount > 0, "Invalid amount");
        require(_interestRate > 0, "Invalid interest rate");
        require(_duration > 0, "Invalid duration");

        uint256 requestId = totalFinancingRequests;
        financingRequests[requestId] = FinancingRequest({
            requestId: requestId,
            borrower: msg.sender,
            invoiceId: _invoiceId,
            requestedAmount: _requestedAmount,
            interestRate: _interestRate,
            duration: _duration,
            status: RequestStatus.Pending,
            creationTime: block.timestamp,
            lender: address(0)
        });

        userFinancingRequests[msg.sender].push(requestId);
        requestList.push(requestId);
        totalFinancingRequests++;

        emit FinancingRequestCreated(requestId, msg.sender, _invoiceId);
    }

    function approveFinancingRequest(uint256 _requestId) external payable nonReentrant {
        require(_requestId < totalFinancingRequests, "Invalid request ID");
        require(lenders[msg.sender].isActive, "Not registered lender");
        require(financingRequests[_requestId].status == RequestStatus.Pending, "Request not pending");
        require(msg.value >= financingRequests[_requestId].requestedAmount, "Insufficient funding");

        FinancingRequest storage request = financingRequests[_requestId];
        request.status = RequestStatus.Approved;
        request.lender = msg.sender;

        // Update lender stats
        lenders[msg.sender].totalLent += msg.value;
        lenders[msg.sender].activeLoans++;

        // Transfer funds to borrower
        payable(request.borrower).transfer(msg.value);

        emit FinancingRequestApproved(_requestId, msg.sender);
    }

    function repayLoan(uint256 _requestId) external payable nonReentrant {
        require(_requestId < totalFinancingRequests, "Invalid request ID");
        require(financingRequests[_requestId].borrower == msg.sender, "Not borrower");
        require(financingRequests[_requestId].status == RequestStatus.Approved, "Request not approved");

        FinancingRequest storage request = financingRequests[_requestId];
        uint256 principal = request.requestedAmount;
        uint256 interest = (principal * request.interestRate * request.duration) / (100 * 365 days);
        uint256 totalRepayment = principal + interest;

        require(msg.value >= totalRepayment, "Insufficient repayment");

        request.status = RequestStatus.Repaid;

        // Update lender stats
        lenders[request.lender].activeLoans--;
        lenders[request.lender].reputation += 10;

        // Transfer repayment to lender
        payable(request.lender).transfer(msg.value);

        emit LoanRepaid(_requestId, msg.sender, msg.value);
    }

    function getUserTrades(address _user) external view returns (uint256[] memory) {
        return userTrades[_user];
    }

    function getUserInvoices(address _user) external view returns (uint256[] memory) {
        return userInvoices[_user];
    }

    function getUserFinancingRequests(address _user) external view returns (uint256[] memory) {
        return userFinancingRequests[_user];
    }

    function getTrade(uint256 _tradeId) external view returns (Trade memory) {
        require(_tradeId < totalTrades, "Invalid trade ID");
        return trades[_tradeId];
    }

    function getInvoice(uint256 _invoiceId) external view returns (Invoice memory) {
        require(_invoiceId < totalInvoices, "Invalid invoice ID");
        return invoices[_invoiceId];
    }

    function getFinancingRequest(uint256 _requestId) external view returns (FinancingRequest memory) {
        require(_requestId < totalFinancingRequests, "Invalid request ID");
        return financingRequests[_requestId];
    }

    function getLender(address _lender) external view returns (Lender memory) {
        return lenders[_lender];
    }

    function updatePlatformFee(uint256 _newFeePercentage) external onlyOwner {
        require(_newFeePercentage <= 10, "Fee too high");
        platformFeePercentage = _newFeePercentage;
    }

    function withdrawFees() external onlyOwner {
        payable(owner()).transfer(address(this).balance);
    }
}
