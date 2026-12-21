/* =============================================================
   BotFold · чат по заказу
   Отдельное окно поверх страницы: градиенты, стекло, голосовые.
   Подключается в admin.html и profile.html после supabase-js.
   ============================================================= */
(function () {
  "use strict";

  var CSS = `
  .bfc-overlay{position:fixed;inset:0;z-index:9999;display:flex;align-items:center;justify-content:center;
    background:rgba(6,8,22,.62);backdrop-filter:blur(8px);-webkit-backdrop-filter:blur(8px);
    animation:bfcFade .28s cubic-bezier(.22,1,.36,1) both;padding:12px;padding-bottom:max(12px,env(safe-area-inset-bottom,0px));box-sizing:border-box;font-family:inherit;overscroll-behavior:contain}
  .bfc-win{width:min(690px,96vw);height:min(780px,92vh);display:flex;flex-direction:column;overflow:hidden;
    border-radius:24px;border:1px solid rgba(255,255,255,.18);
    background:linear-gradient(158deg,rgba(38,30,72,.97),rgba(12,14,30,.98));
    box-shadow:0 32px 90px rgba(0,0,0,.6),inset 0 1px 0 rgba(255,255,255,.09);
    animation:bfcOpen .42s cubic-bezier(.22,1,.36,1) both}
  @keyframes bfcFade{from{opacity:0}to{opacity:1}}
  @keyframes bfcOpen{from{opacity:0;transform:translateY(28px) scale(.96);filter:blur(6px)}to{opacity:1;transform:none;filter:none}}
  .bfc-head{display:flex;align-items:center;gap:12px;padding:16px 18px;flex:0 0 auto;
    background:linear-gradient(110deg,#229ed9,#6c5ce7,#a05cf6,#229ed9);background-size:300% 100%;
    animation:bfcFlow 12s linear infinite;color:#fff}
  @keyframes bfcFlow{0%{background-position:0% 50%}50%{background-position:100% 50%}100%{background-position:0% 50%}}
  .bfc-avatar{width:46px;height:46px;flex:0 0 46px;border-radius:50%;display:flex;align-items:center;justify-content:center;
    font-size:20px;font-weight:800;background:rgba(255,255,255,.2);border:1px solid rgba(255,255,255,.5);
    backdrop-filter:blur(6px);-webkit-backdrop-filter:blur(6px)}
  .bfc-titles{min-width:0;flex:1}
  .bfc-title{font-size:16px;font-weight:750;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
  .bfc-sub{font-size:12px;opacity:.82;margin-top:3px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
  .bfc-close{width:38px;height:38px;flex:0 0 38px;border-radius:50%;border:1px solid rgba(255,255,255,.35);
    background:rgba(255,255,255,.16);backdrop-filter:blur(8px);-webkit-backdrop-filter:blur(8px);
    color:#fff;font-size:17px;cursor:pointer;transition:.2s}
  .bfc-close:hover{background:rgba(255,255,255,.32);transform:rotate(90deg)}
  .bfc-err{flex:0 0 auto;margin:10px 14px 0;padding:9px 12px;border-radius:11px;font-size:12.5px;line-height:1.45;
    color:#ffd9d9;background:rgba(255,90,90,.12);border:1px solid rgba(255,90,90,.3)}
  .bfc-msgs{flex:1 1 auto;overflow-y:auto;overscroll-behavior:contain;padding:18px 16px;
    background:radial-gradient(900px 420px at 12% -10%,rgba(80,60,190,.18),transparent 70%),
               radial-gradient(700px 380px at 100% 100%,rgba(34,171,238,.12),transparent 70%);
    display:flex;flex-direction:column;gap:10px}
  .bfc-msgs::-webkit-scrollbar{width:7px}
  .bfc-msgs::-webkit-scrollbar-thumb{background:rgba(255,255,255,.14);border-radius:8px}
  .bfc-day{align-self:center;font-size:11px;color:#8b93a7;background:rgba(255,255,255,.05);
    padding:4px 11px;border-radius:20px;margin:2px 0 6px}
  .bfc-empty{align-self:center;text-align:center;color:#8f98b5;font-size:13px;line-height:1.6;margin:auto 0}
  .bfc-empty b{display:block;font-size:26px;margin-bottom:8px;opacity:.8}
  .bfc-m{max-width:80%;padding:10px 13px 8px;border-radius:16px;font-size:13.5px;line-height:1.5;
    word-break:break-word;box-shadow:0 6px 18px rgba(0,0,0,.18);animation:bfcMsg .34s cubic-bezier(.22,1,.36,1) both}
  @keyframes bfcMsg{from{opacity:0;transform:translateY(10px) scale(.98);filter:blur(4px)}to{opacity:1;transform:none;filter:none}}
  .bfc-mine{align-self:flex-end;color:#fff;border-bottom-right-radius:5px;
    background:linear-gradient(125deg,#2aabee,#7c5cff,#2aabee);background-size:200% 100%;
    animation:bfcMsg .26s ease both,bfcFlow 9s linear infinite}
  .bfc-theirs{align-self:flex-start;color:#eef1f7;border-bottom-left-radius:5px;
    background:rgba(255,255,255,.075);border:1px solid rgba(255,255,255,.12);
    backdrop-filter:blur(8px);-webkit-backdrop-filter:blur(8px)}
  .bfc-who{display:block;font-size:11px;opacity:.72;font-weight:700;margin-bottom:3px}
  .bfc-time{display:block;text-align:right;font-size:10.5px;opacity:.62;margin-top:5px}
  .bfc-audio{display:flex;align-items:center;gap:9px;min-width:220px}
  .bfc-audio audio{flex:1;min-width:0;height:34px}
  .bfc-foot{flex:0 0 auto;padding:12px 14px 10px;border-top:1px solid rgba(255,255,255,.09);
    background:linear-gradient(0deg,rgba(255,255,255,.045),rgba(255,255,255,.015))}
  .bfc-compose{display:flex;align-items:center;gap:8px}
  .bfc-input{flex:1;min-width:0;box-sizing:border-box;padding:12px 15px;border-radius:15px;color:#eef1f7;font:inherit;font-size:16px;
    background:rgba(255,255,255,.07);border:1px solid rgba(255,255,255,.14);outline:none;
    backdrop-filter:blur(8px);-webkit-backdrop-filter:blur(8px)}
  .bfc-input::placeholder{color:#7a84a3}
  .bfc-input:focus{border-color:rgba(42,171,238,.65);box-shadow:0 0 0 3px rgba(42,171,238,.13)}
  .bfc-mic,.bfc-send,.bfc-cancel,.bfc-stop{border:1px solid rgba(255,255,255,.18);cursor:pointer;
    border-radius:14px;height:44px;padding:0 15px;font:inherit;color:#fff;transition:.2s;white-space:nowrap;flex:0 0 auto}
  .bfc-mic{width:44px;padding:0;font-size:18px;background:rgba(255,255,255,.09);
    backdrop-filter:blur(8px);-webkit-backdrop-filter:blur(8px)}
  .bfc-mic:hover{background:rgba(255,255,255,.2)}
  .bfc-send{background:linear-gradient(120deg,#2aabee,#7c5cff);background-size:180% 100%;
    animation:bfcFlow 8s linear infinite;font-weight:700}
  .bfc-send:hover{filter:brightness(1.12);transform:translateY(-1px)}
  .bfc-hint{font-size:11px;color:#78819e;margin-top:7px;text-align:center}
  .bfc-rec{display:flex;align-items:center;gap:9px;flex-wrap:wrap}
  .bfc-dot{width:11px;height:11px;border-radius:50%;background:#ff5f6d;box-shadow:0 0 0 0 rgba(255,95,109,.6);
    animation:bfcPulse 1.1s infinite;flex:0 0 auto}
  @keyframes bfcPulse{70%{box-shadow:0 0 0 9px rgba(255,95,109,0)}100%{box-shadow:0 0 0 0 rgba(255,95,109,0)}}
  .bfc-rectime{font-variant-numeric:tabular-nums;font-weight:700;color:#ffb3ba}
  .bfc-rechint{flex:1;font-size:12px;color:#aeb6cf;min-width:90px}
  .bfc-cancel{background:rgba(255,255,255,.07)}
  .bfc-stop{background:linear-gradient(120deg,#ff5f6d,#ff8a5b);font-weight:700}
  @media (max-width:560px){
    .bfc-overlay{padding:6px;align-items:flex-end}
    .bfc-win{width:100%;max-width:100%;height:min(92dvh,820px);border-radius:20px 20px 12px 12px}
    .bfc-head{padding:14px 14px}
    .bfc-avatar{width:40px;height:40px;flex-basis:40px;font-size:18px}
    .bfc-title{font-size:15px}
    .bfc-msgs{padding:14px 12px}
    .bfc-m{max-width:90%;font-size:14px}
    .bfc-audio{min-width:0;width:100%;flex-wrap:wrap}
    .bfc-audio audio{width:100%;min-width:0}
    .bfc-compose{gap:6px}
    .bfc-send{padding:0 12px;font-size:14px}
    .bfc-send .bfc-send-label{display:none}
    .bfc-foot{padding:10px 10px calc(10px + env(safe-area-inset-bottom,0px))}
  }
  @media (max-width:400px){
    .bfc-send{width:44px;padding:0;justify-content:center}
    .bfc-hint{display:none}
  }
  @media (pointer:coarse) and (max-width: 760px){
    .bfc-overlay,.bfc-win,.bfc-input,.bfc-mic{backdrop-filter:none !important;-webkit-backdrop-filter:none !important}
    .bfc-win{background:#151b2e}
  }
  @media (prefers-reduced-motion:reduce){.bfc-overlay,.bfc-win,.bfc-m,.bfc-head,.bfc-mine,.bfc-send,.bfc-dot{animation:none}}
  `;

  function css() {
    if (document.getElementById("bfc-css")) return;
    var s = document.createElement("style");
    s.id = "bfc-css";
    s.textContent = CSS;
    document.head.appendChild(s);
  }
  function esc(v) {
    return String(v == null ? "" : v).replace(/[&<>"']/g, function (c) {
      return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c];
    });
  }
  function errText(e) {
    var m = String((e && (e.message || e.code)) || e || "неизвестная ошибка");
    if (/permission denied|42501/i.test(m))
      return "Нет прав к таблице чата. Открой Supabase → SQL Editor и выполни миграцию 02-projects-orders.sql (в ней есть grant на order_messages).";
    if (/schema cache|relation|does not exist|404|PGRST205/i.test(m))
      return "Таблица чата не найдена в базе. Выполни supabase/02-projects-orders.sql в SQL Editor.";
    if (/row-level|security policy/i.test(m))
      return "Заказ не привязан к твоему аккаунту. Напиши Артуру в MAX.";
    return m;
  }
  function fmtTime(x) {
    var d = new Date(x);
    if (isNaN(d)) return "";
    return d.toLocaleTimeString("ru-RU", { hour: "2-digit", minute: "2-digit" });
  }
  function fmtDur(sec) {
    sec = Math.max(0, Math.round(sec || 0));
    return Math.floor(sec / 60) + ":" + ("0" + (sec % 60)).slice(-2);
  }

  var state = null;

  function close() {
    if (!state) return;
    var s = state;
    state = null;
    clearInterval(s.poll);
    clearInterval(s.recTimer);
    try { if (s.channel && s.sb.removeChannel) s.sb.removeChannel(s.channel); } catch (e) {}
    try { if (s.mediaStream) s.mediaStream.getTracks().forEach(function (t) { t.stop(); }); } catch (e) {}
    try { if (s.rec && s.rec.state !== "inactive") s.rec.stop(); } catch (e) {}
    if (s.keyHandler) document.removeEventListener("keydown", s.keyHandler);
    if (s.overlay && s.overlay.parentNode) s.overlay.parentNode.removeChild(s.overlay);
  }

  function open(opt) {
    if (!opt || !opt.sb || !opt.orderId) return;
    if (state && String(state.orderId) === String(opt.orderId)) {
      var inp = state.overlay.querySelector(".bfc-input");
      if (inp) inp.focus();
      return;
    }
    close();
    css();

    var overlay = document.createElement("div");
    overlay.className = "bfc-overlay";
    var who = String(opt.title || "Чат по заказу");
    var initial = (opt.initial || who.replace(/[^А-Яа-яЁёA-Za-z0-9]/g, "").charAt(0) || "Б").toUpperCase();
    overlay.innerHTML =
      '<div class="bfc-win" role="dialog" aria-modal="true" aria-label="Чат по заказу">' +
        '<div class="bfc-head">' +
          '<div class="bfc-avatar">' + esc(initial) + "</div>" +
          '<div class="bfc-titles"><div class="bfc-title">' + esc(who) + "</div>" +
            '<div class="bfc-sub">' + esc(opt.subtitle || "BotFold · переписка по заказу") + "</div></div>" +
          '<button type="button" class="bfc-close" aria-label="Закрыть чат">✕</button>' +
        "</div>" +
        '<div class="bfc-err" style="display:none"></div>' +
        '<div class="bfc-msgs"><div class="bfc-empty"><b>💬</b>Загружаем переписку…</div></div>' +
        '<div class="bfc-foot">' +
          '<div class="bfc-compose">' +
            '<button type="button" class="bfc-mic" title="Голосовое сообщение (до 60 сек)">🎤</button>' +
            '<input class="bfc-input" type="text" maxlength="2000" placeholder="Напиши сообщение…">' +
            '<button type="button" class="bfc-send" title="Отправить">➤<span class="bfc-send-label"> Отправить</span></button>' +
          "</div>" +
          '<div class="bfc-rec" style="display:none">' +
            '<span class="bfc-dot"></span><span class="bfc-rectime">0:00</span>' +
            '<span class="bfc-rechint">Идёт запись…</span>' +
            '<button type="button" class="bfc-cancel">Отмена</button>' +
            '<button type="button" class="bfc-stop">Отправить</button>' +
          "</div>" +
          '<div class="bfc-hint">Enter — отправить · 🎤 — голосовое сообщение</div>' +
        "</div>" +
      "</div>";
    document.body.appendChild(overlay);

    var s = {
      sb: opt.sb,
      orderId: opt.orderId,
      role: opt.role || "client",
      senderEmail: opt.myEmail || "",
      overlay: overlay,
      list: overlay.querySelector(".bfc-msgs"),
      err: overlay.querySelector(".bfc-err"),
      input: overlay.querySelector(".bfc-input"),
      compose: overlay.querySelector(".bfc-compose"),
      recBar: overlay.querySelector(".bfc-rec"),
      mic: overlay.querySelector(".bfc-mic"),
      poll: null,
      channel: null,
      rec: null,
      mediaStream: null,
      recTimer: null,
      recStart: 0,
      chunks: [],
      lastCount: -1,
      keyHandler: null
    };
    state = s;

    function showErr(text) {
      if (!text) { s.err.style.display = "none"; s.err.textContent = ""; return; }
      s.err.style.display = "block";
      s.err.textContent = text;
    }
    function msgNode(m) {
      var mine = m.sender === s.role;
      var d = document.createElement("div");
      d.className = "bfc-m " + (mine ? "bfc-mine" : "bfc-theirs");
      var who = document.createElement("span");
      who.className = "bfc-who";
      who.textContent = mine ? "Ты" : (s.role === "admin" ? "Заказчик" : "Артур");
      d.appendChild(who);

      var body = String(m.body || "");
      var vm = body.match(/^bfvoice:(\d+)\|(data:audio\/[^|]+)$/);
      if (vm) {
        var wrap = document.createElement("div");
        wrap.className = "bfc-audio";
        var a = document.createElement("audio");
        a.controls = true;
        a.preload = "metadata";
        a.src = vm[2];
        var lab = document.createElement("span");
        lab.textContent = "🎤 " + fmtDur(+vm[1]);
        lab.style.cssText = "font-size:11px;white-space:nowrap;opacity:.85";
        wrap.appendChild(a);
        wrap.appendChild(lab);
        d.appendChild(wrap);
      } else {
        var t = document.createElement("div");
        t.textContent = body;
        d.appendChild(t);
      }
      var tm = document.createElement("span");
      tm.className = "bfc-time";
      tm.textContent = fmtTime(m.created_at);
      d.appendChild(tm);
      return d;
    }
    function load(quiet) {
      s.sb.from("order_messages")
        .select("id,sender,sender_email,body,created_at")
        .eq("order_id", s.orderId)
        .order("created_at", { ascending: true })
        .limit(300)
        .then(function (r) {
          if (!state || state !== s) return;
          if (r && r.error) {
            showErr(errText(r.error));
            if (!quiet) s.list.innerHTML = '<div class="bfc-empty"><b>⚠️</b>' + esc(errText(r.error)) + "</div>";
            return;
          }
          showErr("");
          var rows = (r && r.data) || [];
          if (rows.length === s.lastCount && s.list.children.length) return;
          s.lastCount = rows.length;
          s.list.innerHTML = "";
          if (!rows.length) {
            s.list.innerHTML = '<div class="bfc-empty"><b>👋</b>Сообщений пока нет.<br>Напиши первым — Артур ответит здесь же.</div>';
            return;
          }
          rows.forEach(function (m) { s.list.appendChild(msgNode(m)); });
          s.list.scrollTop = s.list.scrollHeight;
        });
    }
    s.load = load;

    function insert(body, okText) {
      var row = { order_id: Number(s.orderId), sender: s.role, sender_email: s.senderEmail, body: body };
      s.sb.from("order_messages").insert(row).then(function (r) {
        if (!state || state !== s) return;
        if (r && r.error) { showErr(errText(r.error)); return; }
        s.lastCount = -1;
        s.input.value = "";
        load(true);
        if (okText) showErr("");
      });
    }
    function sendText() {
      var v = s.input.value.trim();
      if (!v) return;
      s.input.value = "";
      insert(v);
    }

    overlay.querySelector(".bfc-close").addEventListener("click", close);
    overlay.addEventListener("mousedown", function (e) { if (e.target === overlay) close(); });
    s.keyHandler = function (e) { if (e.key === "Escape") close(); };
    document.addEventListener("keydown", s.keyHandler);
    overlay.querySelector(".bfc-send").addEventListener("click", sendText);
    s.input.addEventListener("keydown", function (e) { if (e.key === "Enter" && !e.shiftKey) { e.preventDefault(); sendText(); } });

    /* ── голосовые сообщения ── */
    function recUI(on) {
      s.compose.style.display = on ? "none" : "flex";
      s.recBar.style.display = on ? "flex" : "none";
      overlay.querySelector(".bfc-hint").style.display = on ? "none" : "block";
    }
    function stopRec(cancel) {
      clearInterval(s.recTimer);
      s.recTimer = null;
      if (s.rec && s.rec.state !== "inactive") {
        try { s.rec.stop(); } catch (e) {}
      } else if (cancel) {
        recUI(false);
      }
    }
    function startRec() {
      if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia || typeof MediaRecorder === "undefined") {
        showErr("Голосовые сообщения не поддерживаются этим браузером. Напиши текстом.");
        return;
      }
      navigator.mediaDevices.getUserMedia({ audio: true }).then(function (stream) {
        if (!state || state !== s) { stream.getTracks().forEach(function (t) { t.stop(); }); return; }
        var mime = ["audio/webm;codecs=opus", "audio/webm", "audio/mp4"].filter(function (m) {
          return MediaRecorder.isTypeSupported && MediaRecorder.isTypeSupported(m);
        })[0] || "";
        s.mediaStream = stream;
        s.chunks = [];
        try { s.rec = new MediaRecorder(stream, mime ? { mimeType: mime } : undefined); }
        catch (e) { showErr("Не удалось запустить запись: " + e.message); return; }
        s.rec.ondataavailable = function (e) { if (e.data && e.data.size) s.chunks.push(e.data); };
        s.rec.onstop = function () {
          var secs = Math.round((Date.now() - s.recStart) / 1000);
          var type = s.rec.mimeType || "audio/webm";
          var blob = new Blob(s.chunks, { type: type });
          s.mediaStream.getTracks().forEach(function (t) { t.stop(); });
          s.mediaStream = null;
          recUI(false);
          if (!s.chunks.length || !blob.size) return;
          if (blob.size > 900000) { showErr("Запись слишком большая — попробуй не дольше 30 секунд."); return; }
          var fr = new FileReader();
          fr.onload = function () {
            showErr("");
            insert("bfvoice:" + secs + "|" + fr.result);
          };
          fr.onerror = function () { showErr("Не получилось прочитать запись — попробуй ещё раз."); };
          fr.readAsDataURL(blob);
        };
        s.recStart = Date.now();
        s.rec.start();
        recUI(true);
        var t = overlay.querySelector(".bfc-rectime");
        s.recTimer = setInterval(function () {
          var el = Math.round((Date.now() - s.recStart) / 1000);
          t.textContent = fmtDur(el);
          if (el >= 60) stopRec(false);
        }, 250);
      }).catch(function (e) {
        showErr("Нет доступа к микрофону: " + (e && e.message ? e.message : "разреши доступ в настройках браузера"));
      });
    }
    s.mic.addEventListener("click", function () {
      if (s.rec && s.rec.state === "recording") stopRec(false);
      else startRec();
    });
    overlay.querySelector(".bfc-cancel").addEventListener("click", function () {
      stopRec(true);
      recUI(false);
    });
    overlay.querySelector(".bfc-stop").addEventListener("click", function () { stopRec(false); });

    /* ── обновления ── */
    load();
    s.poll = setInterval(function () { if (!document.hidden) load(true); }, 7000);
    try {
      if (s.sb.channel) {
        s.channel = s.sb.channel("bfc-" + s.orderId + "-" + s.role)
          .on("postgres_changes", {
            event: "INSERT", schema: "public", table: "order_messages",
            filter: "order_id=eq." + s.orderId
          }, function () { load(true); })
          .subscribe();
      }
    } catch (e) {}

    setTimeout(function () { s.input.focus(); }, 120);
  }

  window.BFChat = { open: open, close: close };
})();
