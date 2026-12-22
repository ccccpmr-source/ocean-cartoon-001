// 離線可用。頁面與動畫：先網路（拿得到更新）、失敗用快取；圖示：快取優先。忽略 ?v=。
const PREFIX='ocean-ios-',CACHE=PREFIX+'1';
const FILES=['index.html','ocean.html','manifest.webmanifest','icon-180.png','icon-512.png'];
const keyOf=url=>{const u=new URL(url);return u.origin+u.pathname.replace(/\/$/,'/index.html')};

self.addEventListener('install',e=>e.waitUntil(caches.open(CACHE)
  .then(c=>c.addAll(FILES.map(f=>new Request(f,{cache:'reload'})))).then(()=>self.skipWaiting())));

self.addEventListener('activate',e=>e.waitUntil(caches.keys()
  .then(ks=>Promise.all(ks.filter(k=>k.startsWith(PREFIX)&&k!==CACHE).map(k=>caches.delete(k))))
  .then(()=>self.clients.claim())));

self.addEventListener('fetch',e=>{
  const req=e.request,key=keyOf(req.url);
  if(req.method!=='GET'||!FILES.some(f=>key===new URL(f,self.registration.scope).href))return;
  e.respondWith((async()=>{
    const c=await caches.open(CACHE),hit=await c.match(key);
    if(/\.png$/.test(key)&&hit)return hit;
    try{
      const res=await fetch(req.url,{cache:'no-cache'});
      if(res.ok){e.waitUntil(c.put(key,res.clone()));return res}
      return hit||res;
    }catch(err){
      if(hit)return hit;
      throw err;
    }
  })());
});
