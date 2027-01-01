///|
let style =
  #|:root{color-scheme:light dark;--bg:#f6f3eb;--paper:#fffef9;--ink:#202e2b;--quiet:#59655e;--rule:#d3d6cb;--green:#166249;--accent:#9f3b22;--wash:#e1ece2;--warn:#f7e7d9;--serif:Georgia,"Times New Roman",serif}
  #|@media(prefers-color-scheme:dark){:root{--bg:#17201d;--paper:#1e2a26;--ink:#f8f3e9;--quiet:#bcc9c0;--rule:#42504a;--green:#92dcb3;--accent:#ffb797;--wash:#203e34;--warn:#432e23}}
  #|*{box-sizing:border-box}body{margin:auto;padding:clamp(18px,4vw,48px);max-width:1120px;background:var(--bg);color:var(--ink);font:15px/1.45 system-ui,sans-serif;overflow-wrap:anywhere}
  #|header,h3,h2{font:600 12px/1.4 system-ui,sans-serif;letter-spacing:.12em;color:var(--quiet);margin:0}
  #|header{display:flex;align-items:center;justify-content:space-between;gap:16px;border-bottom:1px solid var(--ink);padding-bottom:15px}
  #|header span:first-child{color:var(--green);letter-spacing:.2em}header span:last-child{letter-spacing:0}
  #|h1{margin:25px 0 3px;font:italic clamp(38px,6vw,64px)/1.05 var(--serif)}
  #|.count{margin:8px 0 28px;color:var(--quiet);font-size:13px}
  #|main{display:grid;grid-template-columns:minmax(205px,27%) minmax(0,1fr);column-gap:clamp(20px,5vw,60px);align-items:start}
  #|main h2{grid-column:1;padding-bottom:10px;text-transform:uppercase}
  #|input{position:absolute;width:1px;height:1px;opacity:0}
  #|label{grid-column:1;display:grid;align-items:center;grid-template-columns:30px minmax(0,1fr);padding:8px 12px;min-height:54px;border-top:1px solid var(--rule);cursor:pointer}
  #|label span{grid-row:1/3;font-size:12px;font-variant-numeric:tabular-nums}
  #|label b{font-weight:550;font-size:14px}label small{grid-column:2;color:var(--quiet);font-size:12px}
  #|label:hover{background:var(--wash)}input:checked+label{background:var(--ink);color:var(--paper)}input:checked+label small{color:inherit}
  #|input:focus-visible+label{outline:3px solid var(--green);outline-offset:2px}
  #|article{display:none;grid-column:2;grid-row:1/span calc(var(--rows) + 1);position:sticky;top:16px;background:var(--paper);border:1px solid var(--rule)}
  #|input:checked+label+article{display:block}
  #|h3{padding:18px 24px;letter-spacing:.05em}
  #|.summary{padding:24px}.ready{background:var(--wash);color:var(--green)}.hold{background:var(--warn);color:var(--accent)}
  #|.summary strong{font:normal clamp(28px,4vw,43px)/1.1 var(--serif)}.summary p{margin:7px 0 0;color:var(--ink)}
  #|ol{margin:0;padding:0 24px;list-style:none}
  #|li{display:grid;grid-template-columns:1fr 1.2fr 2fr;gap:15px;padding:22px 0;align-items:baseline}
  #|li+li{border-top:1px solid var(--rule)}.stage{font:21px var(--serif)}.stage small{font:13px system-ui;color:var(--quiet)}
  #|.decision{font-size:14px;color:var(--quiet);font-weight:600}.stage::first-letter,.decision::first-letter{text-transform:uppercase}
  #|.approved{color:var(--green)}.stale,.changes_requested{color:var(--accent)}.detail{font-size:13px;color:var(--quiet);line-height:1.6}.detail b{color:var(--ink);font-weight:600}
  #|@media(max-width:800px){li{grid-template-columns:1fr 1fr;gap:5px}.detail{grid-column:1/-1}.decision{text-align:right}}
  #|@media(max-width:590px){main{display:block}article{position:static;margin:0 0 20px}.summary,h3{padding:16px}ol{padding:0 16px}li{padding:14px 0}}
  #|@media print{body{padding:0}h2,label,input{display:none}main{display:block}article{position:static}li{break-inside:avoid}}
