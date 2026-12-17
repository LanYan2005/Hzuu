/* Small, interruptible spring animator. Values are tuned approximations. */
(function (global) {
  'use strict';

  var defaults = { x: 0, y: 0, scale: 1, scaleX: 1, scaleY: 1, opacity: 1, blur: 0 };
  var keys = Object.keys(defaults);
  var transforms = ['x', 'y', 'scale', 'scaleX', 'scaleY'];
  var records = new WeakMap();
  var active = new Set();
  var frame = 0;
  var lastTime = null;
  var disposed = false;
  var document = global.document;
  var preference = global.matchMedia ? global.matchMedia('(prefers-reduced-motion: reduce)') : null;

  function copy(value) { return Object.assign({}, value); }
  function finite(value) { return typeof value === 'number' && Number.isFinite(value); }
  function clamp(value, min, max) { return Math.max(min, Math.min(max, value)); }

  function accepted(values) {
    var output = {};
    keys.forEach(function (key) {
      if (values && finite(values[key])) {
        output[key] = key === 'opacity' ? clamp(values[key], 0, 1) :
          key === 'blur' ? Math.max(0, values[key]) : values[key];
      }
    });
    return output;
  }

  function create(element, from) {
    if (!element || !element.style) throw new TypeError('IOSMotion requires an element with a style property.');
    var record = records.get(element);
    if (record) return record;
    var initial = accepted(from);
    record = {
      element: element,
      state: Object.assign(copy(defaults), initial),
      target: Object.assign(copy(defaults), initial),
      velocity: { x: 0, y: 0, scale: 0, scaleX: 0, scaleY: 0, opacity: 0, blur: 0 },
      owned: new Set(),
      original: {},
      oldWillChange: null,
      run: null
    };
    records.set(element, record);
    own(record, initial);
    return record;
  }

  function own(record, values) {
    function property(name) {
      if (record.owned.has(name)) return;
      record.original[name] = record.element.style[name];
      record.owned.add(name);
    }
    Object.keys(values).forEach(function (key) {
      if (transforms.indexOf(key) !== -1) property('transform');
      if (key === 'opacity') property('opacity');
      if (key === 'blur') property('filter');
    });
  }

  function paint(record) {
    var state = record.state;
    var style = record.element.style;
    if (record.owned.has('transform')) {
      var sx = state.scale * state.scaleX;
      var sy = state.scale * state.scaleY;
      style.transform = state.x === 0 && state.y === 0 && sx === 1 && sy === 1 ? 'none' :
        'translate3d(' + state.x + 'px,' + state.y + 'px,0) scale(' + sx + ',' + sy + ')';
    }
    if (record.owned.has('opacity')) style.opacity = String(clamp(state.opacity, 0, 1));
    if (record.owned.has('filter')) style.filter = state.blur <= 0 ? 'none' : 'blur(' + state.blur + 'px)';
  }

  function promote(record) {
    if (record.oldWillChange === null) record.oldWillChange = record.element.style.willChange || '';
    var properties = record.oldWillChange.split(',').map(function (entry) { return entry.trim(); })
      .filter(function (entry) { return entry && entry !== 'auto'; });
    record.owned.forEach(function (property) {
      if (properties.indexOf(property) === -1) properties.push(property);
    });
    record.element.style.willChange = properties.join(', ');
  }

  function unpromote(record) {
    if (record.oldWillChange !== null) {
      record.element.style.willChange = record.oldWillChange;
      record.oldWillChange = null;
    }
  }

  function cancelFrameIfIdle() {
    if (active.size) return;
    if (frame) global.cancelAnimationFrame(frame);
    frame = 0;
    lastTime = null;
  }

  function settle(record, completed, resetVelocity) {
    var run = record.run;
    record.run = null;
    active.delete(record);
    if (resetVelocity) keys.forEach(function (key) { record.velocity[key] = 0; });
    unpromote(record);
    if (run) run.resolve(completed);
    cancelFrameIfIdle();
  }

  function notify(record, run) {
    if (!run.onUpdate) return true;
    try {
      run.onUpdate(copy(record.state));
      return true;
    } catch (error) {
      if (record.run === run) settle(record, false, true);
      if (global.console && global.console.error) global.console.error('IOSMotion onUpdate failed:', error);
      return false;
    }
  }

  function finishRecord(record) {
    var run = record.run;
    if (!run) return;
    record.state = copy(record.target);
    keys.forEach(function (key) { record.velocity[key] = 0; });
    paint(record);
    if (notify(record, run) && record.run === run) settle(record, true, true);
  }

  // Exact solution of x'' + 2*zeta*omega*x' + omega^2*x = 0.
  // Independent of refresh rate; no Euler substeps or layout measurements.
  function step(record, run, dt) {
    var omega = run.omega;
    var damping = run.damping;
    var settled = true;
    keys.forEach(function (key) {
      var offset = record.state[key] - record.target[key];
      var velocity = record.velocity[key];
      var position;
      var speed;
      if (offset === 0 && velocity === 0) return;
      if (damping < 0.9999) {
        var alpha = damping * omega;
        var frequency = omega * Math.sqrt(1 - damping * damping);
        var decay = Math.exp(-alpha * dt);
        var cos = Math.cos(frequency * dt);
        var sin = Math.sin(frequency * dt);
        var coefficient = (velocity + alpha * offset) / frequency;
        position = decay * (offset * cos + coefficient * sin);
        speed = decay * (velocity * cos - (alpha * coefficient + frequency * offset) * sin);
      } else if (damping <= 1.0001) {
        var criticalDecay = Math.exp(-omega * dt);
        var criticalCoefficient = velocity + omega * offset;
        position = criticalDecay * (offset + criticalCoefficient * dt);
        speed = criticalDecay * (velocity - omega * criticalCoefficient * dt);
      } else {
        var root = Math.sqrt(damping * damping - 1);
        var root1 = -omega * (damping - root);
        var root2 = -omega * (damping + root);
        var coefficient1 = (velocity - root2 * offset) / (root1 - root2);
        var coefficient2 = offset - coefficient1;
        var term1 = coefficient1 * Math.exp(root1 * dt);
        var term2 = coefficient2 * Math.exp(root2 * dt);
        position = term1 + term2;
        speed = root1 * term1 + root2 * term2;
      }
      record.state[key] = record.target[key] + position;
      record.velocity[key] = speed;
      var pixels = key === 'x' || key === 'y' || key === 'blur';
      if (Math.abs(position) > (pixels ? 0.025 : 0.0005) || Math.abs(speed) > (pixels ? 0.08 : 0.002)) {
        settled = false;
      }
    });
    return settled;
  }

  function tick(time) {
    frame = 0;
    var dt = lastTime === null ? 0 : Math.max(0, (time - lastTime) / 1000);
    lastTime = time;
    Array.from(active).forEach(function (record) {
      var run = record.run;
      if (!run) return;
      run.elapsed += dt;
      if (dt > 0.5 || run.elapsed > run.limit || shouldReduce()) {
        finishRecord(record);
        return;
      }
      var done = step(record, run, dt);
      if (done) {
        finishRecord(record);
      } else {
        paint(record);
        notify(record, run);
      }
    });
    if (active.size) requestFrame();
    else lastTime = null;
  }

  function requestFrame() {
    if (!frame && !disposed && active.size) frame = global.requestAnimationFrame(tick);
  }

  function shouldReduce() {
    return Boolean((preference && preference.matches) || (document && document.hidden));
  }

  function spring(element, target, options) {
    if (disposed) return Promise.resolve(false);
    options = options || {};
    var record = create(element, options.from);
    var values = accepted(target);
    var previous = record.run;
    if (previous) {
      // Replacing a destination preserves both the position and velocity.
      // The old completion is canceled before the new run takes ownership.
      previous.resolve(false);
    }
    record.target = Object.assign(copy(previous ? record.target : record.state), values);
    own(record, values);
    if (options.initialVelocity) {
      keys.forEach(function (key) {
        if (finite(options.initialVelocity[key])) record.velocity[key] = options.initialVelocity[key];
      });
    }
    var response = finite(options.response) ? clamp(options.response, 0.02, 10) : 0.4;
    var damping = finite(options.damping) ? clamp(options.damping, 0.01, 10) : 0.86;
    var promise = new Promise(function (resolve) {
      record.run = {
        resolve: resolve,
        omega: 2 * Math.PI / response,
        damping: damping,
        elapsed: 0,
        limit: Math.min(30, Math.max(3, response * 15 / Math.min(damping, 1))),
        onUpdate: typeof options.onUpdate === 'function' ? options.onUpdate : null
      };
    });
    if (options.instant || shouldReduce()) {
      finishRecord(record);
    } else {
      active.add(record);
      promote(record);
      paint(record);
      requestFrame();
    }
    return promise;
  }

  function snapshot(element) {
    var record = records.get(element);
    return copy(record ? record.state : defaults);
  }

  function stop(element) {
    var record = records.get(element);
    if (record) {
      settle(record, false, true);
      record.target = copy(record.state);
    }
    return snapshot(element);
  }

  function set(element, values) {
    if (disposed) return snapshot(element);
    var record = create(element);
    settle(record, false, true);
    var next = accepted(values);
    record.state = Object.assign(copy(record.state), next);
    record.target = copy(record.state);
    own(record, next);
    paint(record);
    return snapshot(element);
  }

  function finish(element) {
    var record = records.get(element);
    if (record) finishRecord(record);
    return snapshot(element);
  }

  function remove(element, options) {
    var record = records.get(element);
    if (!record) return;
    settle(record, false, true);
    // Default removal leaves the current appearance; restoreStyles is opt-in.
    if (options && options.restoreStyles) {
      record.owned.forEach(function (property) { record.element.style[property] = record.original[property]; });
    }
    records.delete(element);
  }

  function preferenceChanged() {
    if (shouldReduce()) Array.from(active).forEach(finishRecord);
  }

  function destroy() {
    if (disposed) return;
    disposed = true;
    Array.from(active).forEach(function (record) { settle(record, false, true); });
    if (frame) global.cancelAnimationFrame(frame);
    frame = 0;
    lastTime = null;
    records = new WeakMap();
    if (document) document.removeEventListener('visibilitychange', preferenceChanged);
    if (preference) {
      if (preference.removeEventListener) preference.removeEventListener('change', preferenceChanged);
      else if (preference.removeListener) preference.removeListener(preferenceChanged);
    }
  }

  if (document) document.addEventListener('visibilitychange', preferenceChanged);
  if (preference) {
    if (preference.addEventListener) preference.addEventListener('change', preferenceChanged);
    else if (preference.addListener) preference.addListener(preferenceChanged);
  }

  global.IOSMotion = Object.freeze({
    spring: spring,
    snapshot: snapshot,
    set: set,
    stop: stop,
    cancel: stop,
    finish: finish,
    remove: remove,
    destroy: destroy
  });
})(window);
