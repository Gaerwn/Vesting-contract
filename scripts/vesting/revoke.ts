import { ethers } from "hardhat";

async function main() {
  const vestingAddress = process.env.VESTING_ADDRESS as string;
  const scheduleId = BigInt(process.env.SCHEDULE_ID || "0");
  if (!vestingAddress || scheduleId === 0n) throw new Error("Missing VESTING_ADDRESS or SCHEDULE_ID");

  const vesting = await ethers.getContractAt("TeamVesting", vestingAddress);
  const tx = await vesting.revoke(scheduleId);
  const receipt = await tx.wait();
  console.log("Revoke tx:", receipt?.hash);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});


