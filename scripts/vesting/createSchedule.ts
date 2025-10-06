import { ethers } from "hardhat";

async function main() {
  const vestingAddress = process.env.VESTING_ADDRESS as string;
  const tokenAddress = process.env.TOKEN_ADDRESS as string;
  const beneficiary = process.env.BENEFICIARY as string;
  const totalAmount = ethers.parseEther(process.env.TOTAL_AMOUNT || "0");
  const start = BigInt(process.env.START || Math.floor(Date.now() / 1000));
  const cliff = BigInt(process.env.CLIFF || 60n * 60n * 24n * 30n);
  const duration = BigInt(process.env.DURATION || 60n * 60n * 24n * 365n);
  const revocable = (process.env.REVOCABLE || "true").toLowerCase() === "true";

  if (!vestingAddress || !tokenAddress || !beneficiary || totalAmount === 0n) {
    throw new Error("Missing params: VESTING_ADDRESS, TOKEN_ADDRESS, BENEFICIARY, TOTAL_AMOUNT");
  }

  const vesting = await ethers.getContractAt("TeamVesting", vestingAddress);
  const token = await ethers.getContractAt("TestToken", tokenAddress);

  // одобряем перевод токенов на контракт вестинга
  const approveTx = await token.approve(vestingAddress, totalAmount);
  await approveTx.wait();

  // переводим токены на контракт вестинга
  const transferTx = await token.transfer(vestingAddress, totalAmount);
  await transferTx.wait();

  const tx = await vesting.createSchedule(
    beneficiary,
    tokenAddress,
    start,
    cliff,
    duration,
    totalAmount,
    revocable
  );
  const receipt = await tx.wait();
  console.log("Schedule created:", receipt?.hash);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});


