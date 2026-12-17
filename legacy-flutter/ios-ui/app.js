(() => {
  'use strict';

  const $ = (selector, root = document) => root.querySelector(selector);
  const $$ = (selector, root = document) => [...root.querySelectorAll(selector)];
  const win = $('#app-window');
  const content = $('#page-content');
  const scroller = $('#page-scroll');
  const modal = $('#modal-layer');
  const orb = $('#floating-orb');
  const root = document.documentElement;
  const motion = window.IOSMotion;
  const tabs = [
    { id: 'overview', label: '概览', icon: 'home', color: '#007aff' },
    { id: 'features', label: '功能', icon: 'sliders', color: '#ffb020' },
    { id: 'components', label: '组件', icon: 'grid', color: '#af52de' },
    { id: 'settings', label: '设置', icon: 'settings', color: '#8e8e93' }
  ];
  const colors = ['#007aff', '#af52de', '#ff2d55', '#ff3b30', '#ff9500', '#34c759', '#32a6b9', '#5856d6'];
  const colorNames = ['蓝色', '紫色', '粉色', '红色', '橙色', '绿色', '青色', '靛蓝色'];
  const defaults = {
    theme: 'light', accent: '#007aff', glass: true, backdrop: true,
    transparency: 20, blur: 30, motion: true, motionAmount: 104,
    font: 14, layout: 'auto', haptics: true, overlay: true, fps: true,
    enabled: true, autosave: true, notifications: false, brightness: 52,
    quantity: 2, quality: '中', period: '周', componentSwitch: true, volume: 40
  };
  const storageKey = 'iosui.preferences.v1';
  let state = { ...defaults };
  try {
    const saved = JSON.parse(localStorage.getItem(storageKey) || '{}');
    for (const key of Object.keys(defaults)) {
      if (typeof saved[key] === typeof defaults[key]) state[key] = saved[key];
    }
  } catch (_) { /* Some file WebViews disable local storage. */ }
  if (!['light', 'dark'].includes(state.theme)) state.theme = 'light';
  if (!['auto', 'phone', 'tablet'].includes(state.layout)) state.layout = 'auto';
  if (!colors.includes(state.accent)) state.accent = defaults.accent;
  if (!['日', '周', '月', '年'].includes(state.period)) state.period = '周';
  if (!['低', '中', '高'].includes(state.quality)) state.quality = '中';
  const limits = { transparency: [0, 80], blur: [0, 60], motionAmount: [0, 160], font: [12, 18], brightness: [0, 100], volume: [0, 100], quantity: [0, 99] };
  for (const [key, [min, max]] of Object.entries(limits)) {
    state[key] = Number.isFinite(state[key]) ? Math.max(min, Math.min(max, state[key])) : defaults[key];
  }
  let currentTab = 'overview';
  let subpage = null;
  let focusedBeforeModal;
  let modalActions = [];
  let modalVersion = 0;
  let modalClosing = false;
  let outgoingLayer = null;
  let outgoingPane = null;
  let pageVersion = 0;
  let log = [];
  let previousFrame = 0;
  let frameTimes = [];
  let lastMetricsUpdate = 0;
  let lastMetrics = { fps: '—', ms: '—' };
  const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
  const escapeHTML = value => String(value).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
  const icon = (name, extra = '') => `<svg class="icon ${extra}" aria-hidden="true"><use href="#i-${name}"/></svg>`;
  const tile = (name, color) => `<span class="tile-icon" style="--tile:${color}">${icon(name)}</span>`;
  const label = text => `<h2 class="section-label">${text}</h2>`;
  const section = (name, html, note = '') => `<section class="section">${name ? label(name) : ''}<div class="group">${html}</div>${note ? `<p class="note">${note}</p>` : ''}</section>`;
  const switchRow = (text, key, symbol, color) => `<div class="row ${symbol ? 'has-icon' : ''}">${symbol ? tile(symbol, color) : ''}<span class="row-main" id="label-${key}">${text}</span><button class="switch" role="switch" aria-checked="${state[key]}" aria-labelledby="label-${key}" data-toggle="${key}"></button></div>`;
  const linkRow = (text, action, symbol, color, value = '') => `<button class="row row-button ${symbol ? 'has-icon' : 'action-row'}" data-action="${action}">${symbol ? tile(symbol, color) : ''}<span class="row-main">${text}</span>${value ? `<span class="row-value">${value}</span>` : ''}${icon('chevron', 'row-chevron')}</button>`;
  const segments = (key, options) => `<div class="segment" role="group" style="--segment-count:${options.length};--segment-index:${Math.max(0,options.findIndex(([v])=>v===state[key]))}" aria-label="${({ theme: '外观', layout: '布局模式', period: '时间范围', quality: '质量' })[key] || key}"><span class="segment-selection" aria-hidden="true"></span>${options.map(([value, text]) => `<button data-segment="${key}" data-value="${value}" aria-pressed="${state[key] === value}">${text}</button>`).join('')}</div>`;
  const range = (key, min, max, aria) => `<input type="range" min="${min}" max="${max}" value="${state[key]}" data-range="${key}" aria-label="${aria}" style="--range:${(state[key] - min) / (max - min) * 100}%">`;
  const slider = (text, key, min, max, unit) => `<div class="row setting-slider"><div class="slider-label"><span>${text}</span><output class="row-value" data-output="${key}" data-unit="${unit}">${state[key]}${unit}</output></div>${range(key, min, max, text)}</div>`;
  const stepper = () => `<span class="stepper-value" data-quantity>${state.quantity}</span><div class="stepper"><button data-step="-1" aria-label="减少数量" ${state.quantity === 0 ? 'disabled' : ''}>${icon('minus')}</button><button data-step="1" aria-label="增加数量" ${state.quantity === 99 ? 'disabled' : ''}>${icon('plus')}</button></div>`;

  function addLog(message) {
    log.unshift({ time: new Date().toLocaleTimeString('zh-CN', { hour12: false }), message });
    log = log.slice(0, 30);
    const count = $('[data-log-count]');
    if (count) count.textContent = `${log.length} 条`;
  }

  function sendNative(message) {
    if (!window.bridge || typeof window.bridge.callLua !== 'function') return false;
    try {
      const bytes = new TextEncoder().encode(JSON.stringify(message));
      let binary = '';
      bytes.forEach(byte => { binary += String.fromCharCode(byte); });
      window.bridge.callLua(`iosUIEvent('${btoa(binary)}')`);
      return true;
    } catch (_) { addLog('宿主连接暂不可用'); return false; }
  }

  function save(force = false) {
    try {
      if (force || state.autosave) localStorage.setItem(storageKey, JSON.stringify(state));
      else localStorage.removeItem(storageKey);
      return true;
    } catch (_) { return false; }
  }

  function saveManually() {
    toast(save(true) ? '设置已保存' : '当前环境不支持保存，设置仅本次有效');
  }

  function haptic() {
    if (state.haptics && navigator.vibrate) navigator.vibrate(5);
  }

  function isAnimated() { return state.motion && !reducedMotion.matches; }

  function applyAppearance() {
    document.body.classList.toggle('dark', state.theme === 'dark');
    document.body.classList.toggle('no-glass', !state.glass);
    document.body.classList.toggle('reduced-motion', !state.motion);
    document.body.classList.toggle('overlay-off', !state.overlay);
    root.style.setProperty('--accent', state.accent);
    const rgb = state.accent.match(/[a-f\d]{2}/gi).map(v => parseInt(v, 16)).join(',');
    root.style.setProperty('--accent-rgb', rgb);
    root.style.setProperty('--surface-alpha', 1 - state.transparency / 100);
    root.style.setProperty('--blur', state.backdrop ? `${state.blur}px` : '0px');
    root.style.setProperty('--dynamic-blur', `${state.motion ? state.motionAmount / 15 : 0}px`);
    root.style.setProperty('--ui-font', `${state.font}px`);
    const metrics = $('.metrics');
    if (metrics) metrics.hidden = !state.fps;
  }

  function updateLayout() {
    const width = win.offsetWidth;
    win.classList.toggle('tablet', width >= 520 && state.layout !== 'phone');
  }

  function layoutRect() {
    const visual=win.getBoundingClientRect();
    return {left:parseFloat(win.style.left)||visual.left,top:parseFloat(win.style.top)||visual.top,width:win.offsetWidth,height:win.offsetHeight};
  }

  function setSize(width, height, centered = false) {
    const maxW = Math.max(240, window.innerWidth - 24);
    const maxH = Math.max(240, window.innerHeight - 32);
    width = Math.min(Math.max(300, width), maxW);
    height = Math.min(Math.max(350, height), maxH);
    const old = layoutRect();
    win.style.width = `${width}px`;
    win.style.height = `${height}px`;
    if(!win.style.left)win.style.transform = 'none';
    win.style.left = `${Math.max(12, Math.min(centered ? (innerWidth - width) / 2 : old.left, innerWidth - width - 12))}px`;
    win.style.top = `${Math.max(16, Math.min(centered ? (innerHeight - height) / 2 : old.top, innerHeight - height - 16))}px`;
    updateLayout();
  }

  function setLayout(value) {
    if (value === 'tablet' && innerWidth < 544) {
      state.layout = 'auto';
      toast('横屏后可展开侧栏');
    } else {
      state.layout = value;
      if (value === 'tablet') setSize(620, 460, true);
      if (value === 'phone') setSize(400, 616, true);
    }
    updateLayout();
  }

  function renderNavigation() {
    $('.tab-bar').innerHTML = tabs.map(t => `<button class="nav-button" data-tab="${t.id}" ${currentTab === t.id ? 'aria-current="page"' : ''}>${icon(t.icon)}<span>${t.label}</span></button>`).join('');
    $('.sidebar-nav').innerHTML = tabs.map(t => `<button class="nav-button" data-tab="${t.id}" ${currentTab === t.id ? 'aria-current="page"' : ''}>${tile(t.icon, t.color)}<span>${t.label}</span></button>`).join('');
  }

  function overview() {
    return `<h1 class="page-title">概览</h1>
      <div class="group hero-card"><div class="app-icon">${icon('sparkles')}</div><div><div class="hero-name">Qimgui iOS</div><div class="hero-description">iOS 风格交互面板</div></div><span class="running-badge">运行中</span></div>
      <div class="metrics" ${state.fps ? '' : 'hidden'}><div class="metric"><div class="metric-label">帧率</div><div class="metric-value"><span data-fps>${lastMetrics.fps}</span><small>FPS</small></div></div><div class="metric"><div class="metric-label">帧间隔</div><div class="metric-value"><span data-ms>${lastMetrics.ms}</span><small>ms</small></div></div><div class="metric"><div class="metric-label">像素比</div><div class="metric-value">${devicePixelRatio.toFixed(2)}<small>×</small></div></div></div>
      ${section('快捷设置', switchRow('启用覆盖层', 'overlay', 'eye', '#007aff') + switchRow('显示帧率', 'fps', 'sliders', '#34c759') + switchRow('触感反馈', 'haptics', 'phone', '#ffb020'), '点按右上角，窗口会收起为悬浮球。拖动顶部移动窗口，拖动右下角调整大小。')}
      ${section('', linkRow('运行日志', 'logs', 'list', '#8e8e93', `<span data-log-count>${log.length} 条</span>`) + linkRow('关于本模板', 'about', 'info', '#5856d6'))}
      <p class="footer-signature">Designed to feel familiar.</p>`;
  }

  function features() {
    return `<h1 class="page-title">功能</h1>
      ${section('通用', switchRow('功能总开关', 'enabled', 'power', '#34c759') + switchRow('自动保存', 'autosave', 'download', '#007aff') + switchRow('消息通知', 'notifications', 'bell', '#ff3b30'))}
      ${section('参数', `<div class="row range-row">${icon('sun')}${range('brightness', 0, 100, '参数强度')}${icon('sun')}</div><div class="row has-icon">${tile('grid', '#af52de')}<span class="row-main">数量</span>${stepper()}</div><div class="row segment-row">${segments('quality', [['低', '低'], ['中', '中'], ['高', '高']])}</div>` + linkRow('刷新间隔', 'refresh-info', 'clock', '#5856d6', '自动'), '这里的参数用于交互演示。自动保存开启后，外观和参数会在下次打开时恢复。')}
      ${section('状态', `<div class="row progress-row"><div class="progress-label"><span>参数强度</span><output class="row-value" data-output="brightness" data-unit="%">${state.brightness}%</output></div><div class="progress-track"><span data-brightness-progress style="width:${state.brightness}%"></span></div></div>`)}
      ${section('', '<button class="row row-button centered-row danger-text" data-action="reset">恢复默认设置</button>')}`;
  }

  function components() {
    return `<h1 class="page-title">组件</h1>
      ${section('按钮', `<div class="row button-showcase"><button class="sample-button filled" data-action="sample-fill">填充</button><button class="sample-button tinted" data-action="sample-tint">着色</button><button class="sample-button gray" data-action="sample-gray">灰色</button><button class="sample-button" data-action="sample-text">文本</button></div><div class="row button-showcase"><button class="sample-button filled pill" data-action="get">${icon('download')}获取</button><button class="sample-button tinted pill" data-action="share">${icon('share')}分享</button><button class="sample-button destructive pill" data-action="delete">${icon('trash')}删除</button></div>`)}
      ${section('选择控件', switchRow('开关', 'componentSwitch') + `<div class="row segment-row">${segments('period', [['日','日'],['周','周'],['月','月'],['年','年']])}</div><div class="row range-row">${icon('volume')}${range('volume', 0, 100, '音量')}</div><div class="row"><span class="row-main">步进器</span>${stepper()}</div>`)}
      ${section('指示器', '<div class="row progress-row"><div class="progress-label"><span>进度条</span><span class="row-value">40%</span></div><div class="progress-track"><span></span></div></div><div class="row"><span class="row-main">正在载入</span><span class="spinner" role="status" aria-label="载入动画演示"></span></div>')}
      ${section('更多', linkRow('弹窗与操作表', 'dialogs', 'chat', '#34c759') + linkRow('图标', 'icons', 'sparkles', '#ff9500', '20 个') + linkRow('列表样式', 'lists', 'list', '#007aff'))}`;
  }

  function settings() {
    return `<h1 class="page-title">设置</h1>
      ${section('外观', `<div class="row segment-row">${segments('theme', [['light','浅色'],['dark','深色']])}</div><div class="color-swatches" role="group" aria-label="强调色">${colors.map((c, i) => `<button class="color-swatch" style="--swatch:${c}" data-color="${c}" aria-label="${colorNames[i]}" aria-pressed="${state.accent === c}"></button>`).join('')}</div>`, '强调色用于按钮、选中状态和滑块。')}
      ${section('材质', switchRow('磨砂玻璃', 'glass', 'sparkles', '#32a6b9') + switchRow('模糊窗口后方画面', 'backdrop', 'eye', '#5856d6'), '透明背景，无装饰壁纸。磨砂只采样网页内位于窗口后方的内容。')}
      ${section('窗口背景', slider('透明度', 'transparency', 0, 80, '%') + slider('模糊半径', 'blur', 0, 60, ' pt'))}
      ${section('动画', switchRow('动态模糊', 'motion', 'sparkles', '#af52de') + slider('模糊程度', 'motionAmount', 0, 160, '%'), '页面切换和窗口展开时，内容逐渐从模糊变清晰。')}
      ${section('显示', `<div class="row range-row"><span class="font-small">AA</span>${range('font', 12, 18, '字体大小')}<span class="font-large">AA</span></div><div class="row segment-row">${segments('layout', [['auto','自动'],['phone','手机'],['tablet','平板']])}</div>`, '自动模式随窗口宽度切换底栏和侧栏。拖动右下角可调整窗口大小。')}
      ${section('', switchRow('触感反馈', 'haptics', 'phone', '#ffb020') + linkRow('关于', 'about', 'info', '#5856d6', '1.0.0'))}
      ${section('', '<button class="row row-button centered-row danger-text" data-action="exit">退出程序</button>')}`;
  }

  function details(name) {
    if (name === 'dialogs') return `<h1 class="page-title">弹窗与操作表</h1>${section('提醒', linkRow('单按钮提醒', 'alert-one') + linkRow('双按钮提醒', 'alert-two') + linkRow('三按钮提醒', 'alert-three'))}${section('操作表', linkRow('显示操作表', 'sheet'))}${section('轻提示', linkRow('显示轻提示', 'toast'), '轻提示会在顶部短暂显示，不打断当前操作。')}`;
    if (name === 'icons') return `<h1 class="page-title">图标</h1>${section('', `<div class="icon-grid">${['home','sliders','grid','settings','download','share','trash','sun','volume','sparkles','eye','info','bell','clock','power','list','chat','phone','lock','check'].map(n=>`<button data-icon-name="${n}" aria-label="${n}">${icon(n)}<span>${n}</span></button>`).join('')}</div>`)}`;
    if (name === 'lists') return `<h1 class="page-title">列表样式</h1>${section('基础列表', '<div class="row"><span class="row-main">默认行</span><span class="row-value">内容</span></div>' + linkRow('带箭头的行', 'toast'))}${section('图标列表', linkRow('通知', 'toast', 'bell', '#ff3b30', '已开启') + linkRow('隐私', 'toast', 'lock', '#007aff') + switchRow('触感反馈', 'haptics', 'phone', '#ff9500'))}`;
    if (name === 'logs') return `<h1 class="page-title">运行日志</h1>${section('', log.map(e=>`<div class="log-entry"><time class="log-time">${escapeHTML(e.time)}</time><span>${escapeHTML(e.message)}</span></div>`).join(''))}`;
    return '';
  }

  function render(animate = true, transition = 'tab', direction = 1) {
    const version = ++pageVersion;
    if (outgoingPane) motion.stop(outgoingPane);
    outgoingLayer?.remove();
    outgoingLayer = null;
    outgoingPane = null;
    const oldScroll = scroller.scrollTop;
    const oldState = motion.snapshot(content);
    motion.stop(content);
    if (animate && isAnimated() && content.childElementCount) {
      const pane = content.cloneNode(true);
      pane.removeAttribute('id');
      $$('[id]', pane).forEach(el=>el.removeAttribute('id'));
      pane.setAttribute('aria-hidden','true');
      pane.inert = true;
      pane.style.position = 'relative';
      pane.style.top = `${-oldScroll}px`;
      const layer = document.createElement('div');
      layer.className = 'page-transition-layer';
      layer.style.top = `${parseFloat(getComputedStyle(scroller).paddingTop)}px`;
      layer.style.bottom = `${win.classList.contains('tablet') ? 0 : 48}px`;
      layer.append(pane);
      $('.window-body').append(layer);
      outgoingLayer = layer;
      outgoingPane = pane;
      motion.set(pane, oldState);
      const exitX = transition==='push' ? -scroller.clientWidth*.22 : transition==='pop' ? scroller.clientWidth*.45 : -10*direction;
      motion.spring(pane,{x:exitX,y:0,opacity:0,scale:transition==='tab'?.995:1,blur:0},{response:.3,damping:1}).then(()=>{
        layer.remove();
        if(version===pageVersion){outgoingLayer=null;outgoingPane=null;}
      });
    }
    const title = subpage ? ({ dialogs: '弹窗与操作表', icons: '图标', lists: '列表样式', logs: '运行日志' })[subpage] : tabs.find(t=>t.id === currentTab).label;
    $('#compact-title').textContent = title;
    $('#back-button').hidden = !subpage;
    $('#back-button span').textContent = currentTab === 'overview' ? '概览' : '组件';
    $('#back-button').setAttribute('aria-label', `返回${currentTab === 'overview' ? '概览' : '组件'}页`);
    win.classList.toggle('subpage', Boolean(subpage));
    content.innerHTML = subpage ? details(subpage) : ({ overview, features, components, settings })[currentTab]();
    renderNavigation();
    scroller.scrollTop = 0;
    win.classList.remove('scrolled');
    if (animate && isAnimated()) {
      const enterX=transition==='push'?scroller.clientWidth*.8:transition==='pop'?-scroller.clientWidth*.2:12*direction;
      motion.set(content,{x:enterX,y:0,scale:1,opacity:transition==='tab'?.2:.5,blur:transition==='tab'?Math.min(2,state.motionAmount/70):0});
      motion.spring(content,{x:0,y:0,scale:1,opacity:1,blur:0},{response:transition==='tab'?.32:.42,damping:1});
    } else motion.set(content,{x:0,y:0,scale:1,opacity:1,blur:0});
    applyAppearance();
  }

  function toast(text) {
    window.IOSToast.show(text);
    addLog(text);
  }

  function closeModal(instant = false) {
    if(modal.hidden)return;
    const version=++modalVersion;
    const panel=$('.dialog, .action-sheet',modal);
    modalClosing = true;
    modal.inert = true;
    modal.style.pointerEvents = 'none';
    modalActions = [];
    $('.window-body').inert = false;
    $('.sidebar').inert = false;
    $('#resize-handle').inert = false;
    if (focusedBeforeModal?.isConnected) focusedBeforeModal.focus({ preventScroll: true });
    const clear=()=>{
      if(version!==modalVersion)return;
      modal.hidden = true;
      modal.innerHTML = '';
      modalClosing=false;
      modal.inert=false;
      $('.window-body').inert = false;
      $('.sidebar').inert = false;
      $('#resize-handle').inert = false;
    };
    if(instant||!isAnimated()){motion.stop(modal);if(panel)motion.stop(panel);clear();return;}
    motion.spring(modal,{opacity:0},{response:.24,damping:1});
    const isSheet=modal.classList.contains('sheet-layer');
    motion.spring(panel,{y:isSheet?panel.offsetHeight+18:0,scale:isSheet?1:.97,opacity:0},{response:.28,damping:1}).then(clear);
  }

  function openModal(html, actions, sheet = false) {
    const wasOpen=!modal.hidden;
    const wasClosing=modalClosing;
    ++modalVersion;
    modalClosing=false;
    modal.inert=false;
    modal.style.pointerEvents = '';
    const previousPanel=$('.dialog, .action-sheet',modal);
    if(previousPanel)motion.stop(previousPanel);
    if(!wasOpen||wasClosing)focusedBeforeModal = document.activeElement;
    modalActions = actions;
    modal.classList.toggle('sheet-layer', sheet);
    modal.innerHTML = html;
    modal.hidden = false;
    $('.window-body').inert = true;
    $('.sidebar').inert = true;
    $('#resize-handle').inert = true;
    const panel=$('.dialog, .action-sheet',modal);
    if(!wasOpen)motion.set(modal,{opacity:0});
    motion.set(panel,{y:sheet?panel.offsetHeight+18:0,scale:sheet?1:1.06,opacity:sheet?1:0});
    motion.spring(modal,{opacity:1},{response:.3,damping:1,instant:!isAnimated()});
    motion.spring(panel,{y:0,scale:1,opacity:1},{response:sheet?.46:.36,damping:sheet?.92:.88,instant:!isAnimated()});
    $('button', modal)?.focus();
    haptic();
  }

  function alertBox(title, message, actions) {
    openModal(`<section class="dialog" role="alertdialog" aria-modal="true" aria-labelledby="dialog-title" aria-describedby="dialog-message"><div class="dialog-copy"><h2 id="dialog-title">${title}</h2><p id="dialog-message">${message}</p></div><div class="dialog-actions">${actions.map((a,i)=>`<button data-modal-action="${i}" class="${a.danger?'danger-text':''} ${a.strong?'strong':''}">${a.label}</button>`).join('')}</div></section>`, actions);
  }

  function deleteAlert() { alertBox('删除这条记录？', '删除后将无法恢复。', [{ label: '取消' }, { label: '删除', danger: true, run: () => { toast('演示记录已删除'); sendNative({type:'action', action:'delete-demo'}); } }]); }

  function sheet() {
    const actions = [{label:'保存设置',run:saveManually}, {label:'分享',run:share}, {label:'删除记录',danger:true,run:deleteAlert}, {label:'取消'}];
    openModal(`<section class="action-sheet" role="dialog" aria-modal="true" aria-label="操作表"><div class="sheet-group"><div class="sheet-title">选择要执行的操作</div>${actions.slice(0,3).map((a,i)=>`<button data-modal-action="${i}" class="${a.danger?'danger-text':''}">${a.label}</button>`).join('')}</div><div class="sheet-group"><button class="sheet-cancel" data-modal-action="3">取消</button></div></section>`,actions,true);
  }

  async function share() {
    const text = `iOS UI · ${state.theme==='dark'?'深色':'浅色'}外观 · 透明度 ${state.transparency}% · 模糊 ${state.blur}pt`;
    try {
      if (navigator.share) { await navigator.share({ title:'iOS UI', text }); toast('已分享'); return; }
      if (navigator.clipboard?.writeText) { await navigator.clipboard.writeText(text); toast('设置摘要已复制'); return; }
    } catch (e) { if (e.name === 'AbortError') return; }
    alertBox('分享设置', escapeHTML(text), [{label:'完成',strong:true}]);
  }

  let windowTarget = 'open';
  let windowVersion = 0;
  async function minimize() {
    if (windowTarget === 'minimized') return;
    windowTarget = 'minimized';
    const version=++windowVersion;
    closeModal(true);
    window.IOSToast.dismiss();
    const rect = layoutRect();
    const right = rect.left + rect.width / 2 >= innerWidth / 2;
    orb.style.left = `${right ? innerWidth - 58 : 10}px`;
    orb.style.top = `${Math.max(12, Math.min(rect.top + 20, innerHeight - 60))}px`;
    orb.hidden = false;
    const o = orb.getBoundingClientRect();
    motion.set(orb,{scale:.8,opacity:0});
    motion.spring(orb,{scale:1,opacity:1},{response:.36,damping:.86,instant:!isAnimated()});
    win.style.pointerEvents='none';
    await motion.spring(win,{x:o.left+24-rect.left-rect.width/2,y:o.top+24-rect.top-rect.height/2,scale:.12,opacity:0,blur:0},{response:.4,damping:1,instant:!isAnimated()});
    if(version!==windowVersion)return;
    win.hidden = true;
    orb.focus();
    sendNative({type:'window',state:'minimized'});
  }

  function restore() {
    if (windowTarget === 'open') return;
    windowTarget = 'open';
    const version=++windowVersion;
    const o = orb.getBoundingClientRect();
    const wasHidden=win.hidden;
    win.hidden = false;
    setSize(win.offsetWidth, win.offsetHeight);
    const rect = layoutRect();
    orb.hidden = true;
    motion.stop(orb);
    if(wasHidden)motion.set(win,{x:o.left+24-rect.left-rect.width/2,y:o.top+24-rect.top-rect.height/2,scale:.14,opacity:0,blur:0});
    win.style.pointerEvents='';
    motion.spring(win,{x:0,y:0,scale:1,opacity:1,blur:0},{response:.46,damping:.92,instant:!isAnimated()}).then(()=>{if(version===windowVersion)win.style.pointerEvents='';});
    $('#minimize-button').focus({preventScroll:true});
    sendNative({type:'window',state:'restored'});
  }

  const actions = {
    'sample-fill':()=>toast('填充按钮'), 'sample-tint':()=>toast('着色按钮'), 'sample-gray':()=>toast('灰色按钮'), 'sample-text':()=>toast('文本按钮'),
    get:()=>{toast('操作成功');sendNative({type:'action',action:'get'});}, share, delete:deleteAlert,
    dialogs:()=>openDetail('dialogs'), icons:()=>openDetail('icons'), lists:()=>openDetail('lists'), logs:()=>openDetail('logs'),
    'alert-one':()=>alertBox('操作成功', '你的设置已更新。', [{label:'好',strong:true}]),
    'alert-two':deleteAlert,
    'alert-three':()=>alertBox('保存本次更改？','你可以保存设置，或继续编辑。',[{label:'取消'},{label:'不保存',danger:true,run:()=>toast('未保存')},{label:'保存',strong:true,run:saveManually}]),
    sheet, toast:()=>toast('操作成功'),
    about:()=>alertBox('iOS UI', '版本 1.0.0<br>参考 Qimgui iOS 演示的 HTML 实现。<br>圆角、磨砂与轻盈的动态交互。', [{label:'好',strong:true}]),
    'refresh-info':()=>alertBox('刷新间隔', '跟随当前屏幕刷新节奏。概览中的帧率和帧间隔来自网页实际采样。', [{label:'好',strong:true}]),
    reset:()=>alertBox('恢复默认设置？','外观和交互参数将恢复初始值。',[{label:'取消'},{label:'恢复',danger:true,run:()=>{state={...defaults};save();setSize(400,616,true);render();toast('已恢复默认设置');sendNative({type:'reset'});}}]),
    exit:()=>alertBox('退出程序？','确认后关闭当前面板。',[{label:'取消'},{label:'退出',danger:true,run:()=>{if(window.bridge && typeof window.bridge.callLua==='function'){try{window.bridge.callLua('iosUIClose()');}catch(_){toast('关闭失败，请使用返回键');}}else{minimize();}}}])
  };
  function openDetail(name) { subpage = name; render(true, 'push'); }

  document.addEventListener('click', event => {
    const button = event.target.closest('button');
    if (!button || button.disabled) return;
    if (button.dataset.modalAction !== undefined) {
      if(modalClosing)return;
      const action = modalActions[Number(button.dataset.modalAction)];
      closeModal(); action?.run?.(); return;
    }
    if (!modal.hidden && !modalClosing) return;
    if (button.dataset.tab) {
      if (button.dataset.tab === currentTab && !subpage) return;
      const direction=Math.sign(tabs.findIndex(t=>t.id===button.dataset.tab)-tabs.findIndex(t=>t.id===currentTab))||1;
      currentTab = button.dataset.tab; subpage = null; haptic(); render(true,'tab',direction); sendNative({type:'navigation',page:currentTab}); return;
    }
    if (button.dataset.toggle) {
      const key = button.dataset.toggle;
      state[key] = !state[key];button.setAttribute('aria-checked', String(state[key]));
      applyAppearance(); save(); haptic();addLog(`${$(`#label-${key}`)?.textContent || key}：${state[key]?'开启':'关闭'}`);
      sendNative({type:'setting',key,value:state[key]});return;
    }
    if (button.dataset.segment) {
      const key = button.dataset.segment;
      if (key === 'layout') setLayout(button.dataset.value); else state[key] = button.dataset.value;
      $$(`[data-segment="${key}"]`).forEach(b=>b.setAttribute('aria-pressed',String(b.dataset.value===state[key])));
      const segment=button.closest('.segment');
      const selected=$$('button',segment).findIndex(b=>b.dataset.value===state[key]);
      segment.style.setProperty('--segment-index',selected);
      applyAppearance(); save();haptic();sendNative({type:'setting',key,value:state[key]});return;
    }
    if (button.dataset.color) {
      state.accent = button.dataset.color;applyAppearance();save();
      $$('[data-color]').forEach(b=>b.setAttribute('aria-pressed',String(b.dataset.color===state.accent)));
      haptic();sendNative({type:'setting',key:'accent',value:state.accent});return;
    }
    if (button.dataset.step) {
      state.quantity = Math.max(0,Math.min(99,state.quantity+Number(button.dataset.step)));
      $$('[data-quantity]').forEach(e=>e.textContent=state.quantity);
      $$('[data-step="-1"]').forEach(e=>e.disabled=state.quantity===0);
      $$('[data-step="1"]').forEach(e=>e.disabled=state.quantity===99);
      save();haptic();sendNative({type:'setting',key:'quantity',value:state.quantity});return;
    }
    if (button.dataset.action) { haptic();actions[button.dataset.action]?.(); }
    if (button.dataset.iconName) toast(button.dataset.iconName);
  });

  scroller.addEventListener('scroll',()=>win.classList.toggle('scrolled',scroller.scrollTop>28),{passive:true});
  content.addEventListener('input', event => {
    const input = event.target;
    if (!input.dataset.range) return;
    const key = input.dataset.range;
    state[key] = Number(input.value);
    input.style.setProperty('--range',`${(state[key]-Number(input.min))/(Number(input.max)-Number(input.min))*100}%`);
    $$(`[data-output="${key}"]`).forEach(o=>o.textContent=state[key]+o.dataset.unit);
    if (key === 'brightness') { const bar = $('[data-brightness-progress]'); if(bar)bar.style.width=`${state[key]}%`; }
    applyAppearance();save();
  });
  content.addEventListener('change', event => { const key=event.target.dataset.range;if(key)sendNative({type:'setting',key,value:state[key]}); });
  $('#back-button').addEventListener('click',()=>{subpage=null;render(true,'pop');});
  $('#minimize-button').addEventListener('click',minimize);
  modal.addEventListener('click', event => {if(event.target===modal && modal.classList.contains('sheet-layer'))closeModal();});
  document.addEventListener('keydown', event => {
    if(event.key==='Escape') {if(!modal.hidden)closeModal();else if(subpage){subpage=null;render(true,'pop');}else if(windowTarget==='open')minimize();else restore();}
    if(event.key==='Tab' && !modal.hidden){const nodes=$$('button',modal);const first=nodes[0],last=nodes[nodes.length-1];if(event.shiftKey && document.activeElement===first){event.preventDefault();last.focus();}else if(!event.shiftKey && document.activeElement===last){event.preventDefault();first.focus();}}
  });

  function trackPointer(element, start) {
    element.addEventListener('pointerdown', event => {
      if (event.button!==0 || (event.target.closest('button') && event.target.closest('button')!==element)) return;
      const session = start(event); if(!session)return;
      element.setPointerCapture(event.pointerId);
      const move = e => {if(e.pointerId===event.pointerId)session.move(e);};
      const finish = e => {if(e.pointerId!==event.pointerId)return;element.removeEventListener('pointermove',move);element.removeEventListener('pointerup',finish);element.removeEventListener('pointercancel',finish);if(element.hasPointerCapture(e.pointerId))element.releasePointerCapture(e.pointerId);session.end?.(e);};
      element.addEventListener('pointermove',move);element.addEventListener('pointerup',finish);element.addEventListener('pointercancel',finish);
    });
  }
  $$('.drag-zone').forEach(zone=>trackPointer(zone,event=>{
    if(windowTarget!=='open' || !modal.hidden)return;
    motion.set(win,{x:0,y:0,scale:1,opacity:1,blur:0});
    const rect=layoutRect();const x=event.clientX,y=event.clientY;
    return {move:e=>{win.style.left=`${Math.max(8,Math.min(innerWidth-rect.width-8,rect.left+e.clientX-x))}px`;win.style.top=`${Math.max(8,Math.min(innerHeight-rect.height-8,rect.top+e.clientY-y))}px`;}};
  }));
  trackPointer($('#resize-handle'),event=>{
    motion.set(win,{x:0,y:0,scale:1,opacity:1,blur:0});
    const rect=layoutRect();const x=event.clientX,y=event.clientY;
    return {move:e=>setSize(Math.min(innerWidth-rect.left-12,rect.width+e.clientX-x),Math.min(innerHeight-rect.top-16,rect.height+e.clientY-y)),end:()=>sendNative({type:'window',state:'resized',width:Math.round(win.getBoundingClientRect().width)})};
  });
  let orbDragged=false;
  trackPointer(orb,event=>{
    const rect=orb.getBoundingClientRect();const x=event.clientX,y=event.clientY;orbDragged=false;
    return {move:e=>{if(Math.hypot(e.clientX-x,e.clientY-y)>4)orbDragged=true;if(orbDragged){orb.style.left=`${Math.max(8,Math.min(innerWidth-56,rect.left+e.clientX-x))}px`;orb.style.top=`${Math.max(8,Math.min(innerHeight-56,rect.top+e.clientY-y))}px`;}},end:e=>{if(orbDragged){orb.style.transition=isAnimated()?'left .25s ease':'';orb.style.left=`${e.clientX<innerWidth/2?10:innerWidth-58}px`;setTimeout(()=>orb.style.transition='',260);}}};
  });
  orb.addEventListener('click',()=>{if(!orbDragged)restore();orbDragged=false;});
  $('#resize-handle').addEventListener('keydown',e=>{if(['ArrowLeft','ArrowRight','ArrowUp','ArrowDown'].includes(e.key)){e.preventDefault();const r=win.getBoundingClientRect();setSize(r.width+(e.key==='ArrowRight'?20:e.key==='ArrowLeft'?-20:0),r.height+(e.key==='ArrowDown'?20:e.key==='ArrowUp'?-20:0));}});
  window.addEventListener('resize',()=>{const r=layoutRect();if(!win.hidden)setSize(r.width,r.height);orb.style.left=`${innerWidth-58}px`;orb.style.top=`${Math.max(8,Math.min(parseFloat(orb.style.top)||100,innerHeight-56))}px`;});

  window.IOSUI = {
    receiveNative(message) {
      if (message && message.type==='ready') addLog(`已连接${message.host || '宿主'}`);
      if (message && message.type==='toast' && typeof message.message==='string') toast(message.message);
    },
    getState:()=>({...state}),
    open:restore
  };

  function sampleFrames(time) {
    if (!document.hidden && !win.hidden) {
      if(previousFrame && time-previousFrame<250)frameTimes.push(time-previousFrame);
      if(frameTimes.length>120)frameTimes.shift();
      if(time-lastMetricsUpdate>1000 && frameTimes.length>5){const average=frameTimes.reduce((a,b)=>a+b,0)/frameTimes.length;lastMetrics={fps:String(Math.round(1000/average)),ms:average.toFixed(1)};const f=$('[data-fps]'),m=$('[data-ms]');if(f)f.textContent=lastMetrics.fps;if(m)m.textContent=lastMetrics.ms;lastMetricsUpdate=time;}
      previousFrame=time;
    }else{previousFrame=0;frameTimes=[];}
    requestAnimationFrame(sampleFrames);
  }
  addLog('界面已就绪');
  applyAppearance();
  setSize(state.layout==='tablet' && innerWidth>=544?620:400,state.layout==='tablet' && innerWidth>=544?460:616,true);
  render(false);
  requestAnimationFrame(sampleFrames);
  sendNative({type:'ready',viewport:{width:innerWidth,height:innerHeight}});
})();
