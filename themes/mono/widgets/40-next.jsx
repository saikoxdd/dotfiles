// saiko · mono · next event
import { run } from "uebersicht";

export const command = `/opt/homebrew/bin/icalBuddy -n -nc -nrd -ea -npn -li 1 -b "@@" -ps "| ¦ |" -iep "title,datetime" -po "datetime,title" -df "%Y-%m-%d" -tf "%H:%M" eventsToday+7 2>&1`;
export const refreshFrequency = 60000;
export const className = `top: 440px; left: 200px;`;

const css = `
  .mn { width: 360px; height: 76px; box-sizing: border-box; padding: 0 20px; display: flex; align-items: center; gap: 16px; cursor: pointer;
    border-radius: 24px; background: rgba(14,14,14,.74); border: 1px solid rgba(255,255,255,.13);
    box-shadow: inset 0 1px 0 rgba(255,255,255,.08), 0 18px 40px rgba(0,0,0,.45); font-family: -apple-system, sans-serif; }
  .mn-d { width: 40px; text-align: center; font-size: 11px; font-weight: 600; text-transform: uppercase; color: #8a8a8a; }
  .mn-d b { display: block; font-size: 24px; line-height: 1.1; color: #e6e6e6; }
  .mn-b { flex: 1; min-width: 0; border-left: 2px solid rgba(255,255,255,.28); padding-left: 14px; }
  .mn-t, .mn-s { overflow: hidden; white-space: nowrap; text-overflow: ellipsis; }
  .mn-t { font-size: 14px; font-weight: 700; color: #e0e0e0; }
  .mn-s { margin-top: 3px; font-size: 12px; color: #8a8a8a; }
`;

// "@@2026-12-04 at 14:00 - 15:00 ¦ название"; у событий на весь день времени нет
const parse = (out) => {
  const text = (out || "").trim();
  if (!text) return { title: "Свободно", sub: "на неделю событий нет" };
  const m = text.split("\n")[0].match(/^@@(\d{4})-(\d\d)-(\d\d)(?: at (\d\d:\d\d))?.*? ¦ (.*)$/);
  if (!m) return { title: "Нет данных", sub: "проверь доступ к Calendar" };
  return { date: new Date(+m[1], +m[2] - 1, +m[3]), time: m[4], title: m[5] };
};

const when = (date, time) => {
  const days = Math.round((date - new Date().setHours(0, 0, 0, 0)) / 864e5);
  const day = days <= 0 ? "сегодня" : days === 1 ? "завтра" : date.toLocaleDateString("ru-RU", { weekday: "long" });
  return `${day} · ${time || "весь день"}`;
};

export const render = ({ output }) => {
  const e = parse(output), d = e.date || new Date();
  return (
    <div className="mn" onClick={() => run("open -a Calendar")}>
      <style>{css}</style>
      <div className="mn-d">{d.toLocaleDateString("ru-RU", { weekday: "short" })}<b>{d.getDate()}</b></div>
      <div className="mn-b">
        <div className="mn-t">{e.title}</div>
        <div className="mn-s">{e.sub || when(e.date, e.time)}</div>
      </div>
    </div>
  );
};
