import fs from 'node:fs/promises'
import {Workbook,SpreadsheetFile,FileBlob} from '@oai/artifact-tool'
import assert from 'node:assert/strict'
const [dir,out]=process.argv.slice(2)
const {rules:c,thresholds,totals,blocks,policies}=JSON.parse(await fs.readFile(dir+'/report.json','utf8'))
const wb=Workbook.create({defaultFont:"Helvetica Neue"})
const names=['总览','参数','步幅效率','追赶曲线','道路生成','存活曲线','动态风险','道具收益','生命与复活','试玩校准','模拟设置','分组结果']
const sheets=names.map(n=>wb.worksheets.add(n))
const skill=['新手','普通','熟练','极限'],caseName=['默认','加速减半','鸟群延后']
const label=r=>caseName[r.scenario]+' / '+skill[r.skill]
const navy='#14354B',mint='#087A72',amber='#FFF1BF',light='#DCF4F0',gray='#526677'
const L=i=>String.fromCharCode(65+i)
let s,last
const cell=(a)=>s.getRange(a)
function row(y,arr){
 for(let i=0;i<arr.length;i++){
  let v=arr[i];if(v===null)continue
  const r=cell(L(i+1)+y)
  if(typeof v==='string'&&v.startsWith('='))r.formulas=[[v]]
  else r.values=[[v]]
 }
}
function page(i,title,widths,h=24){
 s=sheets[i];s.showGridLines=false;s.tabColor=i===0?navy:i===1?'#D99223':mint
 last=L(widths.length)
 const body=cell('A1:'+last+h)
 body.format.font={name:'Helvetica Neue',size:10,color:navy}
 body.format.rowHeight=20
 body.format.verticalAlignment='center'
 cell('A1').format.columnWidth=2
 widths.forEach((w,j)=>cell(L(j+1)+'1').format.columnWidth=w)
 cell('B2:'+last+'2').format.borders={bottom:{style:'thin',color:'#87B9C1'}}
 cell('B2').format.font={name:'Helvetica Neue',size:14,bold:true,color:navy}
 cell('B2').format.rowHeight=29
 row(2,[title]);row(3,[s.name]);cell('B3').format.font.color=mint
 if(i===9)s.freezePanes.freezeRows(11)
 else if(i!==0&&h>26)s.freezePanes.freezeRows(6)
}
function band(y,t){
 cell('A'+y).values=[['x']];cell('A'+y).format.font.color='#BFCFD5'
 const r=cell('B'+y+':'+last+y)
 r.format.fill=light;r.format.font.bold=true
 row(y,[t])
}
function head(y,arr){
 row(y,arr)
 const r=cell('B'+y+':'+L(arr.length)+y)
 r.format.fill=navy;r.format.font.color='#FFFFFF';r.format.font.bold=true
 r.format.horizontalAlignment='center';r.format.wrapText=true;r.format.rowHeight=32
}
function note(y,t){
 row(y,[t]);cell('B'+y).format.font.color=gray;cell('B'+y).format.font.italic=true
}
function fmt(r,mask='0.00'){
 cell(r).setNumberFormat(mask);cell(r).format.horizontalAlignment='right'
}
const pct='0.00%',int='#,##0'
const refs=(name,cols,y)=>cols.split('').map(col=>"='"+name+"'!"+col+y)
page(1,'游戏默认值与试算输入',[29,17,17,15,15,20,25],32)
band(5,'规则来源为 tuning.gd。试算仅改变解析公式，随机模拟结果保留运行时配置。')
head(6,['项目','代码默认值','试算值','下界','上界','有效值','规则键'])
const params=[
 ['初速（米/秒）','sweeper_speed',.05,4],['加速度（米/秒²）','acceleration',0,.1],['限速（米/秒）','speed_cap',.1,5],
 ['追赶初距（米）','sweeper_gap',.5,20],['最小步幅（米）','min_step',.2,.7],['最大步幅（米）','max_step',.8,2],
 ['蓄满（秒）','time',.25,3],['迈步（秒）','swing',.1,.6],['前段指数','ease_in',1,5],['后段指数','ease_out',1,5],
 ['弹跳增量（米）','jump_bonus',.1,1.5],['滞空（秒）','jump_time',.2,.85],['初始生命','lives',1,9],['绝对上限','max_lives',1,9],
 ['生命类概率','heart_chance',0,.5],['容器权重','container_share',0,1],['每次恢复','extra',1,5],['手动停顿假设（秒）','manual_pause',0,4],
 ['满蓄延迟（秒）','delay',0,.6],['闹钟环境倍率','slow',.1,.9],['闹钟蓄力倍率','clock_charge',.3,1]]
params.forEach(([t,k,lo,hi],i)=>{
 const y=i+7
 row(y,[t,k==="manual_pause"?0:c[k],null,lo,hi,`=IF(OR(COUNT(C${y})=0,C${y}<E${y},C${y}>F${y},AND(D${y}<>"",OR(COUNT(D${y})=0,D${y}<E${y},D${y}>F${y}))),"检查",IF(D${y}="",C${y},D${y}))`,k])
 cell('D'+y).dataValidation={rule:{type:[19,20,23].includes(y)?'whole':'decimal',operator:'between',formula1:lo,formula2:hi}}
})
fmt('C7:G27','0.000');cell('D7:D27').format.fill=amber
row(29,['输入检查','=IF(COUNT(G7:G27)=21,"可试算","检查输入")'])
note(30,'留空沿用默认值。限速低于初速时按初速运行，初始生命不超过绝对上限。')
const v=n=>"'参数'!$G$"+n
const live=f=>'=IF(\'参数\'!$C$29="可试算",'+f+',"n.a.")'
page(2,'直行速度随蓄力时间变化',[21,17,16,18,20,18,16,19],35)
band(5,'不转向，松手立即出脚。提前蓄力最多抵扣上一步的迈步时间。')
head(6,['蓄力比例','实际秒数','曲线进度','步幅（米）','普通米/秒','预按米/秒','跳跃米/秒','闹钟米/秒'])
for(let y=7;y<=27;y++){
 row(y,[(y-7)/20,...[`B${y}*${v(13)}`,`B${y}^${v(15)}/(B${y}^${v(15)}+(1-B${y})^${v(16)})`,`${v(11)}+(${v(12)}-${v(11)})*D${y}`,`E${y}/(C${y}+${v(14)})`,`E${y}/MAX(C${y},${v(14)})`,`(E${y}+${v(17)}*D${y})/(C${y}+${v(18)})`,`E${y}/(C${y}/${v(27)}+${v(14)})`].map(live)])
}
fmt('B7:B27','0%');fmt('C7:I27','0.000')
row(29,['满蓄超时米/秒',live(`${v(12)}/(${v(13)}+${v(14)}+${v(24)}+${v(25)})`)])
row(30,['预按峰值米/秒',live('MAX(G7:G27)')])
fmt('C29:C30','0.000')
row(31,['闹钟下车速上限',live(`MAX(${v(7)},${v(9)})*${v(26)}`)])
fmt('C31')
note(32,'手动停顿默认假设为零。预按峰值来自每隔 5% 的采样，不包含道具、帧取整或误操作。')
page(3,'扫地车的瞬时速度与累计追距',[21,17,17,18,19,19,18,18],33)
band(5,'从扫地车启动计时。负间距表示该直行策略已被追上，公式继续计算用于比较。')
head(6,['行驶秒数','扫地车米/秒','满步米/秒','预按米/秒','加速秒数','车程（米）','满步余距（米）','预按余距（米）'])
for(let y=7;y<=27;y++)row(y,[(y-7)*30,...[`MIN(MAX(${v(7)},${v(9)}),${v(7)}+B${y}*${v(8)})`,"'步幅效率'!F27","'步幅效率'!C30",`IF(${v(8)}=0,0,MIN(B${y},MAX(0,(${v(9)}-${v(7)})/${v(8)})))`,`${v(7)}*B${y}+${v(8)}*F${y}*(B${y}-F${y}/2)`,`${v(10)}+D${y}*B${y}-G${y}`,`${v(10)}+E${y}*B${y}-G${y}`].map(live)])
fmt('C7:I27')
row(29,['到限速秒数',live(`IF(${v(9)}<=${v(7)},0,IF(${v(8)}=0,"不再提速",(${v(9)}-${v(7)})/${v(8)}))`)])
fmt('C29','0.0')
note(31,'未计入暂停和闹钟。实际游戏按有效行驶时间加速，最高速度不代表整局平均速度。')
page(11,'按策略和规则分组的原始统计量',[25,...Array(21).fill(15)],24)
band(5,'来自 runs.csv。分位数按 1,000 米截断，达到终点的记录不计作死亡。')
head(6,['规则 / 策略','局数','累计米','累计秒','P10 米','中位米','P90 米','伤害','步数','无安全样本','新增印迹','事件叠加步','脏落点','扩容','有效回血','追上总秒','粪堆','印迹','鸟','鸟群','扫地车','达千米'])
totals.forEach((r,i)=>row(i+7,[label(r),r.n,r.meters,r.seconds,r.p10,r.median,r.p90,r.damage,r.steps,r.blocked,r.secondary,r.overlap,r.exposure,r.container,r.healing,r.truckSeconds,...r.tally.slice(0,6)]))
fmt('C7:W18',int);fmt('D7:H18','#,##0.0')
note(20,'生成顺序、策略和近似规则见模拟设置。均值按实际落地点计算，允许最后一步越过 1,000 米。')
page(4,'每 30 米实际生成量与设计目标',[23,15,15,15,15,15,15,15,15,15],23)
band(5,'Godot 生成的完整路段，包含收窄、留白、双堆与雪地前固定探测器。')
head(6,['分段（米）','路段数','粪堆数','道具数','白色粪堆','窄路粪堆','目标堆均值','实际堆均值','道具均值','白色占比'])
blocks.forEach((b,i)=>{
 const y=i+7
 row(y,[['0 到 29','30 到 59','60 到 89','90 到 119','120 到 1049'][i],totals[0].n*(i===4?31:1),...b.slice(0,4),c['piles'+i],`=D${y}/C${y}`,`=E${y}/C${y}`,`=F${y}/D${y}`])
})
fmt('C7:H11',int);fmt('I7:J11');fmt('K7:K11',pct)
note(13,'生成量不等于遇见量。后段统计合并 31 个相同难度档的路段，末段留有预生成缓冲。')
band(15,'生命类奖励在满足最小间距后才参与抽取')
head(16,['每百次合格抽取','生命类期望','容器期望','红心期望'])
row(17,['解锁后原始权重',live('100*'+v(21)),live('C17*'+v(22)),live('C17-D17')])
note(19,'路面生成时，满血且可扩容会把已解锁的普通红心改成容器。容量封顶后，容器改为回血。')
page(5,'不同距离的到达率及配对差异',[26,...Array(10).fill(14)],36)
band(5,'到达率以该组全部开局为分母。最后一列显示相对同策略默认组的 200 米到达率差。')
head(6,['规则 / 策略',...thresholds.map(d=>d+' 米'),'200 米差值'])
totals.forEach((r,i)=>{
 const y=7+i
 row(y,[label(r),...thresholds.map((d,j)=>`=${L(j+2)}${y+16}/'分组结果'!C${y}`),`=G${y}-G${7+r.skill}`])
})
fmt('C7:L18',pct)
band(21,'每个里程的到达局数')
head(22,['规则 / 策略',...thresholds.map(d=>d+' 米')])
totals.forEach((r,i)=>row(23+i,[label(r),...r.survival]))
fmt('C23:K34',int)
page(6,'移动物件与二次污染',[24,14,14,14,14,14,15,17,16,17],39)
band(5,'每百米触发次数，按实际总里程加权。叠加指同一步中至少两类动态事件处于活动状态。')
head(6,['规则 / 策略','狗','自行车','行人','单鸟','鸟群','新印迹','重叠步占比','无解样本率','追上均时（秒）'])
totals.forEach((r,i)=>{
 const y=i+7,src="'分组结果'!"
 row(y,[label(r),...['C','D','E','F','G'].map(l=>`=${l}${y+16}*100/${src}D${y}`),`=${src}L${y}*100/${src}D${y}`,`=${src}M${y}/${src}J${y}`,`=${src}K${y}/${src}J${y}`,`=IF(${src}V${y}=0,"n.a.",${src}Q${y}/${src}V${y})`])
})
fmt('C7:H18');fmt('I7:J18','0.0000%');fmt('K7:K18')
note(19,'每步采样 4 种步幅、7 个方向，只检查移动物件更新前的地面。零次无解不保证后续安全。')
band(21,'动态事件总次数')
head(22,['规则 / 策略','狗','自行车','行人','单鸟','鸟群'])
totals.forEach((r,i)=>row(23+i,[label(r),...r.actors]))
fmt('C23:G34',int)
page(7,'道具从遇见到使用的转化',[20,21,14,14,14,14,14,14,14,15],39)
band(5,'默认规则。路面奖励进入前方 3 米记为遇见，额外奖励单列。浪费包括覆盖、未用和满值。')
head(6,['策略','道具','遇见','路面拾取','额外奖励','有效使用','浪费','拾取率','使用率','浪费率'])
const items={3:'红心',5:'闹钟',6:'吸尘器',8:'雨靴',9:'弹簧鞋',11:'生命容器',12:'暂停器',13:'探测器'}
let z=7
for(const r of totals.slice(0,4)){
 for(const [k,[n,p,u,l,b]] of Object.entries(r.items)){
  row(z,[skill[r.skill],items[k],n,p,b,u,l,`=IF(D${z}=0,"n.a.",E${z}/D${z})`,`=IF(E${z}+F${z}=0,"n.a.",G${z}/(E${z}+F${z}))`,`=IF(E${z}+F${z}=0,"n.a.",H${z}/(E${z}+F${z}))`]);z++
 }
}
fmt('D7:H38',int);fmt('I7:K38',pct)
page(8,'伤害、生命成长与复活试算',[24,17,17,17,17,17,17,17],33)
band(5,'按总距离或开局数计算。雨靴等保护可使踩脏次数超过实际伤害次数。')
head(6,['规则 / 策略','伤害/百米','踩脏/百米','每局扩容','每局回血','印迹淘汰率','鸟群淘汰率','追车淘汰率'])
totals.forEach((r,i)=>{
 const y=i+7
 row(y,[label(r),...['I','N','O','P','S','U','V'].map((l,j)=>`='分组结果'!${l}${y}${j<2?'*100':''}/'分组结果'!${j<2?'D':'C'}${y}`)])
})
fmt('C7:F18');fmt('G7:I18',pct)
band(20,'假设情景。复活尚未上线，容器本身不回血。')
head(21,['状态','当前生命','当前上限','空槽'])
const hp=(y,t,a,b)=>row(y,[t,live(a),live(b),live('D'+y+'-C'+y)])
hp(22,'开局',`MIN(${v(19)},${v(20)})`,'C22')
hp(23,'获得容器','C22',`MIN(D22+1,${v(20)})`)
hp(24,'获得红心',`MIN(D23,C23+${v(23)})`,'D23')
hp(25,'耗尽生命','0','D24')
hp(26,'一次复活','MIN(1,D25)','D25')
hp(27,'三次奖励假设',v(20),v(20))
note(29,'三次奖励假设同时扩容并回满。未测观看意愿或复活后生存时长，不据此估算收入。')
page(10,'模拟策略与适用范围',[25,16,17,16,17,17,17,17],29)
band(5,'策略是待真人校准的假设。每组使用同一批 1 至 10,000 号道路种子。')
head(6,['策略','偏好蓄力','提前秒数','停顿秒数','漏判率','每步使用率'])
policies.forEach((p,i)=>row(i+7,[skill[i],...p]))
fmt('C7:C10',pct);fmt('D7:E10');fmt('F7:G10',pct)
head(12,['规则','加速度','鸟群首发米','局数/策略'])
for(let i=0;i<3;i++){const r=totals[i*4];row(i+13,[caseName[i],r.a,r.first,r.n])}
fmt('C13:C15','0.000');fmt('D13:E15',int)
band(17,'模型边界')
;[
 '道路由 Godot 的 course.gd 实际生成，横向坐标精度约 1/60 米。动态过程由 simulate.mjs 按步近似。',
 '每步在偏好、48%、100% 和 8% 蓄力中选路，并考虑前进距离、脏落点、鸟袭和道具。',
 '模型可查看候选落点，漏判时加入横向误差。熟练和极限策略可能高估真人反应能力。',
 '估算车轮、足迹、狗爪的污染转移。踩车与踩狗只从已解锁的主动道具中抽奖，未模拟鞋和心奖励。',
 '鸟袭按一步结束时的位置估算。单鸟零直接击中提示时间采样偏差，不说明它对真人没有威胁。',
 '每局到 1,000 米或 3,000 步停止。分位数触顶只表示达到观测上界，无法据此推断无限生存。',
 '按相同种子比较改动。路线分岔会改变后续遭遇，不能把差异全部归给某一次事件。',
 '运行 maps.gd、simulate.mjs 和 report.mjs 后重建本表。规则取自 rules.json，策略与掉落计数来自 meta.json。'
].forEach((t,i)=>note(18+i,t))
page(9,'真人样本与模拟分开统计',[36,16,16,16,16,16,16,17,16,16,16,28,16,16],111)
band(5,'把 summary.csv 的数据行粘贴至 B12:M111。仅纳入 human 模式且有明确死亡原因的完整局。')
head(6,['纳入局数','平均米数','达 200 米','达 500 米','达千米','百米伤害'])
row(7,['=COUNT(N12:N111)','=IF(B7=0,"待采集",AVERAGE(N12:N111))',...[200,500,1000].map(d=>`=IF(B7=0,"待采集",COUNTIF(N12:N111,">=${d}")/B7)`),'=IF(SUM(N12:N111)=0,"n.a.",SUM(O12:O111)*100/SUM(N12:N111))'])
fmt('C7');fmt('D7:F7',pct);fmt('G7')
note(9,'当前没有经过确认的真人完整局。覆盖输入区时先清除旧记录，按局 ID 去重。N 和 O 列为筛选结果。')
head(11,['局 ID','版本','种子','模式','距离米','时长秒','步数','平均步幅','拾取','使用','伤害','结束原因','有效距离','有效伤害'])
cell('B12:M111').format.fill=amber
cell('N11:O11').format.columnWidth=16
for(let y=12;y<=111;y++){
 cell('N'+y+':O'+y).formulas=[[`=IF(AND(B${y}<>"",COUNTIF(B$12:B${y},B${y})=1,E${y}="human",COUNT(F${y},L${y})=2,M${y}<>"",M${y}<>"home",M${y}<>"abandoned",M${y}<>"restart",M${y}<>"settings"),F${y},"")`,`=IF(COUNT(N${y})=1,L${y},"")`]]
}
fmt('N12:N111');fmt('O12:O111',int)
page(0,'小心脚下   /   无限模式平衡报告',[23,15,16,16,16,16,16,16,17],39)
band(5,'默认规则下的模拟结果')
head(6,['策略','模拟局数','P10 米','中位米','P90 米','达 200 米','达 500 米','存活千米','扫地车淘汰'])
for(let y=7;y<=10;y++){
 row(y,[skill[y-7],...refs('分组结果','CFGH',y),...refs('存活曲线','GIK',y),...refs('生命与复活','I',y)])
}
fmt('C7:C10',int);fmt('D7:F10','#,##0.0');fmt('G7:J10',pct)
note(11,'距离分位数在 1,000 米截断。千米一列要求越线时仍存活，其他里程按是否曾到达计数。')
band(13,'下一轮先验证污染印迹的可读性，暂时保留扫地车加速度和鸟群首发距离。')
note(14,'默认新手组的印迹致死多于直接踩堆。建议录制首次踩脏前的路线，区分漏看印迹和无法避让。')
note(15,'加速度减半对四组 200 米到达率均无影响。鸟群推迟后普通组到达率下降，需要检查与窄路、车辙的叠加。')
note(16,'模型允许每步比较多个落点，真人可能做不到。用试玩校准页补充实测后，再决定是否改变生成强度。')
head(18,['试算指标','到限速秒数','预按峰速','满蓄超时步速'])
row(19,['当前试算',...refs('追赶曲线','C',29),...refs('步幅效率','C',30),...refs('步幅效率','C',29)])
fmt('C19:E19')
note(20,'速度单位为米/秒。参数页改变下方车速曲线和步幅试算，顶部模拟结果须重跑更新。')
s=sheets[3]
cell('B7:B27').setNumberFormat('0" s"')
s=sheets[0]
const ch=s.charts.add('line',{})
for(const [i,n] of ['扫地车','满步','预按峰速'].entries()){
 const series=ch.series.add(n)
 series.categoryFormula="'追赶曲线'!$B$7:$B$27"
 series.formula="'追赶曲线'!$"+L(2+i)+"$7:$"+L(2+i)+"$27"
 series.line={fill:[mint,'#DB713F','#4263AB'][i],style:'solid',width:2}
}
ch.setPosition('B22','J36');ch.title='行驶时间与瞬时速度（米/秒）'
ch.titleTextStyle.fontSize=12
ch.legend={position:'top',textStyle:{fontSize:10,typeface:'Helvetica Neue'}}
ch.hasLegend=true;ch.xAxis={axisType:'textAxis',textStyle:{fontSize:10,typeface:'Helvetica Neue'}}
ch.yAxis={numberFormatCode:'0.0',numberFormatSourceLinked:false}
ch.apply({xAxis:{majorGridlines:null,minorGridlines:null}})
wb.recalculate()
console.log((await wb.inspect({kind:'region',sheetId:'总览',range:'B6:J10',maxChars:900})).ndjson)
console.log((await wb.inspect({kind:'match',searchTerm:'#REF!|#DIV/0!|#VALUE!|#NAME\\?|#N/A|#NUM!|#NULL!|#SPILL!|#CALC!',options:{useRegex:true,maxResults:5},maxChars:500})).ndjson)
await fs.mkdir(out,{recursive:true})
const file=out+'/Balance.xlsx'
await (await SpreadsheetFile.exportXlsx(wb)).save(file)
for(let i=0;i<names.length;i++){
 const view=await wb.render({sheetName:names[i],range:'A1:'+['J36','H30','I32','I31','K19','L34','K34','K38','I29','O15','I25','W20'][i],scale:i===0?.76:.5,format:'png'})
 await fs.writeFile(dir+'/page'+i+'.png',new Uint8Array(await view.arrayBuffer()))
}
const check=await SpreadsheetFile.importXlsx(await FileBlob.load(file))
check.recalculate()
const get=(i,a)=>check.worksheets.getItem(names[i]).getRange(a)
assert.equal(check.worksheets.items.length,names.length)
assert.equal(get(0,'G8').values[0][0],totals[1].survival[4]/totals[1].n)
assert(Math.abs(get(0,'C19').values[0][0]-450)<.001)
for(const [v,expected] of [[.002,900],[0,'不再提速'],[-.2,'n.a.'],[null,450]]){
 get(1,'D8').values=[[v]]
 check.recalculate()
 console.log('D8',v,'C19',get(0,'C19').values)
 assert.equal(get(0,'C19').values[0][0],expected)
}
get(9,'B12:M12').values=[['qa','phase1',407,'human',250,200,230,1,3,2,1,'踩到了人粪']]
check.recalculate()
console.log('Playtest',get(9,'B7:G7').values)
assert.equal(get(9,'B7').values[0][0],1)
get(9,'B13:M13').values=[['qa','phase1',407,'human',250,200,230,1,3,2,1,'踩到了人粪']]
check.recalculate()
assert.equal(get(9,'B7').values[0][0],1)
get(1,'C8').values=[[null]]
check.recalculate()
assert.equal(get(0,'C19').values[0][0],'n.a.')
console.log('PASS saved workbook')
