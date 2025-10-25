const hre = require("hardhat");

async function main() {
  console.log("Deploying SupplyChainFinance contract...");

  const SupplyChainFinance = await hre.ethers.getContractFactory("SupplyChainFinance");
  
  // Deploy with platform fee
  const platformFeePercentage = 100; // 1%
  
  const supplyChainFinance = await SupplyChainFinance.deploy(
    platformFeePercentage
  );

  await supplyChainFinance.deployed();

  console.log("SupplyChainFinance deployed to:", supplyChainFinance.address);
  console.log("Platform Fee:", platformFeePercentage / 100, "%");
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
