// Đánh dấu bài mới từ lần ghé trước. Chỉ lưu trong trình duyệt của người đọc.
(function () {
  function read(store, key) {
    try { return JSON.parse(store.getItem(key)); } catch (e) { return null; }
  }
  function write(store, key, value) {
    try { store.setItem(key, JSON.stringify(value)); } catch (e) {}
  }
  try { window.localStorage; window.sessionStorage; } catch (e) { return; }

  var seen = read(localStorage, "seenPosts");
  var base = read(sessionStorage, "basePosts") || seen;

  var current = document.querySelector("article[data-current]");
  if (current && base) {
    var url = current.dataset.current;
    if (base.indexOf(url) < 0) base.push(url);
    if (seen.indexOf(url) < 0) seen.push(url);
    write(sessionStorage, "basePosts", base);
    write(localStorage, "seenPosts", seen);
  }

  var note = document.querySelector("#new-count");
  if (!note) return;
  var cards = Array.prototype.slice.call(document.querySelectorAll("[data-post]"));
  var urls = cards.map(function (c) { return c.dataset.post; });
  if (base) {
    var fresh = cards.filter(function (c) { return base.indexOf(c.dataset.post) < 0; });
    fresh.forEach(function (c) { c.querySelector(".badge-new").hidden = false; });
    if (fresh.length) {
      note.textContent = "Có " + fresh.length + " bài mới từ lần trước bạn ghé";
      note.hidden = false;
    }
  }
  write(sessionStorage, "basePosts", base || urls);
  write(localStorage, "seenPosts", urls);
})();
