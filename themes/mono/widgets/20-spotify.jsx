// saiko · mono · spotify
import { run } from "uebersicht";

const playpause = (e) => { e.stopPropagation(); run(`osascript -e 'tell application "Spotify" to playpause'`); };

export const command = `pgrep -xq Spotify && osascript -e 'tell application "Spotify" to if player state is not stopped then return (name of current track) & linefeed & (artist of current track) & linefeed & (artwork url of current track) & linefeed & (player state as text)'`;
export const refreshFrequency = 5000;
export const className = `top: 252px; left: 200px;`;

const css = `
  .ms { width: 172px; height: 172px; box-sizing: border-box; padding: 16px; position: relative;
    border-radius: 28px; background: rgba(14,14,14,.74); border: 1px solid rgba(255,255,255,.13);
    box-shadow: inset 0 1px 0 rgba(255,255,255,.08), 0 18px 40px rgba(0,0,0,.45);
    font-family: -apple-system, sans-serif; color: #cfcfcf; }
  .ms-art { width: 84px; height: 84px; border-radius: 10px; background: #262626; object-fit: cover; filter: grayscale(1); display: block; }
  .ms { cursor: pointer; }
  .ms-st { position: absolute; right: 8px; top: 8px; width: 34px; height: 34px; background: none; border: 0; border-radius: 50%; cursor: pointer; font-size: 14px; color: #a8a8a8; }
  .ms-st:hover { background: rgba(255,255,255,.14); }
  .ms-t, .ms-a { overflow: hidden; white-space: nowrap; text-overflow: ellipsis; }
  .ms-t { margin-top: 14px; font-size: 13px; font-weight: 700; color: #e0e0e0; }
  .ms-a { margin-top: 3px; font-size: 12px; color: #8a8a8a; }
`;

export const render = ({ output }) => {
  const [title, artist, art, state] = (output || "").trim().split("\n");
  return (
    <div className="ms" onClick={() => run("open -a Spotify")}>
      <style>{css}</style>
      {art ? <img className="ms-art" src={art} /> : <div className="ms-art" />}
      <button className="ms-st" aria-label="play / pause" onClick={playpause}>{state === "playing" ? "❚❚" : "▶"}</button>
      <div className="ms-t">{title || "Spotify"}</div>
      <div className="ms-a">{artist || "ничего не играет"}</div>
    </div>
  );
};
