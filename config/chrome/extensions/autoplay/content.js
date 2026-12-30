const videos = document.getElementsByTagName("video");
const started = new WeakSet();

const start = (video) => {
  if (!started.has(video)) {
    started.add(video);
    video.loop = true;
    video.muted ||= video.paused;
  }
  video.play().catch(() => {});
};

const visibility = new IntersectionObserver(
  (entries) => {
    for (const { target, isIntersecting } of entries) {
      if (isIntersecting && target.controls) start(target);
      else if (!isIntersecting && started.has(target) && target.muted) target.pause();
    }
  },
  { threshold: 0.5 },
);

const watch = () => {
  for (const video of videos) visibility.observe(video);
};

watch();
new MutationObserver(watch).observe(document, { childList: true, subtree: true });
