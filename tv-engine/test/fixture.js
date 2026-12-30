// In-memory catalog for isolated channel tests.
const channel = {
  id: 1, slug: 'main', title: 'Test', description: '',
  items: [], programs: [], videos: {},
};
let nextId = 1;

export const Videos = {
  insert(video) { channel.videos[video.id] = video; },
  update(id, fields) { Object.assign(channel.videos[id], fields); },
};

export const Programs = {
  forChannel: () => channel.programs,
  insert(channelId, videoId, startMs) {
    channel.programs.push({ id: nextId++, video_id: videoId, start_ms: startMs });
  },
  remove(id) { channel.programs = channel.programs.filter(p => p.id !== id); },
};

export const Channels = {
  bySlug: () => channel,
  setAnchors(id, anchors) { Object.assign(channel, anchors); },
  setItems(id, items, anchors) { Object.assign(channel, anchors, { items }); },
};
