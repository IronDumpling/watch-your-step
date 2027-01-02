// Run after maps.gd. The input is the game's actual block planner output.
// This is a stride-level approximation. See tools/README.md for limitations.
import fs from 'node:fs'
import path from 'node:path'
const dir=process.argv[2], read=f=>fs.readFileSync(path.join(dir,f))
const c=JSON.parse(read('rules.json')), data=read('roads.bin')
const clamp=(x,m)=>Math.max(-m,Math.min(m,x))
function swingTime(jump,pace,meters){
 if(jump)return c.jump_time
 const normal=c.swing/pace
 if(!c.short_on||meters>=c.short_end)return normal
 const u=Math.max(0,(meters-c.min_step)/(c.short_end-c.min_step))
 const slow=Math.max(normal,c.short_time/(1+(pace-1)*c.short_bonus))
 return slow+(normal-slow)*u*u*(3-2*u)
}
const width=d=>Math.round(d)>=c.narrow_start && (Math.round(d)-c.narrow_start)%c.narrow_gap<c.narrow_len?c.narrow_width:c.width
const edge=d=>(Math.min(width(d-.499),width(d+.499))-1)/2
const kinds=[3,4,5,6,8,9,11,12,13]
const policies=[ // hold ratio, queued seconds, idle, missed hazard, use probability
 [.9,0,.20,.18,.35],[.84,.04,.08,.07,.65],[.82,.13,.03,.018,.9],[.8,.24,0,.002,1]]
const scenarios=[[c.acceleration,c.flock_start],[c.acceleration/2,c.flock_start],[c.acceleration,c.flock_start+20]]
const csv=fs.openSync(path.join(dir,'runs.csv'),'w')
const cols='seed,skill,a,distance,seconds,cause,damage,steps,blocked,secondary,overlap,dog,bike,walker,bird,flock,frontGap,exposure,container,healing,truckAge,firstFlock'
fs.writeSync(csv,cols+'\n')
const items={},blocks=Array.from({length:5},()=>[0,0,0,0,0])
function run(seed,skill,[a,first],start,end){
 const id=skill+'_'+a+'_'+first
 const loot=items[id]??=Object.fromEntries(kinds.map(k=>[k,[0,0,0,0,0]]))
 const [hold,buffer,idle,error,use]=policies[skill]
 let state=seed*7937+skill
 function rand(){state=(Math.imul(state,1664525)+1013904223)>>>0;return state/4294967296}
 let d=0,x=.19,t=0,front=null,age=0,hp=c.lives,cap=hp,shoe=0,wear=0,saves=0,slot=0
 let vac=0,scan=0,slow=0,stop=0,damage=0,steps=0,blocked=0,secondary=0,overlap=0,cause='',exposure=0,containers=0,healing=0
 let dog=c.dog,bike=c.crossing,walker=c.walker_start,bird=c.bird,flock=first
 let targets=[],airEnd=0,air='',world=0,animals=[0,0,0,0,0],cross=[],patches=[],drops=[],ptr=start
 function mark(px,z,k=0,w=0,h=0){patches.push({px,z,k,w,h,m:w?100:c.pile_mass})}
 function at(px,z){
  for(const p of patches){
   if(!p.m||Math.abs(z-p.z)>.5)continue
   if(p.w?Math.abs(z-p.z)<=p.h/2&&Math.abs(px-p.px)<=p.w/2:(px-p.px)**2+(z-p.z)**2<=.25)return p
  }
 }
 function touch(car,px,z,loss,w,h){
  const p=at(px,z)
  if(p){
   if(car.last!==p){
    const n=Math.min(c.carry_mass-car.m,Math.ceil(p.m*c.pick_fraction))
    p.m-=n;car.m+=n;car.last=p
   }
  }else{
   car.last=null
   if(car.m>0&&Math.abs(px)<=width(z)/2){
    mark(px,z,3,w,h);patches.at(-1).m=Math.min(car.m,loss)
    car.m-=patches.at(-1).m;secondary++
   }
  }
  return p
 }
 let feet=[{m:0},{m:0}]
 function hit(reason){damage++;if(--hp<=0)cause=reason}
 function get(k,bonus=false){
  const stats=loot[k];stats[bonus?4:1]++
  if(k===3||k===11){
   if(k===3&&hp<cap){hp=Math.min(cap,hp+c.extra);healing++;stats[2]++}
   else if(k===11){cap++;containers++;stats[2]++}
   else stats[3]++
  }else if(k===4||k===8||k===9){
   if(shoe!==k)feet=[{m:0},{m:0}]
   wear=k===4?c.heels:k===8?c.boots:c.spring;saves=k===8?c.boot_hits:0;shoe=k;stats[2]++
  }else{if(slot)loot[slot][3]++;slot=k}
 }
 function actor(k,z,dir,speed,half){
  animals[k]++
  cross.push({k,z,dir,speed,half,progress:0,i:0,feet:Array.from({length:4},()=>({m:0}))})
 }
 while(!cause && d<1000 && steps<3000){
  while(ptr<end&&data.readUInt16LE(ptr)<d+17){
   let z=data.readUInt16LE(ptr),px=data[ptr+2]/60-2,k=data[ptr+3];ptr+=4
   if(k<3)mark(px,z,k)
   else{
    if(k===3&&hp===cap&&z>=c.container_unlock)k=11
    drops.push({px,z,k})

   }
  }
  for(const q of drops)if(!q.seen&&q.z<=d+3){q.seen=true;loot[q.k][0]++}
  if(slot&&rand()<use){
   loot[slot][2]++
   if(slot===6)vac=c.vac_seconds
   if(slot===13)scan=c.scan_time
   if(slot===5)slow=c.duration
   if(slot===12)stop=c.stop_seconds
   slot=0
  }
  if(d>=dog&&!cross.some(o=>!o.k))actor(0,dog+6,(rand()*2-1)*edge(dog+6),c.speed,0)
  if(d>=bike-c.bike_lead){actor(1,bike,animals[1]%2?1:-1,c.bike_speed,width(bike)/2);bike+=c.cross_gap}
  if(d>=walker-3.5){actor(2,walker,animals[2]%2?-1:1,c.walker_speed,width(walker)/2);walker+=c.walker_gap}
  if(!air&&d>=flock){
   air='flock';animals[4]++;airEnd=world+c.flock_warning+4.75
   let side=Math.sign(patches.filter(p=>Math.abs(p.z-d-1.9)<3).reduce((s,p)=>s+Math.sign(p.px),0))||Math.sign(x)||1
   for(let j=-2;j<=2;j++){
    let z=d+1.9-j*1.25
    targets.push({z,px:side*Math.min(1.2,edge(z))*(Math.abs(j)===1?.66:.92),time:world+c.flock_warning+Math.abs(j)*.47+c.fall,r:.615})
   }
  }else if(!air&&d>=bird){
   air='bird';animals[3]++;airEnd=world+c.flight+c.fall
   targets.push({z:d,px:x,time:airEnd,r:c.radius})
  }
  if(cross.length+Number(!!air)>1)overlap++
  if(vac>0)patches=patches.filter(p=>p.z<d||Math.hypot(p.px-x,p.z-d)>c.vac_range||Math.abs(p.px-x)>(p.z-d)*Math.tan(c.vac_angle*Math.PI/360))
  const pace=c.pace_span?1+(c.pace_max-1)*Math.min(1,Math.max(0,(d-c.pace_start)/c.pace_span)):1
  const charge=c.time/pace
  const jump=shoe===9
  let best=-Infinity,nx=x,z=d,ratio=hold,safe=false
  const mistake=rand()<error
  for(const r of [hold,.48,1,.08]){
   const f=r**c.ease_in/(r**c.ease_in+(1-r)**c.ease_out)
   const stride=c.min_step+(c.max_step+(jump?c.jump_bonus:shoe===4?c.stilt_bonus:0)-c.min_step)*f
   for(const angle of [0,.28,-.28,.65,-.65,1,-1]){
    let dest=d+Math.cos(angle)*stride,px=clamp(x+Math.sin(angle)*stride,edge(dest))
    const meters=Math.hypot(px-x,dest-d)
    if(meters>stride+.001)continue
    const swing=swingTime(jump,pace,meters)
    let p=jump?(at(px-.17,dest)||at(px+.17,dest)):at(px,dest)
    if(!p)safe=true
    const hidden=p&&p.k===2&&Math.floor(dest/(c.zone_length||30))%5===3&&!scan
    const risk=!!p&&!mistake&&!hidden
    let incoming=0
    if(!mistake)for(const q of targets){
     if(q.time-world<=r*charge+swing+idle-buffer&&Math.hypot((x+px)/2-q.px,(d+dest)/2-q.z)<q.r)incoming=5
    }
    let score=dest-d-incoming-Math.abs(px)*.065-(r===hold?0:.28)-(risk?6:0)
    for(const q of drops)if(Math.abs(q.z-dest)<.5&&(q.px-px)**2+(q.z-dest)**2<=.25)score+=.32
    if(score>best){best=score;nx=px;z=dest;ratio=r}
   }
  }
  // Count turns with no clean sampled foot placement before actor movement.
  if(!safe)blocked++
  if(mistake){
   nx=clamp(nx+(rand()-.5)*.48,edge(z))
  }
  if(best===-Infinity){cause='geometry';break}
  const swing=swingTime(jump,pace,Math.hypot(nx-x,z-d))
  const dt=Math.max(0,ratio*charge/(slow>0?c.clock_charge:1)-(steps?buffer:0))+idle+swing
  const wd=dt-Math.min(dt,slow)*(1-c.slow)
  t+=dt;world+=wd;steps++
  if(front===null&&d>=c.sweeper_start)front=d-c.sweeper_gap
  if(front!==null){
   let u=dt-Math.min(dt,stop)-Math.max(0,Math.min(dt,slow)-stop)*(1-c.slow),v=Math.min(c.speed_cap,c.sweeper_speed+a*age)
   let ramp=a?Math.min(u,(c.speed_cap-v)/a):0
   front+=v*u+a*ramp*(u-ramp/2);age+=u
   if(front>=d){cause='truck';break}
  }
  slow=Math.max(0,slow-dt);stop=Math.max(0,stop-dt);vac=Math.max(0,vac-dt);scan=Math.max(0,scan-dt)
  let raised=false
  for(const o of cross){
   o.progress+=wd*o.speed
   const {k,dir,half,progress}=o
   const gap=k===0?.35:k===1?.1:.44
   while(o.i*gap<=progress){
    let u=o.i*gap
    if(!k){
     o.dir=clamp(o.dir,edge(o.z-u))
     for(const j of (o.i%2?[1,2]:[0,3]))touch(o.feet[j],o.dir+(j<2?-.18:.18),o.z-u+(j%2?.28:-.28),c.paw_loss,.27,.28)
     if(u>=1.4+(o.drops||0)*c.trail){
      let pos=o.z-.54-(o.drops||0)*c.trail;o.drops=(o.drops||0)+1
      if(!at(o.dir,pos)&&!drops.some(q=>Math.hypot(q.px-o.dir,q.z-pos)<1))mark(o.dir,pos,1)
     }
    }else if(k===1){
     for(let j=0;j<2;j++){
      const px=dir*(u+.05-half-1.7+(j?.55:-.55))
      if(Math.abs(px)<=half)touch(o.feet[j],px,o.z,c.tire_loss,.1,c.smear)
     }
    }else{
     const px=dir*(u-half-.72)
     if(Math.abs(px)<=half-.12)touch(o.feet[o.i%2],px,o.z+dir*(o.i%2?.13:-.13),c.foot_loss,.27,.46)
    }
    o.i++
   }
   if(k===0){
    if(Math.hypot(o.dir-nx,o.z-progress-z)<=c.precision){raised=true;o.done=true}
    if(o.z-progress<z-4)o.done=true
    if(o.done)dog=z+c.repeat
   }else{
    if(k===1&&!o.claimed&&Math.hypot(dir*(progress-half-1.7)-nx,o.z-z)<=c.bike_radius){o.claimed=true;raised=true}
    o.done=progress>2*half+(k===1?3.4:2)
   }
  }
  cross=cross.filter(o=>!o.done)
  for(const q of targets)if(q.time<=world){
   if(!cause&&Math.hypot((nx+x)/2-q.px,(z+d)/2-q.z)<q.r)hit(air)
   mark(q.px,q.z,2)
  }
  targets=targets.filter(q=>q.time>world)
  if(air&&world>=airEnd){if(air==='flock')flock=z+c.flock_gap;bird=z+c.period;air=''}
  if(cause)break
  x=nx;d=z
  let dirty=null
  if(!raised)for(const i of (jump?[0,1]:[steps%2]))dirty=touch(feet[i],x+(jump?(i?.17:-.17):0),d,c.foot_loss,.26,.42)||dirty
  if(dirty){
   exposure++
   if(!shoe)hit(dirty.k===3?'track':'pile')
   else if(--saves<0)wear=0
  }
  if(shoe&&--wear<=0){shoe=0;feet=[{m:0},{m:0}]}
  if(raised){
   const pool=[6]
   if(d>=c.clock_unlock)pool.push(5)
   if(d>=c.scan_unlock)pool.push(13)
   if(d>=c.stop_unlock)pool.push(12)
   get(pool[Math.floor(rand()*pool.length)],true)
  }
  else if(!dirty){
   const q=drops.find(q=>(d-q.z)**2+(x-q.px)**2<=.25)
   if(q){get(q.k);q.used=true}
  }
  drops=drops.filter(q=>!q.used&&q.z>d-.51)
  patches=patches.filter(p=>p.z>d-1&&p.z>(front??-10)&&p.m)
 }
 if(slot)loot[slot][3]++
 if(!Number.isFinite(d+t+age+wear))throw Error("Invalid run "+seed)
 cause||=d>=1000?'limit':'steps'
 const arr=[seed,skill,a,d.toFixed(4),t.toFixed(4),cause,damage,steps,blocked,secondary,overlap,...animals,front===null?'':Math.max(0,d-front).toFixed(3),exposure,containers,healing,age.toFixed(3),first]
 fs.writeSync(csv,arr.join(',')+'\n')
}
let pos=0
for(let seed=1;pos<data.length;seed++){
 let n=data.readUInt32LE(pos);pos+=4
 for(let j=pos;j<pos+n;j+=4){
  let z=data.readUInt16LE(j),k=data[j+3],b=blocks[Math.min(4,Math.floor(z/30))]
  b[k<3?0:1]++;if(k===2)b[2]++;if(width(z)<4&&k<3)b[3]++;if(k===11)b[4]++
 }
 for(let skill=0;skill<4;skill++)for(const a of scenarios)run(seed,skill,a,pos,pos+n)
 pos+=n
 if(seed%1000===0)console.log(seed)
}
fs.closeSync(csv)
fs.writeFileSync(path.join(dir,'meta.json'),JSON.stringify({items,blocks,policies,scenarios},null,2))
