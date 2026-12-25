"use client";
import { useState } from "react";
import { sizes } from "@/lib/site";

/** The choice TeXquoin offers at set-up, with what each size costs and contains. */
export function Picker() {
  const [chosen, choose] = useState("everyday");
  const size = sizes.find((s) => s.id === chosen)!;
  return (
    <div className="picker">
      <fieldset>
        <legend>Size of TeX</legend>
        {sizes.map((s) => (
          <label key={s.id}>
            <input type="radio" name="size" value={s.id} checked={s.id === chosen} onChange={() => choose(s.id)} />
            <strong>{s.name}</strong>
            <span>{s.line}</span>
          </label>
        ))}
      </fieldset>
      <output aria-live="polite">
        <div>
          <div className="figures">
            <div><b>{size.download}</b><span className="soft small">to download</span></div>
            <div><b>{size.disk}</b><span className="soft small">on disk</span></div>
          </div>
          <div className="bar" aria-hidden="true"><i style={{ width: `${(size.gb / 5.4) * 100}%` }} /></div>
          <p className="soft small" style={{ marginTop: 10 }}>Space on disk, compared with every package in TeX Live. Sizes are approximate.</p>
        </div>
        <ul className="ticks">{size.has.map((h) => <li key={h}>{h}</li>)}</ul>
      </output>
    </div>
  );
}
