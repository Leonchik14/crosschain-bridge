import { JsonRpcProvider, Wallet, Contract, Log } from "ethers";
import fs from "node:fs";
import path from "node:path";

type Cfg = {
  src: { rpc: string; bridge: string; chainId: number };
  dst: { rpc: string; bridge: string; chainId: number };
  wallet: { privateKey: string };
  abis: { bridge: string };
  logFile: string;
};

const cfg: Cfg = JSON.parse(fs.readFileSync("./config.json", "utf-8"));
const bridgeAbi = JSON.parse(fs.readFileSync(path.resolve(cfg.abis.bridge), "utf-8")).abi;

const srcProvider = new JsonRpcProvider(cfg.src.rpc);
const dstProvider = new JsonRpcProvider(cfg.dst.rpc);
const signer = new Wallet(cfg.wallet.privateKey, dstProvider);

const srcBridge = new Contract(cfg.src.bridge, bridgeAbi, srcProvider);
const dstBridge = new Contract(cfg.dst.bridge, bridgeAbi, signer);

function log(msg: string) {
  const line = `[${new Date().toISOString()}] ${msg}\n`;
  fs.appendFileSync(cfg.logFile, line);
  console.log(line.trim());
}

async function main() {
  log("Relayer started");

  srcBridge.on("Deposit", async (
    depositId: string,
    from: string,
    to: string,
    amount: bigint,
    srcChainId: bigint,
    dstChainId: bigint,
    token: string,
    ev: Log
  ) => {
    try {
      log(`Deposit seen: id=${depositId} from=${from} to=${to} amount=${amount}`);

      // Вызываем redeem на целевой сети
      const tx = await dstBridge.redeem(depositId, to, amount);
      log(`Redeem tx sent: ${tx.hash}`);
      const rc = await tx.wait();
      log(`Redeem confirmed in block ${rc.blockNumber}`);
    } catch (e: any) {
      log(`ERROR redeem: ${(e?.message || e)}`);
    }
  });
}

main().catch((e) => {
  log(`fatal: ${e?.message || e}`);
  process.exit(1);
});
