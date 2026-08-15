(function () {
  const state = {
    view: null, // 'public' | 'admin' | null
    auctions: [],
    adminData: null,
    filter: '',
    nowOffsetMs: 0,
    selectedAuctionId: null,
    selectedPlate: null,
    selectedSlotIndex: null,
    selectedTroubleId: null,
  };

  // =========================================================
  //  ヘルパー
  // =========================================================

  const $ = (sel) => document.querySelector(sel);
  const $$ = (sel) => Array.from(document.querySelectorAll(sel));

  function formatMoney(n) {
    if (!n && n !== 0) return '$0';
    const v = Math.floor(Number(n) || 0);
    return '$' + v.toLocaleString('en-US');
  }

  function formatTimeRemaining(ms) {
    if (!ms || ms <= 0) return '終了';
    const totalSec = Math.floor(ms / 1000);
    const d = Math.floor(totalSec / 86400);
    const rem = totalSec % 86400;
    const h = Math.floor(rem / 3600);
    const m = Math.floor((rem % 3600) / 60);
    if (d > 0) return `${d}日 ${h}時間`;
    if (h > 0) return `${h}時間 ${m}分`;
    return `${m}分`;
  }

  function nowMs() {
    return Date.now() + (state.nowOffsetMs || 0);
  }

  function statusBadgeClass(status) {
    switch (status) {
      case 'auction': return 'st-auction';
      case 'displayed': return 'st-displayed';
      case 'company_stored': return 'st-company';
      case 'owner_stored': return 'st-owner';
      case 'sold': return 'st-sold';
      case 'exported': return 'st-exported';
      default: return 'st-owner';
    }
  }

  function statusLabel(status, statusMap) {
    const map = statusMap || (state.adminData && state.adminData.statusMap) || {};
    return map[status] || status || '—';
  }

  function toast(msg, type) {
    type = type || 'info';
    const area = $('#toastArea');
    if (!area) return;
    const div = document.createElement('div');
    div.className = 'toast ' + type;
    div.textContent = msg;
    area.appendChild(div);
    setTimeout(() => {
      div.style.transition = 'opacity 260ms ease';
      div.style.opacity = '0';
      setTimeout(() => div.remove(), 300);
    }, 3600);
  }

  async function postNuiCallback(name, data) {
    try {
      const resp = await fetch(`https://${GetParentResourceName()}/${name}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(data || {}),
      });
      return await resp.json();
    } catch (e) {
      console.warn('[NUI] callback failed', name, e);
      return { ok: false, error: String(e) };
    }
  }

  function GetParentResourceName() {
    return window.GetParentResourceName ? window.GetParentResourceName() : 'NS-UsedCarDealer';
  }

  // =========================================================
  //  表示切替
  // =========================================================

  function showApp() {
    const app = $('#app');
    if (!app) return;
    app.classList.add('visible');
  }

  function hideApp() {
    const app = $('#app');
    if (!app) return;
    app.classList.remove('visible');
    state.view = null;
    $$('.modal, #modalOverlay').forEach((el) => el.classList.add('hidden'));
  }

  function openPublic({ auctions, playerInfo, nowMs: serverNowMs }) {
    if (serverNowMs) state.nowOffsetMs = serverNowMs - Date.now();
    state.auctions = auctions || [];
    state.view = 'public';
    $('#publicView').classList.remove('hidden');
    $('#adminView').classList.add('hidden');
    showApp();
    renderPublic();
  }

  function openAdmin({ data, nowMs: serverNowMs }) {
    if (serverNowMs) state.nowOffsetMs = serverNowMs - Date.now();
    state.adminData = data || {};
    state.auctions = (data && data.auctions) || [];
    state.view = 'admin';
    $('#adminView').classList.remove('hidden');
    $('#publicView').classList.add('hidden');
    showApp();
    activateTab('vehicles');
    renderAdminAll();
  }

  async function refreshFromServer() {
    if (state.view === 'public') {
      const data = await postNuiCallback('refresh-action', { view: 'public' });
      if (data && data.ok && data.auctions) {
        state.auctions = data.auctions || [];
        if (data.nowMs) state.nowOffsetMs = data.nowMs - Date.now();
        renderPublic();
        toast('出品一覧を更新しました', 'success');
        return;
      }
    }
    if (state.view === 'admin') {
      const data = await postNuiCallback('refresh-action', { view: 'admin' });
      if (data && data.ok && data.data) {
        if (data.nowMs) state.nowOffsetMs = data.nowMs - Date.now();
        state.adminData = data.data || {};
        state.auctions = (data.data && data.data.auctions) || [];
        renderAdminAll();
        toast('管理データを更新しました', 'success');
        return;
      }
    }
    toast('サーバーへ更新要求を送信しました', 'info');
  }

  // =========================================================
  //  公開画面描画
  // =========================================================

  function renderPublic() {
    const grid = $('#auctionGrid');
    const empty = $('#emptyPublic');
    const stats = $('#publicStats');
    if (!grid) return;
    grid.innerHTML = '';

    const now = nowMs();
    const q = (state.filter || '').trim().toLowerCase();
    const list = (state.auctions || []).filter((a) => {
      if (!a || a.status !== 'active') return false;
      if (!q) return true;
      return (a.plate || '').toLowerCase().includes(q) ||
             (a.model || '').toLowerCase().includes(q);
    });

    if (stats) {
      stats.textContent = `出品中 ${list.length} 台`;
    }

    if (list.length === 0) {
      if (empty) empty.classList.remove('hidden');
      return;
    }
    if (empty) empty.classList.add('hidden');

    for (const a of list) {
      const remain = (a.end_epoch_ms || 0) - now;
      const remainText = formatTimeRemaining(remain);
      const durMs = (a.end_epoch_ms || 0) - (a.start_epoch_ms || 0);
      const progressPct = durMs > 0 ? Math.max(0, Math.min(100, 100 - (remain / durMs) * 100)) : 0;

      const card = document.createElement('div');
      card.className = 'card';
      card.innerHTML = `
        <div>
          <span class="plate">${escapeHtml(a.plate || '')}</span>
          <div class="model" style="margin-top:8px">${escapeHtml(a.model || '—')}</div>
        </div>
        <div class="row"><span>最低入札</span><strong>${formatMoney(a.min_bid)}</strong></div>
        <div class="row"><span>現在金額</span><strong>${a.current_bid > 0 ? formatMoney(a.current_bid) : '—'}</strong></div>
        <div class="row"><span>即決価格</span><strong>${a.instant_buy ? formatMoney(a.instant_buy) : '—'}</strong></div>
        <div class="row"><span>残り時間</span><strong>${remainText}</strong></div>
        <div class="progress"><div style="width:${progressPct}%"></div></div>
        <div class="actions">
          <button class="ghost-btn" data-act="bid" data-id="${a.id}">入札</button>
          ${a.instant_buy ? `<button class="primary-btn" data-act="buy" data-id="${a.id}">即決購入</button>` : ''}
        </div>
      `;
      grid.appendChild(card);
    }
  }

  function escapeHtml(s) {
    return String(s == null ? '' : s)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  // =========================================================
  //  管理画面描画
  // =========================================================

  function activateTab(name) {
    $$('.tab').forEach((t) => t.classList.toggle('active', t.dataset.tab === name));
    $$('.tab-pane').forEach((p) => p.classList.toggle('active', p.dataset.pane === name));
  }

  function renderAdminAll() {
    renderVehiclesTab();
    renderAuctionsTab();
    renderDisplayTab();
    renderBidHistoryTab();
    renderSalesTab();
    renderExportTab();
    renderTroubleTab();
  }

  function renderVehiclesTab() {
    const d = state.adminData || {};
    const map = d.statusMap || {};
    // 個人ガレージ
    const tbody1 = document.querySelector('#myGarageList tbody');
    if (tbody1) {
      tbody1.innerHTML = '';
      for (const v of (d.myGarage || [])) {
        const tr = document.createElement('tr');
        tr.innerHTML = `
          <td><span class="plate">${escapeHtml(v.plate || '')}</span></td>
          <td><span class="badge ${statusBadgeClass(v.usedcar_status)}">${statusLabel(v.usedcar_status || 'owner_stored', map)}</span></td>
          <td class="inline-actions">
            <button class="ghost-btn" data-act="list-this" data-plate="${escapeHtml(v.plate)}">出品</button>
          </td>`;
        tbody1.appendChild(tr);
      }
    }
    // 会社車両
    const tbody2 = document.querySelector('#companyVehiclesList tbody');
    if (tbody2) {
      tbody2.innerHTML = '';
      for (const v of (d.companyVehicles || [])) {
        const idx = v.usedcar_display_index;
        const tr = document.createElement('tr');
        tr.innerHTML = `
          <td><span class="plate">${escapeHtml(v.plate || '')}</span></td>
          <td><span class="badge ${statusBadgeClass(v.usedcar_status)}">${statusLabel(v.usedcar_status || 'company_stored', map)}</span></td>
          <td>${idx ? `スロット #${idx}` : '—'}</td>
          <td class="inline-actions">
            <button class="ghost-btn" data-act="export-this" data-plate="${escapeHtml(v.plate)}">輸出</button>
          </td>`;
        tbody2.appendChild(tr);
      }
    }
  }

  function renderAuctionsTab() {
    const d = state.adminData || {};
    const tbody = document.querySelector('#adminAuctionList tbody');
    if (!tbody) return;
    tbody.innerHTML = '';
    const now = nowMs();
    for (const a of (d.auctions || [])) {
      const remain = (a.end_epoch_ms || 0) - now;
      const cur = a.current_bid > 0 ? formatMoney(a.current_bid) : '—';
      const ins = a.instant_buy ? formatMoney(a.instant_buy) : '—';
      const tr = document.createElement('tr');
      tr.innerHTML = `
        <td><span class="plate">${escapeHtml(a.plate || '')}</span></td>
        <td>${formatMoney(a.min_bid)}</td>
        <td>${cur} / ${ins}</td>
        <td>${formatTimeRemaining(remain)}</td>
        <td>${a.bid_count || 0}</td>
        <td class="inline-actions">
          <button class="ghost-btn" data-act="end-auction" data-id="${a.id}">強制終了</button>
        </td>`;
      tbody.appendChild(tr);
    }
  }

  function renderDisplayTab() {
    const d = state.adminData || {};
    const host = $('#displaySlots');
    if (!host) return;
    host.innerHTML = '';
    for (const s of (d.displaySlots || [])) {
      const el = document.createElement('div');
      el.className = 'slot' + (s.plate ? ' filled' : '');
      el.innerHTML = `
        <div class="slotNo">スロット #${s.index}</div>
        ${s.plate ? `<div class="slotPlate">${escapeHtml(s.plate)}</div>` : `<div class="slotEmpty">空き</div>`}
        <button class="ghost-btn" data-act="slot-edit" data-idx="${s.index}">${s.plate ? '変更 / 解除' : '車両を割当'}</button>
      `;
      host.appendChild(el);
    }
  }

  function renderBidHistoryTab() {
    const d = state.adminData || {};
    const tbody = document.querySelector('#bidHistoryList tbody');
    if (!tbody) return;
    tbody.innerHTML = '';
    for (const b of (d.bidHistory || [])) {
      const placed = b.placed_epoch_ms ? new Date(b.placed_epoch_ms).toLocaleString() : '—';
      const tr = document.createElement('tr');
      tr.innerHTML = `
        <td>${placed}</td>
        <td><span class="plate">${escapeHtml(b.plate || '')}</span></td>
        <td>${escapeHtml(b.bidder_name || b.bidder_citizenid || '—')}</td>
        <td>${formatMoney(b.amount)}</td>
        <td>${b.is_winning ? '<span class="badge st-auction">最高額</span>' : '—'}</td>`;
      tbody.appendChild(tr);
    }
  }

  function renderSalesTab() {
    const host = $('#salesCards');
    const s = (state.adminData && state.adminData.stats) || {};
    if (!host) return;
    const cards = [
      { label: '総売上', value: formatMoney(s.totalSales) },
      { label: '総取引件数', value: s.totalCount || 0 },
      { label: '平均落札価格', value: formatMoney(s.avgPrice) },
      { label: '直近30日 売上', value: formatMoney(s.sales30d) },
      { label: '直近30日 件数', value: s.count30d || 0 },
    ];
    host.innerHTML = '';
    for (const c of cards) {
      const el = document.createElement('div');
      el.className = 'stat-card';
      el.innerHTML = `<div class="label">${c.label}</div><div class="value">${c.value}</div>`;
      host.appendChild(el);
    }
  }

  function renderExportTab() {
    const tbody = document.querySelector('#exportPriceList tbody');
    const list = (state.adminData && state.adminData.exportPrices) || [];
    if (!tbody) return;
    tbody.innerHTML = '';
    for (const e of list) {
      const override = e.export_price_override ? formatMoney(e.export_price_override) : '<span style="color:#6d768a">(デフォルト)</span>';
      const tr = document.createElement('tr');
      tr.innerHTML = `
        <td><strong>${escapeHtml(e.model || '')}</strong></td>
        <td style="color:#8e97a8">新車価格×60%（自動計算）</td>
        <td>${override}</td>
        <td class="inline-actions">
          <button class="ghost-btn" data-act="export-price-edit" data-model="${escapeHtml(e.model)}" data-over="${e.export_price_override || ''}">編集</button>
        </td>`;
      tbody.appendChild(tr);
    }
  }

  function renderTroubleTab() {
    const tbody = document.querySelector('#troubleList tbody');
    const list = (state.adminData && state.adminData.troubles) || [];
    if (!tbody) return;
    tbody.innerHTML = '';
    for (const t of list) {
      const created = t.created_at ? String(t.created_at).replace('T', ' ').substring(0, 16) : '—';
      const tr = document.createElement('tr');
      tr.innerHTML = `
        <td>${created}</td>
        <td><span class="plate">${escapeHtml(t.plate || '')}</span></td>
        <td>${escapeHtml(t.type || '')}</td>
        <td style="max-width:360px;color:#aab2c0">${escapeHtml(t.description || '')}</td>
        <td><span class="badge ${t.status === 'resolved' ? 'resolved' : 'open'}">${t.status === 'resolved' ? '解決済' : '対応中'}</span></td>
        <td class="inline-actions">
          ${t.status !== 'resolved' ? `<button class="ghost-btn" data-act="trouble-resolve" data-id="${t.id}">解決済に</button>` : '—'}
        </td>`;
      tbody.appendChild(tr);
    }
  }

  // =========================================================
  //  モーダル
  // =========================================================

  function openModal(id) {
    $('#modalOverlay').classList.remove('hidden');
    const m = document.getElementById(id);
    $$('.modal').forEach((el) => el.classList.add('hidden'));
    if (m) m.classList.remove('hidden');
  }

  function closeAllModals() {
    $('#modalOverlay').classList.add('hidden');
    $$('.modal').forEach((el) => el.classList.add('hidden'));
    state.selectedAuctionId = null;
    state.selectedPlate = null;
    state.selectedSlotIndex = null;
    state.selectedTroubleId = null;
  }

  function openBidModal(auctionId) {
    const a = state.auctions.find((x) => x.id == auctionId);
    if (!a) return;
    state.selectedAuctionId = a.id;
    $('#bidPlate').textContent = a.plate || '';
    $('#bidCurrent').textContent = a.current_bid > 0 ? formatMoney(a.current_bid) : '（まだ入札なし）';
    $('#bidInstant').textContent = a.instant_buy ? formatMoney(a.instant_buy) : '（設定なし）';
    $('#bidAmount').value = Math.ceil((a.current_bid > 0 ? a.current_bid : a.min_bid) / 1000) * 1000;
    $('#bidAmount').min = (a.current_bid > 0 ? a.current_bid : a.min_bid) + 1;
    openModal('bidModal');
  }

  function openListModalForPlate(plate) {
    const sel = $('#listSelectVehicle');
    sel.innerHTML = '';
    const g = (state.adminData && state.adminData.myGarage) || [];
    let target = null;
    for (const v of g) {
      const opt = document.createElement('option');
      opt.value = v.plate;
      opt.textContent = `${v.plate}  [${statusLabel(v.usedcar_status || 'owner_stored')}]`;
      if (v.plate === plate) target = v;
      sel.appendChild(opt);
    }
    if (plate && sel.querySelector(`[value="${plate}"]`)) {
      sel.value = plate;
    }
    updateListFormDefaults();
    openModal('listModal');
  }

  function updateListFormDefaults() {
    const plate = $('#listSelectVehicle').value;
    const v = ((state.adminData && state.adminData.myGarage) || []).find((x) => x.plate === plate);
    const ref = v && v.usedcar_new_price_ref ? v.usedcar_new_price_ref : null;
    $('#listNewPrice').textContent = ref ? formatMoney(ref) : '（照合中…）';
    if (ref) {
      const min = Math.ceil(ref * 0.70 / 1000) * 1000;
      const ins = Math.ceil(ref * 0.90 / 1000) * 1000;
      $('#listMinBid').value = min;
      $('#listInstant').value = ins;
    }
  }

  function openExportModal(plate) {
    state.selectedPlate = plate;
    $('#exportPlate').textContent = plate;
    $('#exportAmount').value = '';
    openModal('exportModal');
  }

  function openSlotModal(index) {
    state.selectedSlotIndex = index;
    $('#slotIndex').textContent = '#' + index;
    const sel = $('#slotSelectVehicle');
    sel.innerHTML = '<option value="">(空にする)</option>';
    const cv = (state.adminData && state.adminData.companyVehicles) || [];
    for (const v of cv) {
      if (v.usedcar_status === 'displayed' && v.usedcar_display_index && v.usedcar_display_index != index) continue;
      const opt = document.createElement('option');
      opt.value = v.plate;
      opt.textContent = `${v.plate}  [${statusLabel(v.usedcar_status)}]`;
      sel.appendChild(opt);
    }
    const current = ((state.adminData && state.adminData.displaySlots) || []).find((s) => s.index == index);
    if (current && current.plate) {
      if (sel.querySelector(`[value="${current.plate}"]`)) {
        sel.value = current.plate;
      }
    }
    openModal('slotModal');
  }

  function openTroubleResolveModal(id) {
    state.selectedTroubleId = id;
    $('#troubleId').textContent = '#' + id;
    $('#troubleNote').value = '';
    openModal('troubleResolveModal');
  }

  // =========================================================
  //  イベントバインド
  // =========================================================

  function bindEvents() {
    $('#closeBtn').addEventListener('click', () => {
      postNuiCallback('close-ui', {});
      hideApp();
    });
    $('#refreshBtn').addEventListener('click', refreshFromServer);

    $('#searchInput').addEventListener('input', (e) => {
      state.filter = e.target.value;
      renderPublic();
    });

    $$('.tab').forEach((btn) => btn.addEventListener('click', () => activateTab(btn.dataset.tab)));

    $$('#modalOverlay, .modal-cancel').forEach((el) => {
      el.addEventListener('click', (e) => {
        if (e.target === el || el.classList.contains('modal-cancel')) closeAllModals();
      });
    });

    // 一般画面のカード操作
    $('#auctionGrid').addEventListener('click', (e) => {
      const btn = e.target.closest('button[data-act]');
      if (!btn) return;
      const id = btn.dataset.id;
      if (btn.dataset.act === 'bid') {
        openBidModal(id);
      } else if (btn.dataset.act === 'buy') {
        const a = state.auctions.find((x) => x.id == id);
        if (!a) return;
        if (!a.instant_buy) return;
        postNuiCallback('instant-buy', { auctionId: id }).then((r) => {
          if (r && r.ok) {
            toast('即決購入が完了しました。店舗引き渡し場所にてお受け取りください。', 'success');
            closeAllModals();
            refreshFromServer();
          } else {
            toast((r && r.error) || '購入に失敗しました', 'error');
          }
        });
      }
    });

    $('#confirmBidBtn').addEventListener('click', () => {
      const amount = Number($('#bidAmount').value) || 0;
      if (amount <= 0) { toast('入札金額を入力してください', 'error'); return; }
      postNuiCallback('place-bid', { auctionId: state.selectedAuctionId, amount: amount }).then((r) => {
        if (r && r.ok) {
          toast('入札を受け付けました', 'success');
          closeAllModals();
          refreshFromServer();
        } else {
          toast((r && r.error) || '入札に失敗しました', 'error');
        }
      });
    });

    // 管理画面
    $('#listVehicleBtn').addEventListener('click', () => openListModalForPlate(null));
    $('#myGarageList, #companyVehiclesList').forEach((tbl) => {
      tbl.addEventListener('click', (e) => {
        const btn = e.target.closest('button[data-act]');
        if (!btn) return;
        if (btn.dataset.act === 'list-this') openListModalForPlate(btn.dataset.plate);
        else if (btn.dataset.act === 'export-this') openExportModal(btn.dataset.plate);
      });
    });

    $('#listSelectVehicle').addEventListener('change', updateListFormDefaults);
    $('#listUseInstant').addEventListener('change', () => {
      $('#instantRow').style.display = $('#listUseInstant').checked ? 'flex' : 'none';
    });

    $('#confirmListBtn').addEventListener('click', () => {
      const plate = $('#listSelectVehicle').value;
      if (!plate) { toast('車両を選択してください', 'error'); return; }
      const minBid = Number($('#listMinBid').value) || 0;
      const instant = $('#listUseInstant').checked ? Number($('#listInstant').value) || 0 : 0;
      const days = Math.max(1, Math.min(7, Number($('#listDays').value) || 3));
      if (minBid <= 0) { toast('最低入札額を入力してください', 'error'); return; }
      postNuiCallback('list-vehicle', {
        plate: plate,
        minBid: minBid,
        instantBuy: instant > 0 ? instant : null,
        durationDays: days,
      }).then((r) => {
        if (r && r.ok) {
          toast('出品しました', 'success');
          closeAllModals();
          refreshFromServer();
        } else {
          toast((r && r.result) || '出品に失敗しました', 'error');
        }
      });
    });

    $('#confirmExportBtn').addEventListener('click', () => {
      const amount = Number($('#exportAmount').value) || 0;
      if (!state.selectedPlate) return;
      if (!confirm(`輸出を確定しますか？${amount > 0 ? '\n価格: ' + formatMoney(amount) : ''}`)) return;
      postNuiCallback('export-vehicle', { plate: state.selectedPlate, price: amount > 0 ? amount : undefined }).then((r) => {
        if (r && r.ok) { toast('輸出が完了しました', 'success'); closeAllModals(); refreshFromServer(); }
        else toast('輸出に失敗しました', 'error');
      });
    });

    $('#displaySlots').addEventListener('click', (e) => {
      const btn = e.target.closest('button[data-act="slot-edit"]');
      if (!btn) return;
      openSlotModal(Number(btn.dataset.idx));
    });

    $('#confirmSlotBtn').addEventListener('click', () => {
      if (!state.selectedSlotIndex) return;
      const plate = $('#slotSelectVehicle').value || '';
      postNuiCallback('set-display-slot', { slotIndex: state.selectedSlotIndex, plate: plate }).then((r) => {
        if (r && r.ok) { toast('展示設定を保存しました', 'success'); closeAllModals(); refreshFromServer(); }
        else toast('保存に失敗しました', 'error');
      });
    });

    $('#addExportPriceBtn').addEventListener('click', () => {
      $('#exportModel').value = '';
      $('#exportPriceOverride').value = '';
      openModal('exportPriceModal');
    });
    $('#exportPriceList').addEventListener('click', (e) => {
      const btn = e.target.closest('button[data-act="export-price-edit"]');
      if (!btn) return;
      $('#exportModel').value = btn.dataset.model;
      $('#exportPriceOverride').value = btn.dataset.over || '';
      openModal('exportPriceModal');
    });
    $('#confirmExportPriceBtn').addEventListener('click', () => {
      const model = $('#exportModel').value.trim();
      const override = Number($('#exportPriceOverride').value) || 0;
      if (!model) { toast('モデル名を入力してください', 'error'); return; }
      postNuiCallback('save-export-price', { model: model, override: override > 0 ? override : null }).then((r) => {
        if (r && r.ok) { toast('保存しました', 'success'); closeAllModals(); refreshFromServer(); }
        else toast('保存に失敗しました', 'error');
      });
    });

    $('#troubleList').addEventListener('click', (e) => {
      const btn = e.target.closest('button[data-act="trouble-resolve"]');
      if (!btn) return;
      openTroubleResolveModal(Number(btn.dataset.id));
    });
    $('#confirmTroubleBtn').addEventListener('click', () => {
      if (!state.selectedTroubleId) return;
      postNuiCallback('resolve-trouble', { id: state.selectedTroubleId, note: $('#troubleNote').value || '' }).then((r) => {
        if (r && r.ok) { toast('トラブルを解決済にしました', 'success'); closeAllModals(); refreshFromServer(); }
        else toast('更新に失敗しました', 'error');
      });
    });

    $('#adminAuctionList').addEventListener('click', (e) => {
      const btn = e.target.closest('button[data-act="end-auction"]');
      if (!btn) return;
      if (!confirm('このオークションを強制終了しますか？')) return;
      postNuiCallback('end-auction', { auctionId: btn.dataset.id }).then((r) => {
        if (r && r.ok) { toast('オークションを終了しました', 'success'); refreshFromServer(); }
        else toast('終了に失敗しました', 'error');
      });
    });

    // ESC
    document.addEventListener('keydown', (e) => {
      if (e.key === 'Escape') {
        if ($('#modalOverlay') && !$('#modalOverlay').classList.contains('hidden')) {
          closeAllModals();
        } else if (state.view) {
          postNuiCallback('close-ui', {});
          hideApp();
        }
      }
    });
  }

  // =========================================================
  //  残り時間の自動更新
  // =========================================================

  setInterval(() => {
    if (!state.view) return;
    const now = nowMs();
    if (state.view === 'public') {
      $$('#auctionGrid .card .row:nth-of-type(4) strong').forEach((el, i) => {
        const a = (state.auctions || [])[i];
        if (!a) return;
        el.textContent = formatTimeRemaining((a.end_epoch_ms || 0) - now);
      });
      $$('#auctionGrid .card .progress > div').forEach((el, i) => {
        const a = (state.auctions || [])[i];
        if (!a) return;
        const remain = (a.end_epoch_ms || 0) - now;
        const total = (a.end_epoch_ms || 0) - (a.start_epoch_ms || 0);
        const pct = total > 0 ? Math.max(0, Math.min(100, 100 - (remain/total)*100)) : 0;
        el.style.width = pct + '%';
      });
    }
  }, 30000);

  // =========================================================
  //  NUI メッセージ
  // =========================================================

  window.addEventListener('message', (event) => {
    const msg = event.data || {};
    if (!msg.action) return;
    switch (msg.action) {
      case 'force-hide':
      case 'close-all':
        hideApp();
        break;
      case 'open-public':
        openPublic(msg);
        break;
      case 'open-admin':
        openAdmin(msg);
        break;
      case 'refresh':
        toast('サーバーから更新指示がありました。画面を更新してください', 'info');
        break;
    }
  });

  document.addEventListener('DOMContentLoaded', () => {
    bindEvents();
  });
})();
