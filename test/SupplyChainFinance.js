const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("SupplyChainFinance", function () {
  let finance;
  let owner;
  let buyer1;
  let seller1;
  let lender1;

  beforeEach(async function () {
    [owner, buyer1, seller1, lender1] = await ethers.getSigners();

    const SupplyChainFinance = await ethers.getContractFactory("SupplyChainFinance");
    finance = await SupplyChainFinance.deploy(100); // 1% platform fee
    await finance.deployed();
  });

  describe("Lender Registration", function () {
    it("Should register lender", async function () {
      await expect(
        finance.connect(lender1).registerLender("Bank ABC")
      )
        .to.emit(finance, "LenderRegistered")
        .withArgs(lender1.address, "Bank ABC");

      const lender = await finance.lenders(lender1.address);
      expect(lender.name).to.equal("Bank ABC");
      expect(lender.isActive).to.be.true;
    });
  });

  describe("Trade Management", function () {
    it("Should create trade", async function () {
      const deliveryDate = Math.floor(Date.now() / 1000) + 30 * 24 * 60 * 60; // 30 days from now
      
      await expect(
        finance.connect(seller1).createTrade(
          buyer1.address,
          "Electronics",
          100,
          ethers.utils.parseEther("0.1"),
          deliveryDate,
          "Standard terms and conditions"
        )
      )
        .to.emit(finance, "TradeCreated")
        .withArgs(0, buyer1.address, seller1.address);

      const trade = await finance.trades(0);
      expect(trade.buyer).to.equal(buyer1.address);
      expect(trade.seller).to.equal(seller1.address);
      expect(trade.product).to.equal("Electronics");
    });

    it("Should confirm trade", async function () {
      const deliveryDate = Math.floor(Date.now() / 1000) + 30 * 24 * 60 * 60;
      
      await finance.connect(seller1).createTrade(
        buyer1.address,
        "Electronics",
        100,
        ethers.utils.parseEther("0.1"),
        deliveryDate,
        "Standard terms and conditions"
      );

      await expect(
        finance.connect(buyer1).confirmTrade(0)
      )
        .to.emit(finance, "TradeStatusUpdated")
        .withArgs(0, 1); // Confirmed status

      const trade = await finance.trades(0);
      expect(trade.status).to.equal(1); // Confirmed
    });
  });

  describe("Invoice Management", function () {
    beforeEach(async function () {
      const deliveryDate = Math.floor(Date.now() / 1000) + 30 * 24 * 60 * 60;
      
      await finance.connect(seller1).createTrade(
        buyer1.address,
        "Electronics",
        100,
        ethers.utils.parseEther("0.1"),
        deliveryDate,
        "Standard terms and conditions"
      );
      
      await finance.connect(buyer1).confirmTrade(0);
      await finance.connect(seller1).updateTradeStatus(0, 3); // Delivered
    });

    it("Should create invoice", async function () {
      const dueDate = Math.floor(Date.now() / 1000) + 15 * 24 * 60 * 60; // 15 days from now
      const amount = ethers.utils.parseEther("10");
      
      await expect(
        finance.connect(seller1).createInvoice(
          0,
          buyer1.address,
          amount,
          dueDate,
          "Payment for electronics delivery"
        )
      )
        .to.emit(finance, "InvoiceCreated")
        .withArgs(0, 0, seller1.address);

      const invoice = await finance.invoices(0);
      expect(invoice.issuer).to.equal(seller1.address);
      expect(invoice.amount).to.equal(amount);
    });
  });

  describe("Financing", function () {
    beforeEach(async function () {
      await finance.connect(lender1).registerLender("Bank ABC");
      
      const deliveryDate = Math.floor(Date.now() / 1000) + 30 * 24 * 60 * 60;
      
      await finance.connect(seller1).createTrade(
        buyer1.address,
        "Electronics",
        100,
        ethers.utils.parseEther("0.1"),
        deliveryDate,
        "Standard terms and conditions"
      );
      
      await finance.connect(buyer1).confirmTrade(0);
      await finance.connect(seller1).updateTradeStatus(0, 3); // Delivered
      
      const dueDate = Math.floor(Date.now() / 1000) + 15 * 24 * 60 * 60;
      const amount = ethers.utils.parseEther("10");
      
      await finance.connect(seller1).createInvoice(
        0,
        buyer1.address,
        amount,
        dueDate,
        "Payment for electronics delivery"
      );
    });

    it("Should create financing request", async function () {
      const requestedAmount = ethers.utils.parseEther("8");
      const interestRate = 500; // 5%
      const duration = 30 * 24 * 60 * 60; // 30 days
      
      await expect(
        finance.connect(seller1).createFinancingRequest(
          0,
          requestedAmount,
          interestRate,
          duration
        )
      )
        .to.emit(finance, "FinancingRequestCreated")
        .withArgs(0, seller1.address, 0);

      const request = await finance.financingRequests(0);
      expect(request.borrower).to.equal(seller1.address);
      expect(request.requestedAmount).to.equal(requestedAmount);
    });
  });
});
