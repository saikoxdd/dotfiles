// saiko · питомец: маскот Claude Code гуляет в правом нижнем углу, клик открывает Claude
import { run } from "uebersicht";

export const command = `cat "$HOME/.config/theme/current" 2>/dev/null || echo night`;
export const refreshFrequency = 3000;
export const className = `bottom: 14px; right: 26px;`;

// прогулка: два перехода за цикл (влево на 30-45%, обратно на 80-95%), лапы a и b шагают по очереди
const gait = (phase) => [30, 80].map((s) =>
  [0, 1, 2, 3, 4, 5].map((i) => `${s + i * 2.5}% { transform: translateY(${(i + phase) % 2 ? -1 : 0}px); }`).join(" ") +
  ` ${s + 15}% { transform: translateY(0); }`).join(" ");

const css = `
  .pet { --body: #d6d6d6; --hi: #f4f4f4; --lo: #a4a4a4; --eye: #0d0d0d; --glow: rgba(255,255,255,.18);
    width: 64px; height: 48px; -webkit-user-select: none; }
  .pet.night { --body: #c4b5fd; --hi: #e4dcff; --lo: #8b6fd1; --eye: #1d1638; --glow: rgba(196,181,253,.38); }
  .pet.calm { --body: #e8b76a; --hi: #f6d59f; --lo: #b3854a; --eye: #0b100f; --glow: rgba(232,183,106,.32); }
  .pet .walk { width: 64px; cursor: pointer; animation: pet-walk 14s steps(12) infinite; }
  .pet .walk:hover { animation-play-state: paused; }
  .pet svg { display: block; width: 64px; height: 48px; overflow: visible; filter: drop-shadow(0 0 7px var(--glow)); transition: transform .12s; }
  .pet .walk:active svg { transform: translateY(-9px); }
  .pet .body { fill: var(--body); }
  .pet .hi { fill: var(--hi); }
  .pet .lo { fill: var(--lo); }
  .pet .eye { fill: var(--eye); }
  .pet .shadow { fill: rgba(255,255,255,.1); }
  .pet .legs-a { animation: pet-gait-a 14s steps(1) infinite; }
  .pet .legs-b { animation: pet-gait-b 14s steps(1) infinite; }
  .pet .bob { animation: pet-bob 3s steps(1) infinite; }
  .pet .look { animation: pet-look 14s steps(1) infinite; }
  .pet .blink { transform-origin: 8px 3px; animation: pet-blink 4s steps(1) infinite; }
  .pet .happy { opacity: 0; }
  .pet .walk:hover .happy { opacity: 1; }
  .pet .walk:hover .look { opacity: 0; }
  .pet .walk:hover .legs-a, .pet .walk:hover .legs-b { animation-play-state: paused; }
  .pet .walk:hover .bob { animation: pet-hop .5s steps(1) infinite; }
  .pet .walk:hover .arm-l { animation: pet-wave .5s steps(1) infinite; }
  .pet .walk:hover .arm-r { animation: pet-wave .5s steps(1) .25s infinite; }
  @keyframes pet-walk { 0%, 30% { transform: translateX(0); } 45%, 80% { transform: translateX(-72px); } 95%, 100% { transform: translateX(0); } }
  @keyframes pet-gait-a { 0% { transform: translateY(0); } ${gait(0)} }
  @keyframes pet-gait-b { 0% { transform: translateY(0); } ${gait(1)} }
  @keyframes pet-look { 0% { transform: translateX(0); } 24% { transform: translateX(-1px); } 46% { transform: translateX(0); } 55% { transform: translateX(-1px); } 63% { transform: translateX(1px); } 71% { transform: translateX(0); } 77% { transform: translateX(1px); } 96% { transform: translateX(0); } }
  @keyframes pet-bob { 0% { transform: translateY(0); } 50% { transform: translateY(.5px); } }
  @keyframes pet-hop { 0% { transform: translateY(0); } 50% { transform: translateY(-1px); } }
  @keyframes pet-wave { 0% { transform: translateY(0); } 50% { transform: translateY(-2px); } }
  @keyframes pet-blink { 0% { transform: scaleY(1); } 93% { transform: scaleY(.15); } 97% { transform: scaleY(1); } }
`;

// всё на сетке 16x12, один "пиксель" = 4px на экране
const R = (cls, x, y, w = 1, h = 1) => <rect key={`${cls}-${x}-${y}`} className={cls} x={x} y={y} width={w} height={h} />;

export const render = ({ output }) => (
  <div className={`pet ${(output || "").trim()}`}>
    <style>{css}</style>
    <div className="walk" role="button" aria-label="Открыть Claude" onClick={() => run("open -a Claude")}>
      <svg viewBox="0 0 16 12" shapeRendering="crispEdges">
        {R("shadow", 3, 10.5, 10, 0.5)}
        <g className="legs-a">{[3, 10].map((x) => R("lo", x, 7.5, 1, 2.5))}</g>
        <g className="legs-b">{[5, 12].map((x) => R("lo", x, 7.5, 1, 2.5))}</g>
        <g className="bob">
          <g className="arm-l">{R("body", 0, 4, 2, 2)}</g>
          <g className="arm-r">{R("body", 14, 4, 2, 2)}</g>
          {R("body", 2, 0, 12, 8)}
          {R("hi", 2, 0, 12, 0.5)}
          {R("lo", 2, 7.5, 12, 0.5)}
          <g className="look"><g className="blink">{R("eye", 4, 2, 1, 2)}{R("eye", 11, 2, 1, 2)}</g></g>
          <g className="happy">
            {[[3, 3], [4, 2], [5, 3], [10, 3], [11, 2], [12, 3]].map(([x, y]) => R("eye", x, y))}
          </g>
        </g>
      </svg>
    </div>
  </div>
);
