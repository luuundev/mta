/**
 * Inventory UI - Arial font, 24 slots always visible
 * MTA events: cef:useItem, cef:dropItem, cef:moveItem
 */

// ---------- STATE ----------
let inventory = [];         // array of slots { id, amount, slot } from server
let itemDb = {};
let maxWeight = 30;
let curWeight = 0;

let currentCategory = 'all';
let selectedSlotIndex = null;   // 1-based
let selectedQty = 1;

let dragSrcIndex = null;

// ---------- DOM ----------
const overlay = document.getElementById('overlay');
const gridArea = document.getElementById('grid-area');
const weightText = document.getElementById('weight-text');
const weightFill = document.getElementById('weight-fill');
const moneySpan = document.getElementById('hdr-money');
const toastEl = document.getElementById('toast');

const detailEmpty = document.getElementById('detail-empty');
const detailContent = document.getElementById('detail-content');
const detailActions = document.getElementById('detail-actions');
const dIcon = document.getElementById('d-icon');
const dName = document.getElementById('d-name');
const dRarity = document.getElementById('d-rarity');
const dDesc = document.getElementById('d-desc');
const dStats = document.getElementById('d-stats');
const dQtySpan = document.getElementById('d-qty');

const closeBtn = document.getElementById('btn-close-custom');
const useBtn = document.getElementById('btn-use-custom');
const dropBtn = document.getElementById('btn-drop-custom');
const qtyMinus = document.getElementById('qty-minus');
const qtyPlus = document.getElementById('qty-plus');
const tabs = document.querySelectorAll('.inv-tab');

// ---------- HELPERS ----------
function showToast(msg, type = 'success') {
    toastEl.textContent = msg;
    toastEl.className = `toast ${type} show`;
    clearTimeout(toastEl._timer);
    toastEl._timer = setTimeout(() => toastEl.classList.remove('show'), 2500);
}

function triggerMTA(eventName, ...args) {
    if (typeof mta !== 'undefined') {
        mta.triggerEvent(eventName, ...args);
    } else {
        console.log('[MTA]', eventName, args);
    }
}

function updateWeightUI() {
    const percent = Math.min((curWeight / maxWeight) * 100, 100);
    weightFill.style.width = `${percent}%`;
    weightText.textContent = `${curWeight.toFixed(1)}/${maxWeight} kg`;
}

// Get item type from database (or default misc)
function getItemType(itemId) {
    if (!itemDb[itemId]) return 'misc';
    return itemDb[itemId].type || 'misc';
}

// Filter inventory based on category
function getFilteredSlots() {
    if (currentCategory === 'all') return inventory;
    return inventory.filter(slot => {
        if (!slot.id || slot.id === '') return false;
        const type = getItemType(slot.id);
        if (currentCategory === 'food') return type === 'food' || type === 'drink';
        if (currentCategory === 'weapon') return type === 'weapon';
        if (currentCategory === 'medical') return type === 'medical';
        if (currentCategory === 'misc') return !['food','drink','weapon','medical'].includes(type);
        return true;
    });
}

// Render grid - always 24 slots (6x4)
function renderGrid() {
    const filtered = getFilteredSlots();
    const slotMap = {};
    inventory.forEach(slot => { slotMap[slot.slot] = slot; });

    gridArea.innerHTML = '';
    const gridDiv = document.createElement('div');
    gridDiv.className = 'inv-grid';

    for (let i = 1; i <= 24; i++) {
        const slot = slotMap[i];
        const hasItem = slot && slot.id && slot.id !== '';
        // Show slot only if it passes category filter (for items) OR it's empty
        const shouldShow = (!hasItem) || filtered.some(s => s.slot === i);
        if (!shouldShow) {
            // Create empty placeholder (still a slot but invisible item? Actually we create a dummy empty slot)
            const emptyDiv = createSlotElement(null, i);
            gridDiv.appendChild(emptyDiv);
        } else {
            const slotDiv = createSlotElement(slot || null, i);
            gridDiv.appendChild(slotDiv);
        }
    }
    gridArea.appendChild(gridDiv);
}

function createSlotElement(slot, idx) {
    const div = document.createElement('div');
    div.className = 'item-slot';
    div.dataset.slot = idx;

    if (!slot || !slot.id || slot.id === '') {
        div.classList.add('empty');
        div.innerHTML = '';
        div.draggable = false;
    } else {
        const item = itemDb[slot.id] || { label: slot.id, icon: '📦', type: 'misc' };
        div.innerHTML = `
            <div class="item-icon">${item.icon || '?'}</div>
            <div class="item-name">${(item.label || slot.id).substring(0, 12)}</div>
            ${slot.amount > 1 ? `<div class="item-qty">x${slot.amount}</div>` : ''}
        `;
        div.draggable = true;
        div.addEventListener('dragstart', onDragStart);
        div.addEventListener('dragend', onDragEnd);
        if (selectedSlotIndex === idx) div.classList.add('selected');
    }

    div.addEventListener('dragover', onDragOver);
    div.addEventListener('dragleave', onDragLeave);
    div.addEventListener('drop', onDrop);
    div.addEventListener('click', (e) => {
        e.stopPropagation();
        if (!slot || !slot.id) {
            clearDetail();
            return;
        }
        selectSlot(idx);
    });
    return div;
}

// Drag & Drop
function onDragStart(e) {
    const div = e.currentTarget;
    if (div.classList.contains('empty')) {
        e.preventDefault();
        return false;
    }
    dragSrcIndex = parseInt(div.dataset.slot);
    div.classList.add('dragging');
    e.dataTransfer.setData('text/plain', dragSrcIndex);
    e.dataTransfer.effectAllowed = 'move';
}

function onDragEnd(e) {
    e.currentTarget.classList.remove('dragging');
    dragSrcIndex = null;
    clearDragOver();
}

function onDragOver(e) {
    e.preventDefault();
    const target = e.currentTarget;
    if (!target.classList.contains('item-slot')) return;
    target.classList.add('drag-over');
}

function onDragLeave(e) {
    e.currentTarget.classList.remove('drag-over');
}

function onDrop(e) {
    e.preventDefault();
    const target = e.currentTarget;
    target.classList.remove('drag-over');
    const destIndex = parseInt(target.dataset.slot);
    if (dragSrcIndex && dragSrcIndex !== destIndex) {
        triggerMTA('cef:moveItem', dragSrcIndex, destIndex);
    }
}

function clearDragOver() {
    document.querySelectorAll('.item-slot.drag-over').forEach(el => el.classList.remove('drag-over'));
}

// Select an item slot
function selectSlot(slotIndex) {
    selectedSlotIndex = slotIndex;
    const slot = inventory.find(s => s.slot === slotIndex);
    if (!slot || !slot.id) return;

    const item = itemDb[slot.id];
    if (!item) return;

    selectedQty = 1;
    dQtySpan.textContent = '1';

    detailEmpty.style.display = 'none';
    detailContent.style.display = 'flex';
    detailActions.style.display = 'flex';

    dIcon.textContent = item.icon || '📦';
    dName.textContent = item.label || slot.id;

    const rarityMap = { common: 'Phổ Thông', rare: 'Hiếm', epic: 'Sử Thi', legendary: 'Huyền Thoại' };
    const rarity = item.rarity || 'common';
    dRarity.textContent = rarityMap[rarity] || 'Phổ Thông';
    dRarity.className = `detail-rarity rarity-${rarity}`;

    dDesc.textContent = item.desc || 'Không có mô tả.';

    // Stats
    dStats.innerHTML = '';
    if (item.stats) {
        const labelMap = { hunger: 'Đói', thirst: 'Khát', hp: 'Máu', damage: 'Sát Thương', ammo: 'Đạn', range: 'Tầm', weight: 'Trọng Lượng' };
        Object.entries(item.stats).forEach(([k, v]) => {
            dStats.innerHTML += `<div class="detail-stat"><span class="detail-stat-k">${labelMap[k] || k}</span><span class="detail-stat-v">${v}</span></div>`;
        });
    }

    renderGrid(); // re-render để highlight slot được chọn
}

function clearDetail() {
    selectedSlotIndex = null;
    detailEmpty.style.display = 'flex';
    detailContent.style.display = 'none';
    detailActions.style.display = 'none';
    renderGrid();
}

function changeQty(delta) {
    if (!selectedSlotIndex) return;
    const slot = inventory.find(s => s.slot === selectedSlotIndex);
    if (!slot || !slot.id) return;
    const newQty = selectedQty + delta;
    if (newQty >= 1 && newQty <= slot.amount) {
        selectedQty = newQty;
        dQtySpan.textContent = selectedQty;
    }
}

function useItem() {
    if (!selectedSlotIndex) {
        showToast('Chưa chọn vật phẩm!', 'error');
        return;
    }
    triggerMTA('cef:useItem', selectedSlotIndex);
}

function dropItem() {
    if (!selectedSlotIndex) return;
    const slot = inventory.find(s => s.slot === selectedSlotIndex);
    if (!slot || !slot.id) return;
    const amount = Math.min(selectedQty, slot.amount);
    if (amount <= 0) return;
    triggerMTA('cef:dropItem', selectedSlotIndex, amount);
}

// ---------- MTA Interface ----------
window.setVisible = function(visible) {
    if (visible) {
        overlay.classList.remove('hidden');
    } else {
        overlay.classList.add('hidden');
        clearDetail();
    }
};

window.syncInventory = function(inv, weight, maxWt, db) {
    inventory = inv;
    curWeight = weight;
    maxWeight = maxWt;
    if (db) itemDb = db;
    updateWeightUI();
    renderGrid();
    // Nếu slot đang chọn bị mất hoặc số lượng thay đổi, cập nhật
    if (selectedSlotIndex) {
        const slot = inventory.find(s => s.slot === selectedSlotIndex);
        if (!slot || !slot.id || slot.amount === 0) {
            clearDetail();
        } else {
            if (selectedQty > slot.amount) selectedQty = slot.amount;
            dQtySpan.textContent = selectedQty;
        }
    }
};

window.setMoney = function(money) {
    moneySpan.textContent = '$' + money.toLocaleString();
};

// ---------- Event Listeners ----------
closeBtn.addEventListener('click', () => {
    triggerMTA('cef:closeInventory');
    setVisible(false);
});

useBtn.addEventListener('click', useItem);
dropBtn.addEventListener('click', dropItem);
qtyMinus.addEventListener('click', () => changeQty(-1));
qtyPlus.addEventListener('click', () => changeQty(1));

tabs.forEach(tab => {
    tab.addEventListener('click', () => {
        const cat = tab.dataset.cat;
        currentCategory = cat;
        tabs.forEach(t => t.classList.remove('active'));
        tab.classList.add('active');
        clearDetail();
        renderGrid();
    });
});

// Optional: Close on Escape key
document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape' && !overlay.classList.contains('hidden')) {
        setVisible(false);
        triggerMTA('cef:closeInventory');
    }
});

// Dev preview (if opened directly in browser)
if (typeof mta === 'undefined') {
    // Dummy data for testing layout
    const dummyDb = {
        bread: { label: 'Bánh Mì', icon: '🍞', type: 'food', rarity: 'common', desc: 'Bánh mì thơm ngon', stats: { hunger: '+20%' } },
        water: { label: 'Nước', icon: '💧', type: 'drink', rarity: 'common', desc: 'Nước suối mát', stats: { thirst: '+40%' } },
        medkit: { label: 'Hộp Thuốc', icon: '🩺', type: 'medical', rarity: 'rare', desc: 'Hồi phục 60 HP', stats: { hp: '+60 HP' } },
        pistol: { label: 'Súng Lục', icon: '🔫', type: 'weapon', rarity: 'rare', desc: 'Súng ngắn', stats: { damage: '35 DMG' } }
    };
    const dummyInv = [];
    for (let i = 1; i <= 24; i++) dummyInv.push({ id: '', amount: 0, slot: i });
    dummyInv[0] = { id: 'bread', amount: 3, slot: 1 };
    dummyInv[1] = { id: 'water', amount: 2, slot: 2 };
    dummyInv[2] = { id: 'medkit', amount: 1, slot: 3 };
    dummyInv[3] = { id: 'pistol', amount: 1, slot: 4 };
    syncInventory(dummyInv, 2.8, 30, dummyDb);
    setVisible(true);
}