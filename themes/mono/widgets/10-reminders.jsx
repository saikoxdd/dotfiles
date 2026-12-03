// saiko · mono · reminders
import { run } from "uebersicht";

// название задачи уходит в shell и AppleScript только аргументом, в кавычках
const q = (s) => "'" + s.replace(/'/g, "'\\''") + "'";
const complete = (t) => run(`osascript -e 'on run argv' -e 'tell application "Reminders" to set completed of (first reminder whose completed is false and name is (item 1 of argv)) to true' -e 'end run' -- ${q(t)}`)
  .then(() => run(`osascript -e 'tell application id "tracesOf.Uebersicht" to refresh widget id "10-reminders-jsx"'`));

export const command = `/opt/homebrew/bin/icalBuddy -nc -npn -nrd -ea -b "@@" -iep title uncompletedTasks 2>&1`;
export const refreshFrequency = 60000;
export const className = `top: 64px; left: 200px;`;

const css = `
  .mr { width: 360px; height: 172px; box-sizing: border-box; padding: 18px 20px; display: flex; gap: 18px;
    border-radius: 28px; background: rgba(14,14,14,.74); border: 1px solid rgba(255,255,255,.13);
    box-shadow: inset 0 1px 0 rgba(255,255,255,.08), 0 18px 40px rgba(0,0,0,.45);
    font-family: -apple-system, sans-serif; color: #cfcfcf; }
  .mr-n { width: 84px; display: flex; flex-direction: column; justify-content: flex-end; font-size: 15px; font-weight: 600; color: #a8a8a8; }
  .mr-n b { font-size: 38px; line-height: 1; color: #e6e6e6; }
  .mr-l { flex: 1; min-width: 0; display: flex; flex-direction: column; justify-content: space-between; }
  .mr-i { display: flex; align-items: center; gap: 12px; font-size: 14px; color: #bdbdbd; }
  .mr-i button { flex: none; width: 19px; height: 19px; border-radius: 50%; border: 1.5px solid rgba(255,255,255,.28); background: none; padding: 0; cursor: pointer; }
  .mr { cursor: pointer; }
  .mr-i button:hover { background: rgba(255,255,255,.22); }
  .mr-i span { overflow: hidden; white-space: nowrap; text-overflow: ellipsis; }
`;

export const render = ({ output }) => {
  const lines = (output || "").split("\n");
  const tasks = lines.filter((l) => l.startsWith("@@")).map((l) => l.slice(2));
  // не задачи и не пусто - это ошибка (нет icalBuddy или доступа к Reminders)
  const error = !tasks.length && (output || "").trim();
  return (
    <div className="mr" onClick={() => run("open -a Reminders")}>
      <style>{css}</style>
      <div className="mr-n"><b>{error ? "–" : tasks.length}</b>Reminders</div>
      <div className="mr-l">
        {error ? <div className="mr-i"><span>нет доступа к Reminders</span></div> :
          tasks.slice(0, 4).map((t, i) => <div className="mr-i" key={t + i}><button aria-label={`выполнить: ${t}`}
            onClick={(e) => { e.stopPropagation(); e.currentTarget.style.background = "#bdbdbd"; complete(t); }} /><span>{t}</span></div>)}
      </div>
    </div>
  );
};
