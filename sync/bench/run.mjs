// node sync/bench/run.mjs [result.json]
import assert from 'node:assert/strict'
import { fork, execFileSync } from 'node:child_process'
import { once } from 'node:events'
import { writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { Client } from '../js/client.mjs'
import { derive, seal } from '../js/crypto.mjs'
import { apply, digest, encodeBatch, INBOX } from '../js/state.mjs'
import { id, random, utf8, hex } from '../js/wire.mjs'

const hardware = JSON.parse(execFileSync('system_profiler',['SPHardwareDataType','-json'])).SPHardwareDataType[0]
const machine = {
  model: hardware.machine_name + ' ' + hardware.machine_model,
  chip: hardware.chip_type, memory: hardware.physical_memory,
  macOS: execFileSync('sw_vers',['-productVersion'],{ encoding:'utf8' }).trim(), node:process.version
}
const file = process.argv[2] ?? join(tmpdir(),'zonu-sync-bench.json')
const clock = process.hrtime.bigint
const ms = start => Number(clock() - start) / 1e6
const rows = []
const add = (metric, value, unit, method) => rows.push({ metric, value, unit, method })
const server = fork(new URL('./server.mjs',import.meta.url))
async function stats() {
  const reply = once(server,'message')
  server.send('stats')
  return (await reply)[0]
}

const title = s => ({ number:4, wire:2, value:hex(utf8(s)) })
const flag = (number, value) => ({ number, wire:0, value:String(Number(value)) })
const nil = number => ({ number, wire:3, value:null })
function todo(i) {
  return [
    flag(1,true), {number:2,wire:2,value:INBOX},
    {number:3,wire:2,value:(0x80000000+i).toString(16)+'80'},
    title('Buy bread and milk '+i), flag(5,i%5 === 0),
    {number:6,wire:1,value:String(29700000+i)}, nil(7), nil(8), nil(9), nil(10),
    {number:12,wire:2,value:''}, nil(13)
  ]
}

const samples = []
try {
  const [url] = await once(server,'message')
  const secret = random(16)
  const a = await Client.create(url,secret)
  const b = await Client.create(url,secret)
  const ops = Array.from({length:10000},(_,i) => ({
    kind:3,id:id(),hlc:String((1700000000000n<<16n)+BigInt(i)),fields:todo(i)
  }))
  const batch = {node:a.node,ops}
  let start = clock()
  const encoded = encodeBatch(batch)
  add('Encode 10k',ms(start),'ms','One in-memory batch, '+encoded.length+' B before splitting')
  start = clock()
  const state = apply(new Map(),batch)
  add('Merge 10k',ms(start),'ms','Decoded ops into empty map')
  assert.equal(state.size,10000)

  let before = await stats()
  start = clock()
  for (const op of ops) a.queue(3,op.id,op.fields)
  await a.sync()
  const up = ms(start)
  let after = await stats()
  add('First upload',up,'ms','10k prepared to-dos, queue through ack')
  add('First upload',after.bytes-before.bytes,'B','HTTP, both directions')
  before = after
  start = clock()
  await b.sync()
  const down = ms(start)
  after = await stats()
  add('First download',down,'ms','Empty replica through merge')
  add('First download',after.bytes-before.bytes,'B','HTTP, both directions')
  assert.equal(b.state.size,10000)
  assert.equal(await digest(a.state),await digest(b.state))

  const item = ops[0].id
  const count = 100
  before = await stats()
  for (let i=0; i<count; i++) await a.edit(3,item,[title('CPU '+i)])
  after = await stats()
  add('Server CPU/push',(after.cpu-before.cpu)/count,'µs','process.cpuUsage delta / 100 single pushes, no SSE')
  await b.sync()

  const abort = new AbortController()
  const stream = b.events(abort.signal)
  // It begins with the head as it is.
  await stream.next()
  async function edit(i) {
    const field = title('Edit '+i)
    const next = stream.next()
    const start = clock()
    const pushed = a.edit(3,item,[field])
    const event = await next
    assert.ok(event.value > b.cursor)
    await b.sync()
    const elapsed = ms(start)
    assert.equal(b.state.get(3+item).fields.get(4).value, field.value)
    await pushed
    return elapsed
  }
  for (let n=0;n<10;n++) await edit(n)
  before = await stats()
  add('One edit',await edit(10),'ms','Edit through SSE and receiving merge')
  after = await stats()
  add('One edit',after.bytes-before.bytes,'B','HTTP push + SSE + pull, both directions')
  for (let n=0;n<count;n++) samples.push(await edit(11+n))
  const sorted = samples.toSorted((x,y) => x-y)
  for (const p of [50,95]) {
    add('Edit p'+p,sorted[Math.ceil(p*count/100)-1],'ms','Nearest rank of 100 warm SSE deliveries')
  }
  await stream.return()
  abort.abort()
  add('Peak server RSS',(await stats()).peakKiB,'KiB','Server process high-water mark, whole run')

  const keys = await derive(random(16))
  const data = new Uint8Array(256000)
  const record = id()
  for (let n=0;n<10;n++) await seal(keys,1,record,data)
  start = clock()
  for (let n=0;n<200;n++) await seal(keys,1,record,data)
  const ns = Number(clock()-start)
  add('Encryption',200*data.length*1000/ns,'MB/s','200 sequential 256000 B bodies, random nonce, padding and AES-GCM')
  console.log(machine)
  console.table(rows)
  writeFileSync(file, JSON.stringify({ machine, method:'HTTP/1.1 127.0.0.1, separate memory server, two JS clients',
    rows, samples, encryptionNs:ns },null,2)+'\n')
  console.log(file)
} finally {
  server.kill()
}
