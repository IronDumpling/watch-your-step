import fs from 'node:fs'
import path from 'node:path'
import assert from 'node:assert/strict'
const dir=process.argv[2]
const read=f=>fs.readFileSync(path.join(dir,f),'utf8')
const meta=JSON.parse(read('meta.json')),rules=JSON.parse(read('rules.json'))
const [header,...rows]=read('runs.csv').trim().split(/\r?\n/)
const keys=header.split(',')
const groups=new Map()
for(const line of rows){
 const values=line.split(',')
 assert.equal(values.length,keys.length)
 const r=Object.fromEntries(keys.map((k,i)=>[k,k==='cause'?values[i]:Number(values[i])]))
 const key=[r.skill,r.a,r.firstFlock].join('_')
 if(!groups.has(key))groups.set(key,[])
 const list=groups.get(key)
 assert.equal(r.seed,list.length+1)
 assert(Number.isFinite(r.distance)&&r.distance>=0)
 assert(['bird','flock','pile','track','truck','limit','steps','geometry'].includes(r.cause))
 list.push(r)
}
const totals=[]
const causes=['pile','track','bird','flock','truck','limit','steps','geometry']
const thresholds=[30,60,80,120,200,350,500,750,1000]
for(let scenario=0;scenario<meta.scenarios.length;scenario++){
 const [a,first]=meta.scenarios[scenario]
 for(let skill=0;skill<4;skill++){
  const key=[skill,a,first].join('_')
  const list=groups.get(key),base=groups.get([skill,...meta.scenarios[0]].join('_'))
  const sum=k=>list.reduce((s,r)=>s+r[k],0)
  const distances=list.map(r=>Math.min(1000,r.distance)).sort((x,y)=>x-y)
  const quantile=q=>{
   const pos=(distances.length-1)*q,low=Math.floor(pos)
   return distances[low]+(pos-low)*(distances[Math.ceil(pos)]-distances[low])
  }
  const tally=causes.map(c=>list.filter(r=>r.cause===c).length)
  const survival=thresholds.map(d=>list.filter(r=>r.distance>=d&&(d!==1000||r.cause==="limit")).length)
  const wins=list.reduce((n,r,i)=>n+Number(r.distance>=200)-Number(base[i].distance>=200),0)
  assert.equal(tally.reduce((s,n)=>s+n,0),list.length)
  assert.equal(survival.at(-1),tally[5])
  const items=meta.items[key]
  for(const [k,[generated,picked,used,lost,bonus]] of Object.entries(items)){
   assert.equal(picked+bonus,used+lost,key+' '+k)
   assert(picked<=generated)
  }
  const truckSeconds=list.reduce((s,r)=>s+(r.cause==='truck'?r.seconds:0),0)
  totals.push({scenario,skill,a,first,n:list.length,meters:sum('distance'),seconds:sum('seconds'),
   median:quantile(.5),p90:quantile(.9),p10:quantile(.1),damage:sum('damage'),steps:sum('steps'),
   blocked:sum('blocked'),secondary:sum('secondary'),overlap:sum('overlap'),exposure:sum('exposure'),
   actors:['dog','bike','walker','bird','flock'].map(sum),container:sum('container'),healing:sum('healing'),
   survival,tally,wins,truckSeconds,items})
  console.log(key,list.length,quantile(.5).toFixed(1),survival.slice(4),tally.join('/'))
 }
}
assert.equal(totals.length,groups.size)
fs.writeFileSync(path.join(dir,'report.json'),JSON.stringify({rules,thresholds,causes,totals,blocks:meta.blocks,policies:meta.policies},null,2))
