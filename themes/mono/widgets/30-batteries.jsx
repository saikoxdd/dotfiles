// saiko · mono · batteries
import { run } from "uebersicht";

export const command = `
pmset -g batt | grep -Eo '[0-9]+%' | head -1 | tr -d '%'
ps -A -o %cpu= | awk -v n=$(sysctl -n hw.ncpu) '{s+=$1} END {v=s/n; if (v>100) v=100; printf "%.0f\\n", v}'
vm_stat | awk -v total=$(sysctl -n hw.memsize) '/page size of/{ps=$8} /Anonymous pages/{an=$3} /Pages purgeable/{pu=$3} /wired down/{wi=$4} /occupied by compressor/{co=$5} END {printf "%.0f\\n", (an-pu+wi+co)*ps/total*100}'
df -k /System/Volumes/Data | awk 'NR==2 {printf "%.0f\\n", $3/$2*100}'
`;
export const refreshFrequency = 5000;
export const className = `top: 252px; left: 388px;`;

const css = `
  .mb { cursor: pointer; width: 172px; height: 172px; box-sizing: border-box; padding: 15px; display: grid; grid-template-columns: 1fr 1fr; place-items: center;
    border-radius: 28px; background: rgba(14,14,14,.74); border: 1px solid rgba(255,255,255,.13);
    box-shadow: inset 0 1px 0 rgba(255,255,255,.08), 0 18px 40px rgba(0,0,0,.45);
    font-family: -apple-system, sans-serif; }
`;

export const render = ({ output }) => {
  const v = (output || "").trim().split("\n");
  return (
    <div className="mb" onClick={() => run("open -a 'Activity Monitor'")}>
      <style>{css}</style>
      {["bat", "cpu", "ram", "ssd"].map((name, i) => {
        const p = Math.max(0, Math.min(100, +v[i] || 0)), c = 2 * Math.PI * 27;
        return (
          <svg key={name} width="64" height="64" viewBox="0 0 64 64" role="img" aria-label={`${name} ${p}%`}>
            <circle cx="32" cy="32" r="27" fill="none" stroke="rgba(255,255,255,.12)" strokeWidth="6" />
            <circle cx="32" cy="32" r="27" fill="none" stroke="#bdbdbd" strokeWidth="6" strokeLinecap="round"
              strokeDasharray={c} strokeDashoffset={c * (1 - p / 100)} transform="rotate(-90 32 32)" />
            <text x="32" y="31" textAnchor="middle" fill="#e0e0e0" fontSize="14" fontWeight="700">{p}</text>
            <text x="32" y="43" textAnchor="middle" fill="#8a8a8a" fontSize="9">{name}</text>
          </svg>
        );
      })}
    </div>
  );
};
