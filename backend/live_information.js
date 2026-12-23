'use strict';
// Standalone worker; no changes to payment, fleet, or booking logic.
const {createHash} = require('node:crypto');
const {XMLParser, XMLValidator} = require('fast-xml-parser');
const places = [
  ['Padang','13.71.04.1002',-0.9471,100.4172],
  ['Pariaman','13.77.01.1004',-0.626,100.119],
  ['Tiku','13.06.01.2001',-0.397,99.940],
  ['Lubuk Basung','13.06.02.2001',-0.320,100.050],
];
const env = process.env;
const minute = 60000;
const interval = (name, fallback) => Math.max(5, Math.min(1440, Number(env[name]) || fallback))*minute;
const hash = value => createHash('sha256').update(String(value)).digest('hex').slice(0,32);
const list = x => x == null ? [] : Array.isArray(x) ? x : [x];
const text = x => typeof x === 'string' ? x.trim() : '';
const number = x => typeof x === 'number' && Number.isFinite(x) ? x : null;
const date = x => {if (!x) return null; let s=String(x).replace(' ','T'); if (!/(Z|[+-]\d{2}:?\d{2})$/i.test(s)) s+='Z'; const d=new Date(s);return Number.isFinite(d.getTime())?d:null;};
const xml = new XMLParser({ignoreAttributes:true,removeNSPrefix:true,parseTagValue:false,processEntities:false});
async function request(url, asXml=false) {
  const r=await fetch(url,{signal:AbortSignal.timeout(20000),redirect:'error',headers:{Accept:asXml?'application/xml, text/xml, application/rss+xml':'application/json'}});
  if(!r.ok) throw Error('HTTP '+r.status);
  if(!asXml) return r.json();
  const body=await r.text();
  if(body.length>5000000 || /<!DOCTYPE|<!ENTITY/i.test(body) || XMLValidator.validate(body)!==true) throw Error('XML tidak valid');
  return xml.parse(body);
}
function tom(path, params={}) {
  const key=text(env.TOMTOM_API_KEY); if(!key || key==='MASUKKAN_API_KEY_ANDA') throw Error('TOMTOM_API_KEY belum diisi');
  const u=new URL('https://api.tomtom.com'+path); u.searchParams.set('key',key);
  for(const [k,v] of Object.entries(params)) u.searchParams.set(k,v); return request(u);
}
function bmkgUrl(raw, fallback) { const u=new URL(raw||fallback); if(u.protocol!=='https:' || u.hostname!=='www.bmkg.go.id') throw Error('URL BMKG tidak diizinkan'); return u; }
// Approximate monitored corridor from routing geometry, not actual bus GPS.
let routeCache=null;
async function corridor(){
  if(routeCache && Date.now()-routeCache.at<24*60*minute) return routeCache.points;
  const out=[];
  for(const direction of [places,[...places].reverse()]){
    const coords=direction.map(p=>`${p[2]},${p[3]}`).join(':');
    const d=await tom(`/routing/1/calculateRoute/${coords}/json`,{traffic:'false',travelMode:'car',routeType:'fastest',routeRepresentation:'polyline'});
    const points=d.routes?.[0]?.legs?.flatMap(l=>l.points||[]).map(p=>[p.longitude,p.latitude]);
    if(!points || points.length<2 || !points.every(p=>p.every(Number.isFinite))) throw Error('Geometri rute tidak tersedia');
    out.push(points);
  }
  routeCache={at:Date.now(),points:out};return out;
}
// Distance in km in local equirectangular projection (near equator).
function pointSegment(p,a,b){const scale=111.2;const x=(p[0]-a[0])*scale,y=(p[1]-a[1])*scale,dx=(b[0]-a[0])*scale,dy=(b[1]-a[1])*scale;const t=Math.max(0,Math.min(1,(x*dx+y*dy)/(dx*dx+dy*dy||1)));return Math.hypot(x-t*dx,y-t*dy);}
function nearRoute(geometry, routes){
  const raw=geometry?.type==='Point'?[geometry.coordinates]:geometry?.type==='LineString'?geometry.coordinates:[];
  const pts=raw.filter(p=>Array.isArray(p)&&p.length>=2&&p.slice(0,2).every(Number.isFinite));
  for(let i=0;i<pts.length;i++){
    const a=pts[i],b=pts[i+1]||a; const steps=Math.min(500,Math.max(1,Math.ceil(Math.hypot(b[0]-a[0],b[1]-a[1])*111.2/0.25)));
    for(let j=0;j<=steps;j++){const p=[a[0]+(b[0]-a[0])*j/steps,a[1]+(b[1]-a[1])*j/steps];for(const r of routes)for(let k=1;k<r.length;k++)if(pointSegment(p,r[k-1],r[k])<=0.5)return true;}
  }return false;
}
const categories={1:'Kecelakaan',2:'Kabut',3:'Kondisi jalan berbahaya',4:'Hujan',5:'Jalan licin',6:'Kemacetan',7:'Penutupan lajur',8:'Penutupan jalan',9:'Perbaikan jalan',10:'Angin kencang',11:'Banjir',14:'Kendaraan mogok'};
function announcement(id, source, category, title, message, expiresAt, extra={}){return {id,data:{source,category,title,message,isActive:true,isAutomatic:true,updatedAt:new Date(),expiresAt,...extra}};}
async function trafficIncidents(ttl){
  const routes=await corridor();
  const d=await tom('/traffic/services/5/incidentDetails',{bbox:'99.80,-1.10,100.50,-0.15',fields:'{incidents{type,geometry{type,coordinates},properties{id,iconCategory,events{description,code},startTime,endTime,from,to,length,delay}}}',language:'en-GB',timeValidityFilter:'present'});
  if(!Array.isArray(d.incidents))throw Error('Format insiden tidak valid');
  const now=Date.now(), rows=[];
  for(const i of d.incidents){const p=i.properties||{}; if(!p.id||!categories[p.iconCategory]||!nearRoute(i.geometry,routes))continue;
    const end=date(p.endTime),begin=date(p.startTime);if(end&&+end<=now||begin&&+begin>now)continue;
    const road=[text(p.from),text(p.to)].filter(Boolean).join(' – ')||'Lokasi jalan belum tersedia';
    const delay=number(p.delay);const message=road+'. Terdeteksi dekat koridor perkiraan rute, bukan konfirmasi gangguan pada bus.'+(delay!==null&&delay>=0?` Estimasi keterlambatan insiden ${Math.round(delay/60)} menit.`:'')+(!end?' Waktu berakhir belum tersedia.':'');
    rows.push(announcement('auto_tomtom_'+hash(p.id),'tomtom','jalan',categories[p.iconCategory],message,new Date(Math.min(now+ttl,end?+end:Infinity)),{startAt:begin,endAt:end,severity:[1,3,8,11].includes(p.iconCategory)?'warning':'info',location:road}));
  }return rows;
}
async function trafficFlow(ttl){return Promise.allSettled(places.map(async p=>{
  const d=await tom('/traffic/services/4/flowSegmentData/absolute/10/json',{point:`${p[2]},${p[3]}`,unit:'KMPH'});const f=d.flowSegmentData;if(!f)throw Error('Data arus tidak tersedia');
  const speed=number(f.currentSpeed),normal=number(f.freeFlowSpeed),confidence=number(f.confidence);
  const ratio=speed!==null&&speed>=0&&normal>0?speed/normal:null;
  const condition=f.roadClosure===true?'Jalan ditutup (menurut API)':ratio===null||confidence===null||confidence<0.7?'Keyakinan data terbatas':ratio>=0.8?'Lancar pada segmen':ratio>=0.5?'Padat pada segmen':'Macet pada segmen';
  return {id:p[1],data:{location:p[0],source:'tomtom',currentSpeed:speed,freeFlowSpeed:normal,confidence,condition,updatedAt:new Date(),expiresAt:new Date(Date.now()+ttl)}};
}));}
async function weather(ttl){return Promise.allSettled(places.map(async p=>{
  const u=bmkgUrl(env.BMKG_FORECAST_URL,'https://www.bmkg.go.id/publik/cuaca');u.pathname=u.pathname.replace(/\/$/,'')+'/'+p[1];
  const d=await request(u);if(!Array.isArray(d.data))throw Error('Format prakiraan tidak valid');
  const now=Date.now();const forecasts=d.data.flatMap(x=>x.cuaca||[]).flat(Infinity).map(x=>({...x,at:date(x.utc_datetime)})).filter(x=>x.at).sort((a,b)=>+a.at-+b.at);
  const current=forecasts.filter(x=>+x.at<=now).at(-1)||forecasts[0];if(!current||Math.abs(+current.at-now)>3*60*minute)throw Error('Prakiraan di luar waktu pemantauan');
  const description=text(current.weather_desc)||'Tidak diketahui';const produced=date(current.analysis_date);if(!produced||now-+produced>24*60*minute||+produced>now+5*minute)throw Error('Waktu produksi prakiraan tidak valid atau lama');
  const next=forecasts.filter(x=>+x.at>=now&&+x.at<=now+12*60*minute).map(x=>({forecastAt:x.at,description:text(x.weather_desc),temperature:number(x.t)}));
  const data={location:p[0],area:text(d.lokasi?.desa),source:'bmkg',description,temperature:number(current.t),humidity:number(current.hu),windSpeed:number(current.ws),forecastAt:current.at,producedAt:produced,upcoming:next,updatedAt:new Date(),expiresAt:new Date(now+ttl)};
  const notices=forecasts.filter(x=>+x.at>=now-3*60*minute&&+x.at<=now+12*60*minute&&[17,60,61,63,65,95,96,99,10,45].includes(Number(x.weather)));
  const alert=notices[0];const rows=alert?[announcement('auto_weather_'+p[1],'bmkg_forecast','cuaca',`Prakiraan ${text(alert.weather_desc)} di ${p[0]}`,`Prakiraan BMKG, bukan peringatan dini resmi. Waspadai perubahan cuaca selama perjalanan.`,new Date(Math.min(now+ttl,+alert.at+3*60*minute)),{location:p[0],forecastAt:alert.at,severity:'info'})]:[];
  return {id:p[1],data,rows};
}));}
async function alerts(ttl){
  const u=bmkgUrl(env.BMKG_ALERT_URL,'https://www.bmkg.go.id/alerts/nowcast/id');const d=await request(u,true);if(!d.rss?.channel)throw Error('RSS tidak valid');const rows=[];let detailFailed=false;
  for(const item of list(d.rss.channel.item)){
    if(!/sumat[er]+a barat/i.test(text(item.title)))continue;
    try{const link=new URL(text(item.link));if(link.protocol!=='https:'||link.hostname!=='www.bmkg.go.id'||!/^\/alerts\/nowcast\/id\/[A-Za-z0-9_-]+_alert\.xml$/.test(link.pathname))throw Error('URL CAP invalid');
      const cap=(await request(link,true)).alert;if(!cap)throw Error('CAP invalid');if(text(cap.status)!=='Actual'||!['Alert','Update'].includes(text(cap.msgType)))continue;
      for(const info of list(cap.info)){
        const expiry=date(info.expires),start=date(info.onset||info.effective||cap.sent);if(!expiry||+expiry<=Date.now())continue;
        const area=list(info.area).map(a=>text(a.areaDesc)).filter(Boolean).join('; ');if(!area)continue;
        const title=text(info.headline)||text(item.title)||'Peringatan dini cuaca';
        const msg=[area,text(info.description),text(info.instruction)].filter(Boolean).join('\n');
        rows.push(announcement('auto_cap_'+hash(link.pathname+area),'bmkg_alert','cuaca',title,msg.slice(0,12000),new Date(Math.min(+expiry,Date.now()+ttl)),{severity:'warning',location:area,startAt:start,endAt:expiry,sourceUrl:link.href}));
      }
    }catch{detailFailed=true;}
  }
  if(detailFailed)throw Error('Sebagian detail CAP gagal, data lama dipertahankan hingga kedaluwarsa');return rows;
}
async function saveNotices(db,source,rows){
  // Stable IDs, atomic batches, remove only expired/not returned automatic records from this source.
  const col=db.collection('announcements');const prev=await col.where('source','==',source).get();const old=new Map(prev.docs.map(d=>[d.id,d.data()]));const ids=new Set(rows.map(r=>r.id));const ops=[];
  for(const r of rows)ops.push(b=>b.set(col.doc(r.id),{...r.data,createdAt:source==='tomtom'?new Date():old.get(r.id)?.createdAt||new Date()},{merge:true}));
  for(const d of prev.docs)if(d.data().isAutomatic===true&&!ids.has(d.id))ops.push(b=>b.delete(d.ref));
  for(let i=0;i<ops.length;i+=400){const b=db.batch();ops.slice(i,i+400).forEach(fn=>fn(b));await b.commit();}
}
async function status(db,id,ok,detail){await db.collection('api_status').doc(id).set({ok,detail,checkedAt:new Date(),...(ok?{lastSuccessAt:new Date()}:{})},{merge:true});}
function start(db){
  // Remove expired cached API data even when a provider is unavailable.
  let cleaning=false;
  async function cleanup(){if(cleaning)return;cleaning=true;try{
    for(const name of ['announcements','live_traffic','live_weather']){
      const snap=await db.collection(name).where('expiresAt','<=',new Date()).limit(200).get();
      for(const doc of snap.docs){await db.runTransaction(async tx=>{const fresh=await tx.get(doc.ref);const data=fresh.data();if(!data || (name==='announcements' && data.isAutomatic!==true))return;const expires=data.expiresAt?.toDate?.();if(expires && +expires<=Date.now())tx.delete(doc.ref);});}
    }
  }catch{console.warn('[Informasi] pembersihan cache gagal');}finally{cleaning=false;}}
  void cleanup();setInterval(cleanup,10*minute);
  function schedule(id,ms,fn){let running=false;async function tick(){if(running)return;running=true;try{const detail=await fn(Math.min(ms*2+minute, 23*60*minute));await status(db,id,true,detail);console.log('[Informasi]',id,detail);}catch(e){const detail=e.name==='TimeoutError'?'Timeout API':String(e.message||'Gagal').replace(/https?:\/\/\S+/g,'[URL]').slice(0,180);console.warn('[Informasi]',id,detail);try{await status(db,id,false,detail);}catch{console.warn('[Informasi] gagal menulis status');}}finally{running=false;}}void tick();setInterval(tick,ms);}
  if(env.TRAFFIC_ENABLED==='true'){
    const ms=interval('TRAFFIC_REFRESH_MINUTES',10);
    schedule('tomtom_incidents',ms,async ttl=>{const rows=await trafficIncidents(ttl);await saveNotices(db,'tomtom',rows);return `${rows.length} insiden dekat koridor`;});
    schedule('tomtom_flow',ms,async ttl=>{const results=await trafficFlow(ttl);const good=results.filter(x=>x.status==='fulfilled');for(const x of good)await db.collection('live_traffic').doc(x.value.id).set(x.value.data);if(good.length!==places.length)throw Error(`${good.length}/4 titik berhasil`);return '4/4 titik';});
  }
  if(env.BMKG_ENABLED==='true'){
    schedule('bmkg_forecast',interval('BMKG_REFRESH_MINUTES',30),async ttl=>{const results=await weather(ttl);const good=results.filter(x=>x.status==='fulfilled');for(const x of good)await db.collection('live_weather').doc(x.value.id).set(x.value.data);if(good.length!==places.length)throw Error(`${good.length}/4 wilayah berhasil`);await saveNotices(db,'bmkg_forecast',good.flatMap(x=>x.value.rows));return '4/4 wilayah';});
    schedule('bmkg_alert',interval('BMKG_ALERT_REFRESH_MINUTES',10),async ttl=>{const rows=await alerts(ttl);await saveNotices(db,'bmkg_alert',rows);return `${rows.length} peringatan wilayah Sumatera Barat`;});
  }
}
module.exports={start,nearRoute,pointSegment};
