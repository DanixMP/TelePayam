export function createTelevision({ request, text, formatDateTime, run, setFeedback, visible }) {
  const get = id => document.getElementById('tv-' + id);
  const form = get('form');
  let state, editing, timer, dirty = false;
  let lastUpload;

  function transfer(percent) {
    get('transfer').hidden = false;
    get('transfer-bar').value = percent;
    get('transfer-text').textContent = text('tvTransfer', percent);
  }

  function button(key, handler) {
    const element = document.createElement('button');
    element.type = 'button';
    element.className = 'secondary';
    element.textContent = text(key);
    element.onclick = handler;
    return element;
  }

  function row(title, details, ...buttons) {
    const container = document.createElement('div');
    container.className = 'tv-row';
    const info = document.createElement('div');
    const name = document.createElement('strong');
    name.textContent = title;
    const detail = document.createElement('p');
    detail.className = 'detail';
    detail.textContent = details;
    info.append(name, detail);
    container.append(info, ...buttons);
    return container;
  }

  function edit(video) {
    form.reset();
    editing = video?.id;
    get('file-label').hidden = !!editing;
    form.elements.file.disabled = !!editing;
    get('cancel').hidden = !editing;
    get('form-title').dataset.i18n = editing ? 'tvEdit' : 'tvUpload';
    get('submit').dataset.i18n = editing ? 'tvUpdate' : 'tvUpload';
    for (const element of [get('form-title'), get('submit')]) {
      element.textContent = text(element.dataset.i18n);
    }
    if (video) {
      for (const field of ['title', 'description', 'category']) form.elements[field].value = video[field];
      form.elements.title.focus();
    }
  }

  function remove(item) {
    if (!confirm(text('tvConfirm'))) return;
    run(async () => {
      await request('tv/videos/' + item.id, undefined, 'DELETE');
      if (editing === item.id) edit();
      await load();
    });
  }

  function change(action) {
    action();
    dirty = true;
    render();
  }

  function render() {
    if (!state) return;
    const { videos, jobs, items, programs } = state;
    const title = id => videos.find(v => v.id === id)?.title ?? '—';
    get('limit').textContent = text('tvLimit', state.max_bytes / 1048576);
    get('jobs').replaceChildren(...jobs.map(job => {
      const status = { queued: 'tvQueued', processing: 'tvProcessing', failed: 'tvFailed' };
      const card = row(job.title, text(status[job.status]), ...(job.status === 'failed'
        ? [button('tvDelete', () => remove(job))] : []));
      if (job.status !== 'failed') {
        const bar = document.createElement('progress');
        bar.max = 100;
        bar.value = job.progress;
        bar.setAttribute('aria-label', text('tvPreparation', job.progress));
        card.firstElementChild.append(bar);
        card.firstElementChild.querySelector('.detail').textContent += ' · ' + text('tvPreparation', job.progress);
      }
      return card;
    }));
    get('videos').replaceChildren(...videos.map(video => row(
      video.title, video.category + ' · ' + Math.round(video.duration) + ' s' +
        (video.id === lastUpload ? ' · ' + text('tvReady') : ''),
      button('tvEdit', () => edit(video)),
      button('tvRotate', () => change(() => items.push(video.id))),
      button('tvDelete', () => remove(video)),
    )));
    if (!videos.length && !jobs.length) get('videos').textContent = text('tvEmpty');
    const choice = get('choice');
    const selected = choice.value;
    choice.replaceChildren(new Option(text('tvChoose'), ''),
      ...videos.map(video => new Option(video.title, video.id)));
    if (videos.some(v => v.id === selected)) choice.value = selected;
    get('items').replaceChildren(...items.map((id, index) => {
      const move = to => change(() => {
        items.splice(index, 1);
        items.splice(to, 0, id);
      });
      return row(title(id), String(index + 1),
        ...(index > 0 ? [button('tvUp', () => move(index - 1))] : []),
        ...(index + 1 < items.length ? [button('tvDown', () => move(index + 1))] : []),
        button('tvRemove', () => change(() => items.splice(index, 1))));
    }));
    get('events').replaceChildren(...programs.map((event, index) => row(
      title(event.video_id), formatDateTime(event.start_ms),
      button('tvRemove', () => change(() => programs.splice(index, 1))),
    )));
    get('save').disabled = !dirty;
  }

  async function load() {
    clearTimeout(timer);
    let result;
    try {
      result = await request('tv');
    } catch (error) {
      if (error.status !== 404) throw error;
      get('title').textContent = text('tvUnavailable');
      get('form').closest('.tv-grid').hidden = true;
      document.querySelector('.tv-programming').hidden = true;
      return;
    }
    if (!visible()) return;
    get('title').textContent = text('tabTv');
    get('form').closest('.tv-grid').hidden = false;
    document.querySelector('.tv-programming').hidden = false;
    if (dirty) {
      result.items = state.items;
      result.programs = state.programs;
    }
    state = result;
    render();
    if (state.jobs.some(job => job.status !== 'failed')) {
      timer = setTimeout(() => { if (visible()) run(load); }, 1500);
    }
  }

  form.onsubmit = event => {
    event.preventDefault();
    const data = new FormData(form);
    if (!editing && data.get('file').size > state.max_bytes) {
      setFeedback('error', 'tvSize');
      return;
    }
    run(async () => {
      if (editing) {
        await request('tv/videos/' + editing, Object.fromEntries(data), 'PATCH');
      } else {
        transfer(0);
        try {
          const result = await request('tv/uploads', data, 'POST', transfer);
          lastUpload = result.id;
        } finally {
          get('transfer').hidden = true;
        }
      }
      setFeedback('status', editing ? 'tvSaved' : 'tvAccepted');
      edit();
      await load();
    });
  };
  get('cancel').onclick = () => edit();
  get('refresh').onclick = () => run(load);
  get('schedule').onsubmit = event => {
    event.preventDefault();
    const start_ms = new Date(get('time').value).getTime();
    if (state.programs.some(p => p.start_ms === start_ms)) {
      setFeedback('error', 'tvDuplicate');
      return;
    }
    change(() => {
      state.programs.push({ video_id: get('choice').value, start_ms });
      state.programs.sort((a, b) => a.start_ms - b.start_ms);
    });
    get('time').value = '';
  };
  get('save').onclick = () => run(async () => {
    await request('tv/channels/main/programming', {
      items: state.items, programs: state.programs,
    }, 'PUT');
    dirty = false;
    setFeedback('status', 'tvSaved');
    await load();
  });

  return { render, load, reset() {
    clearTimeout(timer);
    state = undefined;
    lastUpload = undefined;
    get('transfer').hidden = true;
    dirty = false;
    edit();
    get('schedule').reset();
    for (const id of ['items', 'events', 'videos', 'jobs', 'choice']) get(id).replaceChildren();
  }};
}
