import { ethers } from "hardhat";

async function main() {
  const [deployer] = await ethers.getSigners();
  console.log("Deployer:", deployer.address);

  const TeamVesting = await ethers.getContractFactory("TeamVesting");
  const vesting = await TeamVesting.deploy(deployer.address);
  await vesting.waitForDeployment();
  console.log("TeamVesting deployed at:", await vesting.getAddress());

  const TestToken = await ethers.getContractFactory("TestToken");
  const token = await TestToken.deploy();
  await token.waitForDeployment();
  console.log("TestToken deployed at:", await token.getAddress());
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});


