const { createApp, ref, computed, onMounted, onUnmounted } = Vue;

console.log('[NS-UsedCarDealer:NUI] Initializing app.js script...');

const app = createApp({
  setup() {
    const activeView = ref('none');

    // 1. オークション閲覧ビュー関連
    const activeAuctions = ref([]);
    const selectedClass = ref('all');
    const selectedAuction = ref(null);
    const bidInputAmount = ref(null);
    const vehicleClasses = ['Super', 'Sports', 'Sedans', 'Coupes', 'SUVs', 'Muscle', 'Compacts', 'Motorcycles', 'Off-road', 'Vans'];

    // 2. 出品端末ビュー関連
    const listingTab = ref('create');
    const companyVehicles = ref([]);
    const selectedListingVehicle = ref(null);
    const listingConfig = ref({ minDays: 1, maxDays: 14, defaultDays: 3 });
    const listingForm = ref({
      minPrice: 10000,
      instantPrice: 0,
      durationDays: 3,
      imageUrl: ''
    });

    // 3. 車両受取ビュー関連
    const pickupVehicles = ref([]);

    // 4. 管理者ビュー関連
    const adminTab = ref('home');
    const adminAuctions = ref([]);
    const priceList = ref([]);
    const priceSearch = ref('');
    const histories = ref({ sales: [], exports: [] });
    const historySubTab = ref('sales');

    // 車両展示関連
    const showDisplayModal = ref(false);
    const targetDisplayAuction = ref(null);
    const selectedSlotId = ref(1);
    const displaySlotCount = ref(4);

    const defaultCarImage = 'https://images.unsplash.com/photo-1503376780353-7e6692767b70?auto=format&fit=crop&w=800&q=80';

    // NUI通信ヘルパー (動的リソース名解決)
    const getResourceName = () => {
      try {
        if (window.GetParentResourceName) {
          return window.GetParentResourceName();
        }
      } catch (e) {}
      return 'NS-UsedCarDealer';
    };

    const fetchNUI = async (eventName, data = {}) => {
      const resName = getResourceName();
      console.log(`[NS-UsedCarDealer:NUI] -> Sending callback: [${eventName}] to https://${resName}/${eventName}`, data);
      try {
        const res = await fetch(`https://${resName}/${eventName}`, {
          method: 'POST',
          headers: { 'Content-Type': 'application/json; charset=UTF-8' },
          body: JSON.stringify(data)
        });
        const result = await res.json();
        console.log(`[NS-UsedCarDealer:NUI] <- Response from [${eventName}]:`, result);
        return result;
      } catch (err) {
        console.warn(`[NS-UsedCarDealer:NUI] ! Callback [${eventName}] failed:`, err);
        return null;
      }
    };

    const closeUI = () => {
      console.log('[NS-UsedCarDealer:NUI] Closing UI');
      activeView.value = 'none';
      selectedAuction.value = null;
      showDisplayModal.value = false;
      adminTab.value = 'home';
      fetchNUI('closeUI');
    };

    const handleMessage = (event) => {
      const data = event.data;
      if (!data || !data.action) return;

      console.log('[NS-UsedCarDealer:NUI] Received window message action:', data.action, data);

      const { action, auctions, vehicles, activeAuctions: aucList, config, prices, histories: histData, maxSlots, auction: singleAuction } = data;

      if (action === 'openAuctionView') {
        activeAuctions.value = auctions || [];
        selectedClass.value = 'all';
        selectedAuction.value = null;
        activeView.value = 'auction';
      } else if (action === 'openAuctionDetail') {
        if (singleAuction) {
          selectedAuction.value = singleAuction;
          const minRequired = (singleAuction.current_bid > 0) ? singleAuction.current_bid + 1000 : singleAuction.min_price;
          bidInputAmount.value = minRequired;
          activeView.value = 'auction';
        }
      } else if (action === 'openListingView') {
        companyVehicles.value = vehicles || [];
        activeAuctions.value = aucList || [];
        selectedListingVehicle.value = null;
        listingConfig.value = config || { minDays: 1, maxDays: 14, defaultDays: 3 };
        listingTab.value = 'create';
        activeView.value = 'listing';
      } else if (action === 'openPickupView') {
        pickupVehicles.value = vehicles || [];
        activeView.value = 'pickup';
      } else if (action === 'openAdminView') {
        adminAuctions.value = auctions || [];
        companyVehicles.value = vehicles || [];
        priceList.value = prices || [];
        histories.value = histData || { sales: [], exports: [] };
        displaySlotCount.value = maxSlots || 4;
        adminTab.value = 'home';
        activeView.value = 'admin';
      } else if (action === 'close') {
        activeView.value = 'none';
        selectedAuction.value = null;
        showDisplayModal.value = false;
      }
    };

    const handleKeyDown = (e) => {
      if (e.key === 'Escape' && activeView.value !== 'none') {
        if (showDisplayModal.value) {
          showDisplayModal.value = false;
        } else if (selectedAuction.value) {
          selectedAuction.value = null;
        } else {
          closeUI();
        }
      }
    };

    onMounted(() => {
      console.log('[NS-UsedCarDealer:NUI] Vue 3 App mounted successfully!');
      window.addEventListener('message', handleMessage);
      window.addEventListener('keydown', handleKeyDown);
    });

    onUnmounted(() => {
      window.removeEventListener('message', handleMessage);
      window.removeEventListener('keydown', handleKeyDown);
    });

    const filteredAuctions = computed(() => {
      if (selectedClass.value === 'all') return activeAuctions.value;
      return activeAuctions.value.filter(a => (a.class_name || '').toLowerCase() === selectedClass.value.toLowerCase());
    });

    const getClassCount = (cls) => {
      return activeAuctions.value.filter(a => (a.class_name || '').toLowerCase() === cls.toLowerCase()).length;
    };

    const filteredPriceList = computed(() => {
      if (!priceSearch.value) return priceList.value;
      const q = priceSearch.value.toLowerCase();
      return priceList.value.filter(p => 
        (p.model || '').toLowerCase().includes(q) || 
        (p.brand || '').toLowerCase().includes(q) || 
        (p.name || '').toLowerCase().includes(q)
      );
    });

    const openDetailModal = (auc) => {
      selectedAuction.value = auc;
      const minRequired = (auc.current_bid > 0) ? auc.current_bid + 1000 : auc.min_price;
      bidInputAmount.value = minRequired;
    };

    const selectListingVehicle = (veh) => {
      selectedListingVehicle.value = veh;
      listingForm.value.minPrice = veh.base_price ? Math.floor(veh.base_price * 0.7) : 10000;
      listingForm.value.instantPrice = veh.base_price ? Math.floor(veh.base_price * 0.9) : 0;
      listingForm.value.durationDays = listingConfig.value.defaultDays || 3;
      listingForm.value.imageUrl = veh.image_url || '';
    };

    const submitBid = async () => {
      if (!selectedAuction.value || !bidInputAmount.value) return;
      const res = await fetchNUI('placeBid', {
        auctionId: selectedAuction.value.auction_id,
        bidAmount: bidInputAmount.value
      });
      if (res && res.success) {
        selectedAuction.value.current_bid = bidInputAmount.value;
        const target = activeAuctions.value.find(a => a.auction_id === selectedAuction.value.auction_id);
        if (target) target.current_bid = bidInputAmount.value;
        selectedAuction.value = null;
      }
    };

    const submitInstantBuy = async () => {
      if (!selectedAuction.value) return;
      const res = await fetchNUI('instantBuy', {
        auctionId: selectedAuction.value.auction_id
      });
      if (res && res.success) {
        activeAuctions.value = activeAuctions.value.filter(a => a.auction_id !== selectedAuction.value.auction_id);
        selectedAuction.value = null;
        closeUI();
      }
    };

    const submitCreateAuction = async () => {
      if (!selectedListingVehicle.value) return;
      const res = await fetchNUI('createAuction', {
        vehicleId: selectedListingVehicle.value.id,
        minPrice: listingForm.value.minPrice,
        instantPrice: listingForm.value.instantPrice,
        durationDays: listingForm.value.durationDays,
        imageUrl: listingForm.value.imageUrl
      });
      if (res && res.success) {
        companyVehicles.value = companyVehicles.value.filter(v => v.id !== selectedListingVehicle.value.id);
        selectedListingVehicle.value = null;
        closeUI();
      }
    };

    const submitCancelAuction = async (auctionId) => {
      const res = await fetchNUI('cancelAuction', { auctionId });
      if (res && res.success) {
        activeAuctions.value = activeAuctions.value.filter(a => a.auction_id !== auctionId);
        adminAuctions.value = adminAuctions.value.filter(a => a.auction_id !== auctionId);
      }
    };

    const openDisplaySlotModal = (auc) => {
      targetDisplayAuction.value = auc;
      selectedSlotId.value = 1;
      showDisplayModal.value = true;
    };

    const confirmSetDisplay = async () => {
      if (!targetDisplayAuction.value) return;
      const res = await fetchNUI('setVehicleDisplay', {
        auctionId: targetDisplayAuction.value.auction_id,
        slotId: selectedSlotId.value
      });
      if (res && res.success) {
        targetDisplayAuction.value.display_slot = selectedSlotId.value;
        showDisplayModal.value = false;
      }
    };

    const removeDisplaySlot = async (slotId) => {
      const res = await fetchNUI('removeVehicleDisplay', { slotId });
      if (res && res.success) {
        const target = adminAuctions.value.find(a => a.display_slot === slotId);
        if (target) target.display_slot = null;
      }
    };

    const claimVehicle = async (plate) => {
      const res = await fetchNUI('claimVehicle', { plate });
      if (res && res.success) {
        pickupVehicles.value = pickupVehicles.value.filter(v => v.plate !== plate);
      }
    };

    const adminReturnVehicle = async (vehicleId) => {
      const res = await fetchNUI('adminReturnVehicle', { vehicleId });
      if (res && res.success) {
        companyVehicles.value = companyVehicles.value.filter(v => v.id !== vehicleId);
      }
    };

    const adminExportVehicle = async (vehicleId) => {
      const res = await fetchNUI('adminExportVehicle', { vehicleId });
      if (res && res.success) {
        companyVehicles.value = companyVehicles.value.filter(v => v.id !== vehicleId);
      }
    };

    const saveVehiclePrice = async (item) => {
      await fetchNUI('saveVehiclePrice', {
        model: item.model,
        customPrice: item.customPrice
      });
    };

    const deleteHistoryItem = async (type, id) => {
      const res = await fetchNUI('deleteHistoryItem', { type, id });
      if (res && res.success) {
        if (type === 'sale') {
          histories.value.sales = histories.value.sales.filter(s => s.id !== id);
        } else {
          histories.value.exports = histories.value.exports.filter(e => e.id !== id);
        }
      }
    };

    const clearAllHistories = async (type) => {
      const res = await fetchNUI('clearAllHistories', { type });
      if (res && res.success) {
        histories.value = { sales: [], exports: [] };
      }
    };

    const formatPrice = (val) => {
      if (val === undefined || val === null) return '0';
      return Number(val).toLocaleString();
    };

    const getRemainingTime = (endMs) => {
      if (!endMs) return '終了';
      const now = Date.now();
      const diff = Math.max(0, Math.floor((endMs - now) / 1000));
      if (diff <= 0) return '終了';
      const days = Math.floor(diff / 86400);
      const hours = Math.floor((diff % 86400) / 3600);
      const mins = Math.floor((diff % 3600) / 60);

      if (days > 0) return `${days}日 ${hours}時間`;
      if (hours > 0) return `${hours}時間 ${mins}分`;
      return `${mins}分`;
    };

    const getPerfLabel = (type, level) => {
      level = Number(level) || 0;
      if (type === 'engine') {
        const map = ['Stock', 'Lv 1', 'Lv 2', 'Lv 3', 'Lv 4 (EMS)'];
        return map[level] || 'Stock';
      }
      if (type === 'brakes' || type === 'transmission') {
        const map = ['Stock', 'Street', 'Sport', 'Race'];
        return map[level] || 'Stock';
      }
      if (type === 'suspension') {
        const map = ['Stock', 'Lowered', 'Street', 'Sport', 'Competition'];
        return map[level] || 'Stock';
      }
      if (type === 'armour') {
        const map = ['None', '20%', '40%', '60%', '80%', '100%'];
        return map[level] || 'None';
      }
      return 'Stock';
    };

    const handleImgError = (e) => {
      e.target.src = defaultCarImage;
    };

    return {
      activeView,
      activeAuctions,
      selectedClass,
      selectedAuction,
      bidInputAmount,
      vehicleClasses,
      listingTab,
      companyVehicles,
      selectedListingVehicle,
      listingConfig,
      listingForm,
      pickupVehicles,
      adminTab,
      adminAuctions,
      priceList,
      priceSearch,
      histories,
      historySubTab,
      showDisplayModal,
      targetDisplayAuction,
      selectedSlotId,
      displaySlotCount,
      defaultCarImage,
      filteredAuctions,
      filteredPriceList,
      getClassCount,
      closeUI,
      openDetailModal,
      selectListingVehicle,
      submitBid,
      submitInstantBuy,
      submitCreateAuction,
      submitCancelAuction,
      openDisplaySlotModal,
      confirmSetDisplay,
      removeDisplaySlot,
      claimVehicle,
      adminReturnVehicle,
      adminExportVehicle,
      saveVehiclePrice,
      deleteHistoryItem,
      clearAllHistories,
      formatPrice,
      getRemainingTime,
      getPerfLabel,
      handleImgError
    };
  }
});

app.mount('#app');
console.log('[NS-UsedCarDealer:NUI] App mounted to #app');
