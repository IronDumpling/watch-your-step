import fs from 'node:fs'
// Offline sensitivity analysis for fork.05 only. See docs/economy-review.md.
import path from 'node:path'
const folder=process.argv[2]
if(!folder) throw Error('Pass the data folder printed by economy_sample.gd')
const [c,...roads]=fs.readFileSync(path.join(folder,'economy-routes.jsonl'),"utf8").trim().split(/\r?\n/).map(x=>JSON.parse(x))
const names=['狗狗','行人','自行车','汽车','飞鸟','迁徙鸟']
const profiles=[ // strike, bump, grab, use/m, error per pile, save, step, gap, fork, shoe pickup
[.025,.042,.72,.095,.022,.54,.87,.24,.25,.70],
[.21,.084,.78,.125,.021,.64,.99,.17,.55,.77],
[.50,.112,.72,.135,.026,.62,1.01,.16,.64,.72],
[.43,.046,.91,.19,.010,.87,1.10,.09,.91,.88]]
const A=[1,.92,.68,.58,.35,.19],B=[.85,1,1.1,1.16,.30,.14],coins=[1,1,2,3,3,3],weights=[[60,25,15,0],[20,50,30,0],[45,15,10,30],[10,30,10,50],[10,25,55,10],[10,25,55,10]]
const flows=[407,819,2026].flatMap(seed=>fs.readFileSync(path.join(folder,'economy-'+seed+'.jsonl'),'utf8').trim().split(/\r?\n/).map(x=>JSON.parse(x)))
if(flows.length!==9||roads.length!==1000)throw Error("input")
function group(){return Object.fromEntries("m t dyn crowded peak peakN firstHit firstN pile roadN road active passive cash tools use waste shoe shoeLost cap heal hurt fail saved roll lost delay fork go touch dead chase censored late clock emp vac scan offerH offerS offerT roadT collisionT sS sH sT bT until100 until300 until500 hEnd capEnd".split(" ").map(k=>[k,0]))}
function sim(id,opt={}){
 const all=group(),seg=Array.from({length:10},group),obj=names.map(()=>Array(10).fill(0)),ds=[],ss=[],runs=[]
 for(let seed=0;seed<1000;seed++){
 let p=[...profiles[id]]; if(opt.attack!==undefined)p[0]=opt.attack
 let events=flows[(seed%3)*3+((seed/3|0)%3)],at=Array.from({length:1000},()=>[]),fork=new Set()
 for(let [d,n] of events){if(n=='fork'){fork.add(d);continue}if(d>=1000)continue;at[Math.floor(d)].push(names.indexOf(n))}
 let road=Array.from({length:1000},()=>[]),visible=new Map()
 for(let [d,k,scan] of roads[seed])if(!fork.has(d)||k<3)road[d].push([k,scan])
 const initialMeters=all.m;let first=true,hist=[],peak=0,blockedUntil=0;let hp=1,cap=1,held=0,shoe=0,wear=0,shield=0,lastH=-1000,lastS=-1000,lastT=-1000,remaining={},front=5,age=0,t=0,d=0,z,delay=0,alive=true,steps=0
 // Keying by distance and channel keeps paired trials aligned after a branch changes.
 function u(k,i=0){let x=Math.imul(seed+1,1597334677)^Math.imul(d+1,3812015801)^Math.imul(k,2246822519)^Math.imul(i+1,3266489917);x=Math.imul(x^(x>>>16),0x7feb352d);x=Math.imul(x^(x>>>15),0x846ca68b);return ((x^(x>>>16))>>>0)/4294967296}
 function add(k,v=1){all[k]+=v;z[k]+=v}
 function grant(k,src,ix=0){
 if(k===3||k===11){lastH=d;if(k===11){cap++;add('cap')}else if(hp<cap){hp++;add('heal')} if(src===1)add('sH')}
 else if([4,8,9].includes(k)){if(shoe)add('shoeLost');shoe=k;wear=k===4?15:k===8?25:10;shield=k===8?2:0;lastS=d;add('shoe');if(src===1)add('sS')}
 else {if(held)add('waste');held=k;add('tools');if(src)lastT=d;add(src?'collisionT':'roadT');if(src)add(src==1?'sT':'bT')}
 }
 function hit(body=false){if(!body&&shoe){if(shield>0)shield--;else shoe=0;return}if(first){add("firstHit",d);add("firstN");first=false}hp--;add('hurt');if(hp===0){alive=false;add('dead')}}
 function spawn(j){if(j>=1000)return;for(let [k,scan] of road[j]){if(k<3)continue
 let h=k===3||k===11,s=[4,8,9].includes(k)
 if(j!==15&&j!==30&&j!==52&&(h?j-lastH<30:s?j-lastS<25:!scan&&j-lastT<25))continue
 if(![15,30,52].includes(j)&&!scan&&u(71,j)<(opt.loot||0)*(opt.full?1:Math.min(1,Math.max(0,(120-j)/60))))continue;visible.set(j,k===3&&hp===cap?11:k)}}
 for(let j=0;j<17;j++)spawn(j)
 for(;d<1000&&alive;d++){
 z=seg[Math.floor(d/100)];add('m');spawn(d+17)
 if([99,299,499].includes(d))add('until'+(d+1))
 let before=t,pause=0,slowLoss=0,pressure=0
 let approaching=fork.has(d+3),attempt=approaching&&held===6&&u(2)<p[8]
 if(held&&(attempt||u(3)<p[3])&&!(held===6&&!attempt&&[4,5,6,7].some(x=>fork.has(d+x))&&u(4)<p[8])){
 remaining[held]=t+({6:5,5:6,12:3,13:12}[held]);add('use');add(({6:'vac',5:'clock',12:'emp',13:'scan'})[held]);held=0}
 if(approaching){add('fork');if(attempt){add('go');pause+=.45;visible.set(d+3,11)}}
 let vac=remaining[6]>t,slow=remaining[5]>t,scan=remaining[13]>t
 let pace=1+.9*Math.min(1,Math.max(0,d-100)/600),len=p[6]+(shoe===4?.44:shoe===9?.55:0),max=1.4+(shoe===4?.7:shoe===9?.9:0),r=(len-.45)/(max-.45)
 let charge=.85/(1+Math.sqrt((1-r)/r))/pace/(slow?.7:1)
 let sec=(charge+(shoe===9?.48:.28/pace)+p[7])/len
 if((steps+=1/len)>=1){steps-=1;if(shoe&&--wear<=0)shoe=0}
 for(let [k] of road[d])if(k<3){
 add('pile');if(!vac){pressure+=.021;sec+=.075;if(u(5)<p[4]*(slow?.5:scan?.66:1))hit()}}
 if(!alive)break
 if(visible.has(d)){
 let k=visible.get(d),forkPrize=fork.has(d),h=[3,11].includes(k),s=[4,8,9].includes(k)
 add('roadN');add(h?'offerH':s?'offerS':'offerT')
 if(forkPrize||u(6)<(h?Math.min(.99,p[2]+.1):s?p[9]:p[2])){grant(k,0);add('road');if(forkPrize)add('touch')}}

 let attenuation=opt.full?1:Math.min(1,Math.max(0,(120-d)/60))
 let ev=at[d].filter((n,i)=>{let safe=n===5&&at[d].filter(x=>x===5).length===6
 return safe||(!(opt.rest&&d<blockedUntil)&&u(70,n===5?100:i)>=(opt.thin||0)*attenuation)})
 let dyn=ev.filter(n=>n!==5).length+Number(ev.includes(5))
 add("dyn",dyn);hist.push(dyn);if(hist.length>5)hist.shift()
 let window=hist.reduce((a,b)=>a+b,0);peak=Math.max(peak,window);if(window>=2)add("crowded")
 for(let [i,n] of at[d].entries()){
 if(n<0)throw Error('target')
 if(n!==5&&((opt.rest&&d<blockedUntil)||u(70,i)<(opt.thin||0)*attenuation)||n===5&&!ev.includes(5))continue
 let a=obj[n];a[0]++
 if(n>=4&&shoe!==4&&shoe!==9)continue
 let strike=u(10,i)<p[0]*A[n],bump=!strike&&u(11,i)<p[1]*B[n]*(slow?.55:scan?.78:1)
 if(!strike&&!bump)continue
 a[strike?1:2]++;add(strike?'active':'passive')
 if(strike){add('cash',coins[n]);a[3]+=coins[n]}
 let f=(strike?.6:1)*(slow?.5:n===3&&remaining[12]>t?.25:1)
 pause+=f*[.035,.11,.22,.52,.065,.065][n];pressure+=f*[.055,.24,.3,.43,.11,.11][n]
 if(d<25||(!strike&&u(12,i)>=(opt.bump??1))||(strike&&held&&u(22,i)>=(opt.busy??1)))continue
 let v=u(13,i),k=0
 if(strike&&v<.05&&d>=52&&d-lastH>=30)k=hp===cap||u(14,i)<.2?11:3
 if(strike&&v>=.05&&v<.15&&d>=35&&d-lastS>=25){let sh=d>=70?[8,4,9]:d>=45?[8,4]:[8];k=sh[Math.floor(u(15,i)*sh.length)]}
 if(!k){let w=(opt.pool&&n===0?[70,20,10,0]:opt.pool&&n===1?[30,45,25,0]:weights[n]).map((x,j)=>!strike&&[1,3].includes(j)||j===3&&d<120?0:x),draw=u(16,i)*w.reduce((x,y)=>x+y);k=[6,5,13,12][w.findIndex(x=>(draw-=x)<0)]}
 grant(k,strike?1:2);if([6,5,13,12].includes(k))a[4+[6,5,13,12].indexOf(k)]++
 if([4,8,9].includes(k))a[8]++;if([3,11].includes(k))a[9]++
 }
 if(!opt.stable&&u(17)<(pressure+.009)*(shoe===4?1.25:shoe===8?.8:1)){add('roll')
 if(u(18)<p[5]){pause+=.46;add('saved')}else{add('fail');blockedUntil=d+3;pause+=2.08;slowLoss=.23;if(u(19)<.15&&!vac)hit(true)}}
 add('delay',pause);sec+=pause;t+=sec;add('t',sec)
 if(alive&&d>=10){
 let emp=Math.max(0,Math.min(sec,(remaining[12]||0)-before)),clock=Math.max(0,Math.min(sec,(remaining[5]||0)-before-emp))
 let dt=Math.max(0,sec-emp-clock*.75-slowLoss),end=age+dt
 function pos(x){let y=Math.min(x,450);return .7*y+.002*y*y+2.5*(x-y)}
 front+=pos(end)-pos(age);age=end;if(front>=d+1){add('chase');alive=false}}
 }
 add("peak",peak);add("peakN");let meters=all.m-initialMeters
 if(alive)add('censored')
 add('hEnd',hp);add('capEnd',cap);if(held)add('lost')
 ds.push(meters);runs.push([meters,hp,cap])
 }
 let sorted=ds.slice().sort((a,b)=>a-b)
 return {all,seg,obj,ds,runs,p10:sorted[99],p50:(sorted[499]+sorted[500])/2,p90:sorted[899]}
}
const cases=[{}, {bump:.75},{thin:.30},{thin:.30,loot:.2},{attack:.025},{attack:.50},{stable:true},{stable:true,thin:.30,loot:.20},{thin:.2,loot:.2,full:true,rest:true},{loot:.20},{busy:.75},{thin:.30,loot:.20,bump:.75},{thin:.30,loot:.20,busy:.75},{rest:true},{thin:.30,busy:.75},{thin:.30,pool:true},{pool:true},{thin:.30,bump:.75}]
const results=cases.map(o=>profiles.map((_,i)=>sim(i,o)))
for(let group of results)console.log(group.map(({all:x,p50})=>[x.m/1000,p50,x.chase,x.censored,...[x.cash/x.m*100,x.waste/x.tools,x.tools/x.m*100,x.fail/x.m*100].map(x=>+x.toFixed(2))]))
for(const group of results)for(const {all:a,ds} of group){
 if(a.dead+a.censored+a.chase!==ds.length||a.tools!==a.use+a.waste+a.lost||a.m!==ds.reduce((x,y)=>x+y,0))throw Error('Invalid totals')
}
fs.writeFileSync(path.join(folder,'economy-results.json'),JSON.stringify({profiles,A,B,names,coins,weights,cases,results,counts:flows.map(f=>names.map(n=>f.filter(x=>x[1]==n).length))}))
