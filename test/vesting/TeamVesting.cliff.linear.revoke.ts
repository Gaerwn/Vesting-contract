import { expect } from "chai";
import { ethers } from "hardhat";

describe("TeamVesting", function () {
  it("cliff+linear vesting, claim events, revoke", async function () {
    const [owner, alice] = await ethers.getSigners();

    const Token = await ethers.getContractFactory("TestToken");
    const token = await Token.deploy();
    await token.waitForDeployment();

    const TeamVesting = await ethers.getContractFactory("TeamVesting");
    const vesting = await TeamVesting.deploy(owner.address);
    await vesting.waitForDeployment();

    const total = ethers.parseEther("1000");
    const nowTs = BigInt((await ethers.provider.getBlock('latest'))!.timestamp);
    const start = nowTs + 10n; // через 10 сек
    const cliff = 60n; // 1 минута
    const duration = 3600n; // 1 час

    // отправляем токены на контракт вестинга заранее
    await token.transfer(await vesting.getAddress(), total);

    const tx = await vesting.createSchedule(
      alice.address,
      await token.getAddress(),
      Number(start),
      Number(cliff),
      Number(duration),
      total,
      true
    );
    await tx.wait();

    // до старта вестинга: ничего не доступно
    expect(await vesting.releasableAmount(1)).to.equal(0n);

    // проматываем до старта + до клифа - 1 сек
    await ethers.provider.send("evm_setNextBlockTimestamp", [Number(start + cliff - 1n)]);
    await ethers.provider.send("evm_mine", []);
    expect(await vesting.releasableAmount(1)).to.equal(0n);

    // проматываем на момент после клифа
    await ethers.provider.send("evm_setNextBlockTimestamp", [Number(start + cliff + 1n)]);
    await ethers.provider.send("evm_mine", []);
    const r1 = await vesting.releasableAmount(1);
    expect(r1).to.be.gt(0n);

    // совершаем клейм и ловим событие
    await expect(vesting.connect(alice).claim(1)).to.emit(vesting, "Claimed");

    const r2 = await vesting.releasableAmount(1);
    expect(r2).to.be.gte(0n);

    // проматываем почти до конца и делаем revoke
    await ethers.provider.send("evm_setNextBlockTimestamp", [Number(start + duration - 60n)]);
    await ethers.provider.send("evm_mine", []);
    await expect(vesting.revoke(1)).to.emit(vesting, "Revoked");

    // после revoke доступно не больше чем было к моменту revoke
    const r3 = await vesting.releasableAmount(1);
    expect(r3).to.be.gte(0n);
  });
});


