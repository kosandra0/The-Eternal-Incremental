"use strict";
const $=(s,e=document)=>e.querySelector(s),$$=(s,e=document)=>[...e.querySelectorAll(s)];

/* movement: the setting of the device counts until the visitor chooses here */
const less=matchMedia("(prefers-reduced-motion:reduce)").matches;let said=null;try{said=localStorage.getItem("movement")}catch{}
const calm=said?said==="off":less;document.documentElement.classList.toggle("calm",calm);
const choose=v=>{try{localStorage.setItem("movement",v)}catch{}location.reload()};
$$(".move").forEach(b=>{b.textContent=calm?"Turn animations on":"Turn animations off";b.onclick=()=>choose(calm?"on":"off")});
if(calm&&!said){const b=document.createElement("button");b.className="btn wake";b.textContent="Turn animations on";b.onclick=()=>choose("on");const row=$(".crest .row"),lead=$(".scene .lead");row?row.append(b):lead?lead.after(b):0}

/* petals over the meadow, sparks in the evening; whatever is out of sight rests */
const KIND={land:["#fff3e2","#f6bfcb","#ffd9a0","#d6ea9a"],air:["#fff","#f6bfcb","#fbe3a6"],dusk:[""],night:[""],grove:["#d6ea9a","#ffd9a0","#9cc95c"],pack:[""]};
const rest=new IntersectionObserver(l=>l.forEach(x=>x.target.classList.toggle("rest",!x.isIntersecting)),{rootMargin:"80px"});
for(const k in KIND)$$("."+k).forEach(s=>{const b=document.createElement("div");b.className="bits";b.ariaHidden="true";for(let i=0;i<14;i++){const p=document.createElement("i"),r=(a,z)=>a+Math.random()*(z-a),t=r(13,26);p.style.cssText=`--x:${r(-12,96).toFixed(1)}%;--s:${r(KIND[k][0]?9:4,KIND[k][0]?16:9).toFixed(1)}px;--t:${t.toFixed(1)}s;--d:${(-r(0,t)).toFixed(1)}s;--h:${Math.min(s.offsetHeight+60,1500)}px;${KIND[k][0]?`--k:${KIND[k][i%KIND[k].length]}`:""}`;b.append(p)}s.prepend(b);rest.observe(s)});

/* head */
const top_=$(".top"),nav=$(".top nav"),menu=$(".menu");
const solid=()=>top_.classList.toggle("solid",scrollY>innerHeight*.75);
addEventListener("scroll",solid,{passive:true});solid();
menu.onclick=()=>{const o=nav.classList.toggle("open");menu.setAttribute("aria-expanded",o);menu.textContent=o?"Close":"Menu";top_.classList.toggle("solid",o||scrollY>innerHeight*.75)};
nav.onclick=e=>{if(e.target.closest("a")&&nav.classList.contains("open"))menu.click()};
addEventListener("keydown",e=>{if(e.key==="Escape"&&nav.classList.contains("open")){menu.click();menu.focus()}});

/* silent films play only while they can be seen */
const see=new IntersectionObserver(l=>l.forEach(x=>{const v=x.target;if(x.isIntersecting&&!calm&&!v.dataset.off)v.play().catch(()=>{});else v.pause()}),{threshold:.15});
$$("video[data-loop]").forEach(v=>see.observe(v));
$$(".quiet").forEach(quiet=>{const v=$("video",quiet.parentElement),what=quiet.parentElement.matches(".frame")?"moving logo":"background film",draw=()=>{const p=v.paused;quiet.innerHTML=p?'<svg viewBox="0 0 10 10"><path d="M2 0l8 5-8 5z"/></svg>':'<svg viewBox="0 0 10 10"><path d="M1 0h3v10H1zM6 0h3v10H6z"/></svg>';quiet.setAttribute("aria-label",(p?"Play the ":"Pause the ")+what)};
 v.onplay=v.onpause=draw;draw();quiet.onclick=()=>{if(v.paused){delete v.dataset.off;v.play()}else{v.dataset.off=1;v.pause()}}});

/* the long film */
const film=$("#film");
if(film){$$("[data-film]").forEach(b=>b.onclick=()=>{film.showModal();const v=$("video",film);v.volume=.7;v.play().catch(()=>{})});film.onclose=()=>$("video",film).pause();film.onclick=e=>{if(e.target===film)film.close()}}

/* the road: one path through every realm, a party that walks it, a sign that counts */
const road=$(".road");
if(road){
 const svg=$("svg",road),paths=$$("path",svg),party=$(".party",road),sign=$(".wave b",road),stops=$$(".stop",road);
 let len=0,line=paths[0],table=[];
 const lay=()=>{const w=road.clientWidth,h=road.clientHeight,r=road.getBoundingClientRect().top,phone=w<768,mid=phone?parseFloat(getComputedStyle(stops[0]).paddingLeft)*.5:w/2,sway=phone?9:Math.min(w*.035,52);
  svg.setAttribute("viewBox",`0 0 ${w} ${h}`);
  let d=`M${mid} -60`,y=-60;
  stops.forEach((s,i)=>{const b=s.getBoundingClientRect(),m=b.top-r+b.height/2,x=mid+(i%2?sway:-sway);d+=` C${mid} ${(y+m)/2} ${x} ${(y+m)/2} ${x} ${m}`;const e=b.bottom-r;d+=` C${x} ${(m+e)/2} ${mid} ${(m+e)/2} ${mid} ${e}`;y=e});
  paths.forEach(p=>p.setAttribute("d",d));len=line.getTotalLength();table=[];for(let i=0;i<=400;i++){const p=line.getPointAtLength(len*i/400);table.push([p.y,len*i/400])}go()};
 const at=y=>{let a=0,b=table.length-1;while(b-a>1){const m=a+b>>1;table[m][0]<y?a=m:b=m}const[p,q]=[table[a],table[b]],k=q[0]===p[0]?0:(y-p[0])/(q[0]-p[0]);return p[1]+(q[1]-p[1])*Math.min(1,Math.max(0,k))};
 let wait=false,last=0,back=0;const crew=$$("i",party);
 const go=()=>{wait=false;const r=road.getBoundingClientRect(),y=Math.min(Math.max(innerHeight*.56-r.top,30),r.height-30),l=at(y),phone=innerWidth<768;
  if(Math.abs(l-last)>2){back=l<last?1:0;last=l}
  crew.forEach((m,i)=>{const d=Math.max(0,l-i*(phone?74:92)),p=line.getPointAtLength(d),step=calm?0:(Math.floor(d/9)+i*4)%12;m.style.transform=`translate(${p.x+(phone?0:i%2?16:-14)}px,${p.y}px)`;m.style.backgroundPosition=`${step/11*100}% ${back*100}%`;m.style.zIndex=10-i});
  sign.textContent="Wave "+Math.max(1,Math.min(200,Math.round(200*y/r.height)))};
 addEventListener("scroll",()=>{if(!wait){wait=true;requestAnimationFrame(go)}},{passive:true});
 new ResizeObserver(lay).observe(road);lay()}

/* pages of the game */
const tabs=$(".tabs");
if(tabs){const b=$$("button",tabs),img=$$(".stage img"),t=$("#shot-title"),p=$("#shot-text");
 const pick=i=>{b.forEach((x,n)=>{x.setAttribute("aria-selected",n===i);x.tabIndex=n===i?0:-1});img.forEach((x,n)=>{if(n===i){x.loading="eager"}x.classList.toggle("on",n===i);x.alt=n===i?b[i].dataset.alt:""});t.textContent=b[i].textContent;p.textContent=b[i].dataset.text};
 b.forEach((x,i)=>{x.onclick=()=>pick(i);x.onkeydown=e=>{const s={ArrowRight:1,ArrowLeft:-1}[e.key];if(s){const n=(i+s+b.length)%b.length;pick(n);b[n].focus();e.preventDefault()}}})}

/* fighters */
const row=$(".line");
if(row){const c=$(".card"),b=$$("button",row);const tell=x=>{b.forEach(y=>y.setAttribute("aria-pressed",y===x));c.innerHTML="";const h=document.createElement("h3"),p=document.createElement("p");h.textContent=x.dataset.name+", "+x.dataset.role;p.textContent=x.dataset.ability+": "+x.dataset.text;c.append(h,p)};b.forEach(x=>x.onclick=()=>tell(x));tell(b[0])}

/* expansions */
const fan=$(".fan");
if(fan){const b=$$("button",fan);const open=x=>b.forEach(y=>{const on=y===x;y.setAttribute("aria-expanded",on);let v=$("video",y);if(on&&!v&&!calm){v=document.createElement("video");v.muted=v.loop=v.playsInline=true;v.src=y.dataset.film;v.style.opacity=0;v.oncanplay=()=>v.style.opacity=1;$(".still",y).after(v);see.observe(v)}else if(v){on&&!calm?v.play().catch(()=>{}):v.pause()}});
 b.forEach(x=>x.onclick=()=>open(x));new IntersectionObserver((l,o)=>{if(l[0].isIntersecting){open(b[0]);o.disconnect()}},{threshold:.2}).observe(fan)}

/* events run in the same calendar as in the game: one a week, six days long */
const ev=$("[data-events]");
if(ev){const d=JSON.parse(ev.dataset.events),first=new Date(d.first+"T00:00:00"),day=Math.floor((new Date().setHours(0,0,0,0)-first)/864e5+.5),n=Math.floor(day/d.slot),inside=day-n*d.slot;
 const e=i=>d.list[((i%d.list.length)+d.list.length)%d.list.length],when=i=>{const x=new Date(first);x.setDate(x.getDate()+i*d.slot);return x.toLocaleDateString("en",{day:"numeric",month:"long"})};
 const run=day>=0&&inside<d.days,i=run||day<0?Math.max(0,n):n+1;
 $("#ev-when").textContent=run?`On now, for ${d.days-inside===1?"one more day":`${d.days-inside} more days`}`:`Begins on ${when(i)}`;
 $("#ev-name").textContent=e(i).name;$("#ev-text").textContent=e(i).text;$("#ev-next").textContent=`After that: ${e(i+1).name}, from ${when(i+1)}.`}

/* copy a name */
$$("[data-copy]").forEach(b=>b.onclick=async()=>{const old=b.textContent;try{await navigator.clipboard.writeText(b.dataset.copy);b.textContent="Copied"}catch{b.textContent=b.dataset.copy}setTimeout(()=>b.textContent=old,1600)});

/* try a mod */
const mock=$(".mock");
if(mock)$$(".switches input").forEach(x=>{const f=()=>{if(x.value==="name")$("b",mock).textContent=x.checked?"Uncle Moss":mock.dataset.name;else mock.classList.toggle(x.value,x.checked);if(x.value==="strong")$(".hp",mock).textContent=x.checked?"Health 4.20K":"Health 1.40K"};x.onchange=f;f()});

/* the program comes in parts, because the host limits the size of a file; the page joins and checks them */
$$("[data-dl]").forEach(b=>b.onclick=async()=>{
 const d=JSON.parse(b.dataset.dl),box=b.closest(".dl").querySelector(".load"),bar=$("i",box),say=$("p",box);box.classList.add("on");
 if(location.protocol==="file:"){say.textContent="This page was opened from a folder. The download works on the website.";return}
 b.disabled=true;const bits=[];let have=0;const mb=n=>(n/1e6).toFixed(0);
 try{for(const p of d.parts){const r=await fetch(p.url);if(!r.ok)throw 0;const s=r.body.getReader();for(;;){const{done,value}=await s.read();if(done)break;bits.push(value);have+=value.length;bar.style.width=have/d.size*100+"%";say.textContent=`${mb(have)} of ${mb(d.size)} MB`}}
  say.textContent="Checking the file…";const all=new Blob(bits,{type:"application/zip"});
  const sum=[...new Uint8Array(await crypto.subtle.digest("SHA-256",await all.arrayBuffer()))].map(x=>x.toString(16).padStart(2,"0")).join("");
  if(sum!==d.sha256){say.textContent="The file arrived damaged. Please try again.";return}
  const a=document.createElement("a");a.href=URL.createObjectURL(all);a.download=d.name;document.body.append(a);a.click();a.remove();setTimeout(()=>URL.revokeObjectURL(a.href),6e4);say.textContent="Complete and checked. Look in your downloads folder."}
 catch{say.textContent="The download stopped. Check your connection and try again."}finally{b.disabled=false}});
if(/Android|iPhone|iPad/.test(navigator.userAgent))$$(".phone").forEach(x=>x.hidden=false);

/* mods, from the same list that the game reads */
const mods=$("#mods");
if(mods)fetch("mods/index.json").then(r=>r.json()).then(d=>{if(!d.mods.length)return;mods.className="modlist";mods.innerHTML="";d.mods.forEach(m=>{const a=document.createElement("article"),h=document.createElement("h3"),p=document.createElement("p"),i=document.createElement("p"),l=document.createElement("a");h.textContent=m.name;i.className="sum";i.textContent=`Version ${m.version} by ${m.author}, ${(m.size/1e6).toFixed(1)} MB`;p.textContent=m.text;l.className="btn small";l.textContent="Download";l.href="mods/"+encodeURIComponent(m.file);l.download="";a.append(h,i,p,l);mods.append(a)})}).catch(()=>{});
