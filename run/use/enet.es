// protokol ENet 1.3, ditulis ulang semuanya pake EnderScript.
// aslinya buatan Lee Salzman, lisensi MIT: http://enet.bespin.org
//
//   use>>"enet.es"
//   enet_open(17091, 32, 2)               buka server: port, tamu paling banyak, kanal
//   while true:
//     enet_service(1000)                  nunggu kejadian paling lama 1000 ms, hasilnya enet.kind
//     if enet.kind is 1:                  ada yang nyambung: enet.peer
//     elif enet.kind is 2:                putus: enet.peer, enet.value
//     elif enet.kind is 3:                pesan: enet.peer, enet.channel, enet.data
//
//   enet_send(peer, kanal, isi, 1)        1 = pasti nyampe dan urut, 0 = boleh ilang, 2 = boleh ilang dan
//                                         ga urut, 8 = kayak 0 tapi pesan panjangnya juga boleh ilang
//   enet_open(0, 1, 2)                    buat client, terus enet_connect("127.0.0.1:17091", 2, 0)
//   enet_checksum(true)                   checksum, enet_compress(true) kompresi, enet_growtopia(true)
//                                         header paket client growtopia. server growtopia pake tiga-tiganya

type enet:
  kind.int = 0
  peer.int = 0
  channel.int = 0
  data.str = ""
  value.uint = 0

type e_host:
  sock.int = 0
  port.int = 0
  growtopia.bool = false
  turn.int = 0
  peers.int = 0
  channels.int = 0
  checksum.bool = false
  compress.bool = false
  inband.uint = 0
  outband.uint = 0
  mtu.int = 1392
  now.int = 0
  due.int = 0
  epoch.int = 0
  recount.bool = false
  first.int = 0
  last.int = 0
  sizes.str = ""

// state: 0 kosong, 1 lagi nyambung, 2 nunggu ack, 5 nyambung, 6 putus kalo antriannya abis, 7 lagi putus,
//        8 tinggal ngirim ack, 9 udah putus tapi belum dikabarin
type e_peer[1024]:
  state.int = 0
  address.str = ""
  port.int = 0
  nonce.int = 0
  connect.uint = 0
  outid.int = 4095
  insess.int = 255
  outsess.int = 255
  channels.int = 0
  mtu.int = 1392
  window.int = 65536
  inband.uint = 0
  outband.uint = 0
  outrsn.int = 0
  outgroup.int = 0
  ingroup.int = 0
  acks.str = ""
  heard.int = 0
  rtt.int = 500
  jitter.int = 0
  lastrtt.int = 500
  lastjit.int = 0
  lowrtt.int = 500
  highjit.int = 0
  throttle.int = 32
  limit.int = 32
  counter.int = 0
  tepoch.int = 0
  interval.int = 5000
  accel.int = 2
  decel.int = 2
  transit.int = 0
  next.int = 0
  early.int = 0
  tries.int = 32
  minout.int = 5000
  maxout.int = 30000
  ping.int = 500
  sentall.uint = 0
  inmark.int = 0
  outmark.int = 0
  value.uint = 0

// satu kanal satu orang. rin/uin: pesan yang belum bisa dikasih
type e_chan[4096]:
  outrsn.int = 0
  outusn.int = 0
  inrsn.int = 0
  inusn.int = 0
  used.int = 0
  rin.int = 0
  uin.int = 0

// perintah yang nunggu dikirim atau nunggu ack. antriannya e_list: tiap orang tiga (pasti, ilang, terkirim)
type e_out[32768]:
  data.str = ""
  next.int = 0
  prev.int = 0
  kind.int = 0
  chan.int = 0
  rsn.int = 0
  usn.int = 0
  size.int = 0
  first.bool = false
  tries.int = 0
  sent.int = 0
  wait.int = 0
  turn.int = 0

type e_list[3072]:
  head.int = 0
  tail.int = 0

// pesan yang dateng, potongannya, sama kejadian yang belum diambil
type e_in[32768]:
  data.str = ""
  next.int = 0
  kind.int = 0
  peer.int = 0
  chan.int = 0
  rsn.int = 0
  usn.int = 0
  count.int = 0
  left.int = 0
  total.int = 0
  part.int = 0
  kids.int = 0
  value.uint = 0

type e_pool:
  outfree.int = 0
  outtop.int = 0
  outused.int = 0
  infree.int = 0
  intop.int = 0
  inused.int = 0

e_windows.int[65536] = 0.all
e_seen.int[32768] = 0.all

// ---------------------------------------------------------------- crc32

e_crc.uint[256] = 0.all

def e_crc_init():
  c.uint = 0
  j.int = 0
  for i in range(1, 256):
    c = i - 1
    for j in range(1, 8):
      if (c & 1) is 1:
        c = (c >> 1) ^ 0xEDB88320
      else:
        c = c >> 1
    e_crc[i] = c

def e_crc_more.uint(c.uint, s.str):
  for i in range(1, s.size):
    c = (c >> 8) ^ e_crc[((c ^ byte(s, i)) & 255) + 1]
  return c

// ---------------------------------------------------------------- kompresi: range coder, model urutan 2

type e_sym[4096]:
  value.int = 0
  count.int = 0
  under.int = 0
  left.int = 0
  right.int = 0
  symbols.int = 0
  escapes.int = 0
  total.int = 0
  parent.int = 1

type e_rc:
  top.int = 0
  low.uint = 0
  span.uint = 0
  code.uint = 0
  pos.int = 0
  out.str = ""
  symbol.int = 0
  under.int = 0
  count.int = 0
  value.int = 0
  predicted.int = 1
  order.int = 0

def e_sym_new.int(value.int, count.int):
  e_rc.top += 1
  i.int = e_rc.top
  e_sym[i].value = value
  e_sym[i].count = count
  e_sym[i].under = count
  e_sym[i].left = 0
  e_sym[i].right = 0
  e_sym[i].symbols = 0
  e_sym[i].escapes = 0
  e_sym[i].total = 0
  e_sym[i].parent = 1
  return i

def e_sym_root():
  i.int = 0
  e_rc.top = 0
  i = e_sym_new(0, 0)
  e_sym[i].escapes = 1
  e_sym[i].total = 257
  e_rc.predicted = 1
  e_rc.order = 0

def e_sym_start():
  e_sym_root()
  e_rc.low = 0
  e_rc.span = 0xFFFFFFFF
  e_rc.code = 0
  e_rc.pos = 1
  e_rc.out = ""

def e_sym_halve.int(i.int):
  total.int = 0
  while i > 0:
    e_sym[i].count -= e_sym[i].count >> 1
    e_sym[i].under = e_sym[i].count
    if e_sym[i].left > 0:
      e_sym[i].under += e_sym_halve(e_sym[i].left)
    total += e_sym[i].under
    i = e_sym[i].right
  return total

// least = 1 buat akarnya, 0 buat yang lain
def e_sym_rescale(i.int, least.int):
  e_sym[i].total = e_sym_halve(e_sym[i].symbols)
  e_sym[i].escapes -= e_sym[i].escapes >> 1
  e_sym[i].total += e_sym[i].escapes + 256 * least

// huruf value dicatet di konteks c -> e_rc.symbol, under, count
def e_sym_add(c.int, value.int, more.int, least.int):
  n.int = e_sym[c].symbols
  under.int = value * least
  count.int = least
  if n is 0:
    e_rc.symbol = e_sym_new(value, more)
    e_sym[c].symbols = e_rc.symbol
  while n > 0:
    if value < e_sym[n].value:
      e_sym[n].under += more
      if e_sym[n].left > 0:
        n = e_sym[n].left
        continue
      e_rc.symbol = e_sym_new(value, more)
      e_sym[n].left = e_rc.symbol
    elif value > e_sym[n].value:
      under += e_sym[n].under
      if e_sym[n].right > 0:
        n = e_sym[n].right
        continue
      e_rc.symbol = e_sym_new(value, more)
      e_sym[n].right = e_rc.symbol
    else:
      count += e_sym[n].count
      under += e_sym[n].under - e_sym[n].count
      e_sym[n].under += more
      e_sym[n].count += more
      e_rc.symbol = n
    break
  e_rc.under = under
  e_rc.count = count

def e_rc_put(under.int, count.int, total.int):
  low.uint = e_rc.low
  span.uint = e_rc.span / total
  low += under * span
  span *= count
  while true:
    if (low ^ (low + span)) >= 0x1000000:
      if span >= 0x10000:
        break
      span = -low & 0xFFFF
    e_rc.out += char(low >> 24)
    span <<= 8
    low <<= 8
  e_rc.low = low
  e_rc.span = span

def e_rc_take(d.str, under.int, count.int, total.int):
  low.uint = e_rc.low
  span.uint = e_rc.span
  low += under * span
  span *= count
  while true:
    if (low ^ (low + span)) >= 0x1000000:
      if span >= 0x10000:
        break
      span = -low & 0xFFFF
    e_rc.code <<= 8
    if e_rc.pos <= d.size:
      e_rc.code |= byte(d, e_rc.pos)
      e_rc.pos += 1
    span <<= 8
    low <<= 8
  e_rc.low = low
  e_rc.span = span

def e_rc_read.int(total.int):
  e_rc.span /= total
  return int((e_rc.code - e_rc.low) / e_rc.span)

def e_rc_next():
  if e_rc.order >= 2:
    e_rc.predicted = e_sym[e_rc.predicted].parent
  else:
    e_rc.order += 1
  if e_rc.top >= 4094:
    e_sym_root()

// simbol yang barusan dicatet jadi induk yang sebelumnya
def e_rc_link(chain.int, i.int):
  if chain is 0:
    e_rc.predicted = i
  else:
    e_sym[chain].parent = i

// hasilnya "" kalo ga jadi lebih pendek
def enet_pack.str(d.str):
  c.int = 0
  chain.int = 0
  value.int = 0
  total.int = 0
  done.bool = false
  e_sym_start()
  for i in range(1, d.size):
    value = byte(d, i)
    c = e_rc.predicted
    chain = 0
    done = false
    while c isnot 1:
      e_sym_add(c, value, 2, 0)
      e_rc_link(chain, e_rc.symbol)
      chain = e_rc.symbol
      total = e_sym[c].total
      if e_rc.count > 0:
        e_rc_put(e_sym[c].escapes + e_rc.under, e_rc.count, total)
        done = true
      else:
        if e_sym[c].escapes > 0 and e_sym[c].escapes < total:
          e_rc_put(0, e_sym[c].escapes, total)
        e_sym[c].escapes += 5
        e_sym[c].total += 5
      e_sym[c].total += 2
      if e_rc.count > 251 or e_sym[c].total > 65280:
        e_sym_rescale(c, 0)
      if done:
        break
      c = e_sym[c].parent
    if not done:
      e_sym_add(1, value, 3, 1)
      e_rc_link(chain, e_rc.symbol)
      e_rc_put(e_sym[1].escapes + e_rc.under, e_rc.count, e_sym[1].total)
      e_sym[1].total += 3
      if e_rc.count > 250 or e_sym[1].total > 65280:
        e_sym_rescale(1, 1)
    if e_rc.out.size >= d.size:
      return ""
    e_rc_next()
  while e_rc.low isnot 0:
    e_rc.out += char(e_rc.low >> 24)
    e_rc.low <<= 8
  if e_rc.out.size >= d.size:
    return ""
  return e_rc.out

// kode code itu huruf apa di konteks c -> false kalo datanya rusak
def e_sym_find.bool(c.int, code.int, more.int, least.int):
  n.int = e_sym[c].symbols
  under.int = 0
  after.int = 0
  before.int = 0
  value.int = 0
  i.int = 0
  if n is 0:
    if least is 0:
      return false
    e_rc.value = code
    e_rc.under = code
    e_rc.count = 1
    e_rc.symbol = e_sym_new(code, more)
    e_sym[c].symbols = e_rc.symbol
    return true
  while true:
    after = under + e_sym[n].under + (e_sym[n].value + 1) * least
    before = e_sym[n].count + least
    if code >= after:
      under += e_sym[n].under
      if e_sym[n].right > 0:
        n = e_sym[n].right
        continue
      if least is 0:
        return false
      value = e_sym[n].value + 1 + code - after
      i = e_sym_new(value & 255, more)
      e_sym[n].right = i
      under = code
      before = least
    elif code < after - before:
      e_sym[n].under += more
      if e_sym[n].left > 0:
        n = e_sym[n].left
        continue
      if least is 0:
        return false
      value = e_sym[n].value - 1 - (after - before - code - 1)
      i = e_sym_new(value & 255, more)
      e_sym[n].left = i
      under = code
      before = least
    else:
      value = e_sym[n].value
      under = after - before
      e_sym[n].under += more
      e_sym[n].count += more
      i = n
    break
  e_rc.value = value & 255
  e_rc.under = under
  e_rc.count = before
  e_rc.symbol = i
  return true

// hasilnya "" kalo rusak atau lebih dari most byte
def enet_unpack.str(d.str, most.int):
  c.int = 0
  p.int = 0
  chain.int = 0
  code.int = 0
  total.int = 0
  value.int = 0
  bottom.int = 0
  e_sym_start()
  for i in range(1, 4):
    e_rc.code <<= 8
    if e_rc.pos <= d.size:
      e_rc.code |= byte(d, e_rc.pos)
      e_rc.pos += 1
  while true:
    c = e_rc.predicted
    bottom = 0
    while c isnot 1:
      total = e_sym[c].total
      if e_sym[c].escapes > 0 and e_sym[c].escapes < total:
        code = e_rc_read(total)
        if code < e_sym[c].escapes:
          e_rc_take(d, 0, e_sym[c].escapes, total)
        else:
          if not e_sym_find(c, code - e_sym[c].escapes, 2, 0):
            return ""
          bottom = e_rc.symbol
          value = e_rc.value
          e_rc_take(d, e_sym[c].escapes + e_rc.under, e_rc.count, total)
          e_sym[c].total += 2
          if e_rc.count > 251 or e_sym[c].total > 65280:
            e_sym_rescale(c, 0)
          break
      c = e_sym[c].parent
    if bottom is 0:
      total = e_sym[1].total
      code = e_rc_read(total)
      if code < e_sym[1].escapes:
        e_rc_take(d, 0, e_sym[1].escapes, total)
        break
      if not e_sym_find(1, code - e_sym[1].escapes, 3, 1):
        return ""
      bottom = e_rc.symbol
      value = e_rc.value
      e_rc_take(d, e_sym[1].escapes + e_rc.under, e_rc.count, total)
      e_sym[1].total += 3
      if e_rc.count > 250 or e_sym[1].total > 65280:
        e_sym_rescale(1, 1)
    // konteks yang belum kenal huruf ini
    p = e_rc.predicted
    chain = 0
    while p isnot c:
      e_sym_add(p, value, 2, 0)
      e_rc_link(chain, e_rc.symbol)
      chain = e_rc.symbol
      if e_rc.count <= 0:
        e_sym[p].escapes += 5
        e_sym[p].total += 5
      e_sym[p].total += 2
      if e_rc.count > 251 or e_sym[p].total > 65280:
        e_sym_rescale(p, 0)
      p = e_sym[p].parent
    e_rc_link(chain, bottom)
    if e_rc.out.size >= most:
      return ""
    e_rc.out += char(value)
    e_rc_next()
  return e_rc.out

// ---------------------------------------------------------------- antrian

def e_out_new.int():
  i.int = e_pool.outfree
  if i > 0:
    e_pool.outfree = e_out[i].next
  elif e_pool.outtop < 32768:
    e_pool.outtop += 1
    i = e_pool.outtop
  else:
    return 0
  e_pool.outused += 1
  e_out[i].tries = 0
  e_out[i].wait = 0
  return i

def e_out_free(i.int):
  e_out[i].data = ""
  e_out[i].next = e_pool.outfree
  e_pool.outfree = i
  e_pool.outused -= 1

// i ditaruh sebelum at di antrian q, at 0 = paling belakang
def e_put(q.int, i.int, at.int):
  p.int = e_list[q].tail
  if at > 0:
    p = e_out[at].prev
    e_out[at].prev = i
  else:
    e_list[q].tail = i
  e_out[i].prev = p
  e_out[i].next = at
  if p > 0:
    e_out[p].next = i
  else:
    e_list[q].head = i

def e_cut(q.int, i.int):
  n.int = e_out[i].next
  p.int = e_out[i].prev
  if p > 0:
    e_out[p].next = n
  else:
    e_list[q].head = n
  if n > 0:
    e_out[n].prev = p
  else:
    e_list[q].tail = p

def e_drop_list(q.int):
  i.int = e_list[q].head
  n.int = 0
  while i > 0:
    n = e_out[i].next
    e_out_free(i)
    i = n
  e_list[q].head = 0
  e_list[q].tail = 0

// sisain tempat buat kabar putus: satu tiap orang
def e_in_new.int(spare.int):
  i.int = e_pool.infree
  if e_pool.inused >= 32768 - spare:
    return 0
  if i > 0:
    e_pool.infree = e_in[i].next
  else:
    e_pool.intop += 1
    i = e_pool.intop
  e_pool.inused += 1
  e_in[i].next = 0
  e_in[i].count = 0
  e_in[i].left = 0
  e_in[i].kids = 0
  e_in[i].value = 0
  return i

def e_in_free(i.int):
  k.int = e_in[i].kids
  n.int = 0
  while k > 0:
    n = e_in[k].next
    e_in[k].kids = 0
    e_in_free(k)
    k = n
  e_in[i].data = ""
  e_in[i].next = e_pool.infree
  e_pool.infree = i
  e_pool.inused -= 1

def e_in_drop(i.int):
  n.int = 0
  while i > 0:
    n = e_in[i].next
    e_in_free(i)
    i = n

def e_event(i.int, kind.int):
  e_in[i].kind = kind
  e_in[i].next = 0
  if e_host.last > 0:
    e_in[e_host.last].next = i
  else:
    e_host.first = i
  e_host.last = i

def e_report(p.int, kind.int, value.uint):
  i.int = e_in_new(0)
  if i is 0:
    return
  e_in[i].peer = p
  e_in[i].chan = 0
  e_in[i].value = value
  e_event(i, kind)

def e_live.bool(p.int):
  if e_peer[p].state is 5 or e_peer[p].state is 6:
    return true
  return false

def e_at.int(p.int, chan.int):
  return (p - 1) * e_host.channels + chan + 1

// ---------------------------------------------------------------- satu orang

def e_clear(p.int):
  c.int = 0
  for k in range(1, 3):
    e_drop_list((p - 1) * 3 + k)
  e_peer[p].acks = ""
  e_peer[p].transit = 0
  for k in range(1, e_peer[p].channels):
    c = e_at(p, k - 1)
    e_in_drop(e_chan[c].rin)
    e_in_drop(e_chan[c].uin)
    e_chan[c].rin = 0
    e_chan[c].uin = 0

// kejadian tamu p yang belum diambil dibuang, biar ga ketuker sama tamu berikutnya yang dapet nomor ini
def e_forget(p.int):
  i.int = e_host.first
  n.int = 0
  e_host.first = 0
  e_host.last = 0
  while i > 0:
    n = e_in[i].next
    if e_in[i].peer is p:
      e_in_free(i)
    else:
      e_event(i, e_in[i].kind)
    i = n

def e_open(p.int, address.str, channels.int):
  c.int = 0
  j.int = 0
  e_peer[p].address = address
  e_peer[p].port = int(cutbyte(address, findbyte(address, ":") + 1))
  e_peer[p].nonce = 0
  e_peer[p].outid = 4095
  e_peer[p].channels = channels
  e_peer[p].mtu = e_host.mtu
  e_peer[p].window = 65536
  e_peer[p].inband = 0
  e_peer[p].outband = 0
  e_peer[p].outrsn = 0
  e_peer[p].outgroup = 0
  e_peer[p].ingroup = 0
  e_peer[p].acks = ""
  e_peer[p].heard = 0
  e_peer[p].rtt = 500
  e_peer[p].jitter = 0
  e_peer[p].lastrtt = 500
  e_peer[p].lastjit = 0
  e_peer[p].lowrtt = 500
  e_peer[p].highjit = 0
  e_peer[p].throttle = 32
  e_peer[p].limit = 32
  e_peer[p].counter = 0
  e_peer[p].tepoch = 0
  e_peer[p].interval = 5000
  e_peer[p].accel = 2
  e_peer[p].decel = 2
  e_peer[p].transit = 0
  e_peer[p].next = 0
  e_peer[p].early = 0
  e_peer[p].tries = 32
  e_peer[p].minout = 5000
  e_peer[p].maxout = 30000
  e_peer[p].ping = 500
  e_peer[p].sentall = 0
  e_peer[p].inmark = 0
  e_peer[p].outmark = 0
  e_peer[p].value = 0
  for k in range(1, 32):
    e_seen[(p - 1) * 32 + k] = 0
  for k in range(1, channels):
    c = e_at(p, k - 1)
    e_chan[c].outrsn = 0
    e_chan[c].outusn = 0
    e_chan[c].inrsn = 0
    e_chan[c].inusn = 0
    e_chan[c].used = 0
    e_chan[c].rin = 0
    e_chan[c].uin = 0
    for j in range(1, 16):
      e_windows[(c - 1) * 16 + j] = 0

def e_reset(p.int):
  if e_peer[p].state >= 5 and e_peer[p].state <= 6:
    e_host.recount = true
  e_clear(p)
  e_peer[p].state = 0
  e_peer[p].address = ""

// putus: dikabarin kalo tadinya udah nyambung atau lagi kita sambungin
def e_gone(p.int, value.uint):
  s.int = e_peer[p].state
  if s >= 5 and s <= 6:
    e_host.recount = true
  if s is 2:
    e_reset(p)
    return
  e_clear(p)
  e_peer[p].state = 9
  e_report(p, 2, value)

// perintah kind (+128 minta ack, +64 ga urut), rest = isinya sesudah kepala perintahnya
def e_queue.bool(p.int, kind.int, chan.int, rest.str, size.int, first.bool):
  rsn.int = 0
  usn.int = 0
  c.int = 0
  q.int = p * 3 - 2
  i.int = e_out_new()
  if i is 0:
    return false
  if chan is 255:
    e_peer[p].outrsn = (e_peer[p].outrsn + 1) & 65535
    rsn = e_peer[p].outrsn
  elif (kind & 128) isnot 0:
    c = e_at(p, chan)
    e_chan[c].outrsn = (e_chan[c].outrsn + 1) & 65535
    e_chan[c].outusn = 0
    rsn = e_chan[c].outrsn
  elif (kind & 64) isnot 0:
    e_peer[p].outgroup = (e_peer[p].outgroup + 1) & 65535
  else:
    c = e_at(p, chan)
    if first:
      e_chan[c].outusn = (e_chan[c].outusn + 1) & 65535
    rsn = e_chan[c].outrsn
    usn = e_chan[c].outusn
  e_out[i].data = char(kind) + char(chan) + char(rsn, 2)
  if (kind & 15) is 7:
    e_out[i].data += char(usn, 2)
  elif (kind & 15) is 9:
    e_out[i].data += char(e_peer[p].outgroup, 2)
  e_out[i].data += rest
  e_out[i].kind = kind
  e_out[i].chan = chan
  e_out[i].rsn = rsn
  e_out[i].usn = usn
  e_out[i].size = size
  e_out[i].first = first
  e_host.turn += 1
  e_out[i].turn = e_host.turn
  e_peer[p].sentall += e_out[i].data.size
  if (kind & 128) is 0:
    q += 1
  e_put(q, i, 0)
  return true

// ---------------------------------------------------------------- ngirim

// tambahan di depan paket yang kita kirim
def e_front.int():
  if e_host.growtopia and e_host.port is 0:
    return 6
  return 0

def e_emit(p.int, body.str, timed.bool):
  flag.int = 0
  seed.uint = 0
  c.uint = 0
  x.int = 0
  n.int = 0
  head.str = ""
  small.str = ""
  front.str = ""
  if timed:
    flag = 32768
  if e_host.compress:
    small = enet_pack(body)
    if small.size > 0:
      flag |= 16384
  if e_peer[p].outid < 4095:
    flag |= (e_peer[p].outsess & 3) << 12
    seed = e_peer[p].connect
  head = char(e_peer[p].outid | flag, 2)
  if timed:
    head += char(e_host.now & 65535, 2)
  if e_host.growtopia and e_host.port is 0:
    // acak, acak ^ port, terus nomor yang ga boleh sama kayak paket sebelumnya
    x = random(0, e_peer[p].port)
    n = e_peer[p].nonce
    while n is e_peer[p].nonce:
      n = random(0, 65535) & 0x61D2 | 0x920D
    e_peer[p].nonce = n
    front = char(x, 2) + char(x ^ e_peer[p].port, 2) + char(n, 2)
  if e_host.checksum:
    c = e_crc_more(0xFFFFFFFF, front)
    c = e_crc_more(c, head)
    c = e_crc_more(c, char(seed, 4))
    c = ~e_crc_more(c, body)
    head += char(c, 4)
  if (flag & 16384) isnot 0:
    head += small
  else:
    head += body
  send(e_host.sock, front + head, e_peer[p].address)

// yang kelamaan ga di-ack dikirim lagi. true = orangnya udah ilang
def e_least.int(a.int, b.int):
  if a < b:
    return a
  return b

def e_late.bool(p.int):
  q.int = p * 3 - 2
  at.int = e_list[q].head
  i.int = e_list[q + 2].head
  n.int = 0
  now.int = e_host.now
  age.int = 0
  while i > 0:
    n = e_out[i].next
    if now - e_out[i].sent >= e_out[i].wait:
      if e_peer[p].early is 0 or e_out[i].sent < e_peer[p].early:
        e_peer[p].early = e_out[i].sent
      age = now - e_peer[p].early
      if age >= e_peer[p].maxout or age >= e_peer[p].minout and (1 << e_least(e_out[i].tries - 1, 30)) >= e_peer[p].tries:
        e_gone(p, 0)
        return true
      e_out[i].wait *= 2
      e_peer[p].transit -= e_out[i].size
      e_cut(q + 2, i)
      e_put(q, i, at)
    i = n
  i = e_list[q + 2].head
  if i > 0:
    e_peer[p].next = e_out[i].sent + e_out[i].wait
  return false

// nomor yang masuk jendela berikutnya nunggu jendela lamanya kosong
def e_blocked.bool(i.int, p.int):
  c.int = 0
  w.int = e_out[i].rsn >> 12
  if e_out[i].chan is 255 or e_out[i].tries > 0 or (e_out[i].rsn & 4095) isnot 0:
    return false
  c = e_at(p, e_out[i].chan)
  if e_windows[(c - 1) * 16 + ((w + 15) & 15) + 1] >= 4096:
    return true
  if (e_chan[c].used & ((1023 << w) | (1023 >> (16 - w)))) isnot 0:
    return true
  return false

def e_flush_peer(p.int, check.bool):
  q.int = p * 3 - 2
  room.int = 0
  n.int = 0
  i.int = 0
  j.int = 0
  c.int = 0
  w.int = 0
  limit.int = 0
  rsn.int = 0
  usn.int = 0
  pkt.str = ""
  timed.bool = false
  more.bool = true
  bye.bool = false
  while more:
    more = false
    timed = false
    pkt = ""
    room = e_peer[p].mtu - 4 - e_front()
    if e_host.checksum:
      room -= 4
    n = e_peer[p].acks.size
    if n > 0:
      if n > room:
        n = room - room % 8
        more = true
      pkt = cutbyte(e_peer[p].acks, 1, n)
      e_peer[p].acks = cutbyte(e_peer[p].acks, n + 1)
      room -= n
    if e_peer[p].state is 8 and not more:
      bye = true
    if check and e_list[q + 2].head > 0 and e_host.now - e_peer[p].next >= 0:
      if e_late(p):
        return
    if e_list[q].head is 0 and e_list[q + 2].head is 0 and e_host.now - e_peer[p].heard >= e_peer[p].ping:
      e_queue(p, 133, 255, "", 0, true)
    // sesuai urutan antrenya. kalo yang boleh ilang kesusul yang pasti nyampe, di sana dikira basi
    limit = e_peer[p].throttle * e_peer[p].window / 32
    if limit < e_peer[p].mtu:
      limit = e_peer[p].mtu
    i = e_list[q].head
    j = e_list[q + 1].head
    while i > 0 or j > 0:
      if j is 0 or i > 0 and e_out[i].turn - e_out[j].turn < 0:
        // yang pasti nyampe
        if e_blocked(i, p) or e_out[i].size > 0 and e_peer[p].transit + e_out[i].size > limit:
          i = 0
          continue
        n = e_out[i].data.size
        if n > room:
          more = true
          break
        e_cut(q, i)
        if e_out[i].chan isnot 255 and e_out[i].tries is 0:
          c = e_at(p, e_out[i].chan)
          w = e_out[i].rsn >> 12
          e_chan[c].used |= 1 << w
          e_windows[(c - 1) * 16 + w + 1] += 1
        e_out[i].tries += 1
        if e_out[i].wait is 0:
          e_out[i].wait = e_peer[p].rtt + 4 * e_peer[p].jitter
        e_out[i].sent = e_host.now
        if e_list[q + 2].head is 0:
          e_peer[p].next = e_host.now + e_out[i].wait
        e_put(q + 2, i, 0)
        e_peer[p].transit += e_out[i].size
        timed = true
        pkt += e_out[i].data
        room -= n
        i = e_list[q].head
        continue
      // yang boleh ilang
      n = e_out[j].data.size
      if n > room:
        more = true
        break
      if e_out[j].size > 0 and e_out[j].first:
        e_peer[p].counter = (e_peer[p].counter + 7) % 32
        if e_peer[p].counter > e_peer[p].throttle:
          rsn = e_out[j].rsn
          usn = e_out[j].usn
          while j > 0 and e_out[j].rsn is rsn and e_out[j].usn is usn:
            e_cut(q + 1, j)
            e_out_free(j)
            j = e_list[q + 1].head
            if j > 0 and e_out[j].first:
              break
          continue
      pkt += e_out[j].data
      room -= n
      e_cut(q + 1, j)
      e_out_free(j)
      j = e_list[q + 1].head
    if pkt.size > 0:
      e_emit(p, pkt, timed)
    else:
      more = false
  if bye:
    e_gone(p, e_peer[p].value)
  elif e_peer[p].state is 6 and e_list[q].head is 0 and e_list[q + 1].head is 0 and e_list[q + 2].head is 0:
    enet_disconnect(p, e_peer[p].value)

def e_flush_all(check.bool):
  t.int = 0
  e_host.now = time() + 1
  e_host.due = e_host.now + 60000
  if check:
    e_bandwidth()
  for p in range(1, e_host.peers):
    if e_peer[p].state isnot 0 and e_peer[p].state isnot 9:
      e_flush_peer(p, check)
      if e_peer[p].state isnot 0 and e_peer[p].state isnot 9:
        if e_list[p * 3].head > 0:
          t = e_peer[p].next
        else:
          t = e_peer[p].heard + e_peer[p].ping
        if t < e_host.due:
          e_host.due = t

def enet_flush():
  e_flush_all(false)

// tiap detik: jatah kirim tiap orang dibagi menurut batas jaringannya
def e_bandwidth():
  now.int = e_host.now
  gone.uint = now - e_host.epoch
  left.int = 0
  total.uint = 0xFFFFFFFF
  band.uint = 0xFFFFFFFF
  mine.uint = 0
  part.uint = 32
  again.bool = false
  if gone < 1000:
    return
  e_host.epoch = now
  for p in range(1, e_host.peers):
    if e_live(p):
      left += 1
      if e_peer[p].inband isnot 0:
        again = true
  if left is 0:
    return
  if e_host.outband isnot 0:
    total = 0
    band = e_host.outband * gone / 1000
    for p in range(1, e_host.peers):
      if e_live(p):
        total += e_peer[p].sentall
  while left > 0 and again:
    again = false
    part = 32
    if total > band:
      part = band * 32 / total
    for p in range(1, e_host.peers):
      if e_live(p) and e_peer[p].inband isnot 0 and e_peer[p].outmark isnot now:
        mine = e_peer[p].inband * gone / 1000
        if part * e_peer[p].sentall / 32 > mine:
          e_peer[p].limit = int(mine * 32 / e_peer[p].sentall)
          if e_peer[p].limit is 0:
            e_peer[p].limit = 1
          if e_peer[p].throttle > e_peer[p].limit:
            e_peer[p].throttle = e_peer[p].limit
          e_peer[p].outmark = now
          e_peer[p].sentall = 0
          again = true
          left -= 1
          band -= mine
          total -= mine
  if left > 0:
    part = 32
    if total > band:
      part = band * 32 / total
    for p in range(1, e_host.peers):
      if e_live(p) and e_peer[p].outmark isnot now:
        e_peer[p].limit = int(part)
        if e_peer[p].throttle > e_peer[p].limit:
          e_peer[p].throttle = e_peer[p].limit
        e_peer[p].sentall = 0
  if e_host.recount:
    e_recount(now)

def e_recount(now.int):
  left.int = 0
  band.uint = e_host.inband
  share.uint = 0
  mine.uint = 0
  again.bool = false
  e_host.recount = false
  for p in range(1, e_host.peers):
    if e_live(p):
      left += 1
  if band isnot 0:
    again = true
  while left > 0 and again:
    again = false
    share = band / left
    for p in range(1, e_host.peers):
      if e_live(p) and e_peer[p].inmark isnot now:
        if e_peer[p].outband is 0 or e_peer[p].outband < share:
          e_peer[p].inmark = now
          again = true
          left -= 1
          band -= e_peer[p].outband
  for p in range(1, e_host.peers):
    if e_live(p):
      mine = share
      if e_peer[p].inmark is now:
        mine = e_peer[p].outband
      e_queue(p, 138, 255, char(mine, 4) + char(e_host.outband, 4), 0, true)

// ---------------------------------------------------------------- nerima

def e_window.int(a.uint, b.uint):
  n.uint = 0
  if a is 0 and b is 0:
    return 65536
  if a is 0 or b is 0:
    n = a | b
  elif a < b:
    n = a
  else:
    n = b
  n = n / 65536
  if n >= 16:
    return 65536
  if n is 0:
    return 4096
  return int(n) * 4096

// pesan yang nunggu di kanal c dikasih kalo udah gilirannya
def e_loose(c.int):
  i.int = e_chan[c].uin
  n.int = 0
  far.int = 0
  keep.int = 0
  while i > 0:
    n = e_in[i].next
    far = (e_in[i].rsn - e_chan[c].inrsn) & 65535
    if far is 0:
      if e_in[i].left is 0:
        // potongan yang lebih lama udah ga ada gunanya
        while keep > 0:
          e_chan[c].uin = e_in[keep].next
          e_in_free(keep)
          keep = e_chan[c].uin
          if keep is i:
            keep = 0
        e_chan[c].uin = n
        e_chan[c].inusn = e_in[i].usn
        e_event(i, 3)
      elif keep is 0:
        keep = e_chan[c].uin
    elif far < 32768:
      break
    else:
      e_chan[c].uin = n
      e_in_free(i)
    i = n

def e_deliver(c.int):
  i.int = e_chan[c].rin
  moved.bool = false
  while i > 0:
    if e_in[i].left > 0 or e_in[i].rsn isnot ((e_chan[c].inrsn + 1) & 65535):
      break
    e_chan[c].inrsn = e_in[i].rsn
    if e_in[i].count > 0:
      e_chan[c].inrsn = (e_in[i].rsn + e_in[i].count - 1) & 65535
    e_chan[c].rin = e_in[i].next
    e_event(i, 3)
    moved = true
    i = e_chan[c].rin
  if moved:
    e_chan[c].inusn = 0
    e_loose(c)

// nomor segitu masih masuk jendela kanal c?
def e_near.bool(c.int, rsn.int):
  w.int = rsn >> 12
  cur.int = e_chan[c].inrsn >> 12
  if rsn < e_chan[c].inrsn:
    w += 16
  if w < cur or w >= cur + 7:
    return false
  return true

// pesan pasti nomor rsn di kanal c: letaknya yang udah ada, atau tempat baru. -1 = penuh
def e_seat.int(c.int, rsn.int, loose.bool, usn.int):
  far.int = (rsn - e_chan[c].inrsn) & 65535
  i.int = e_chan[c].rin
  p.int = 0
  n.int = 0
  k.int = 0
  if loose:
    i = e_chan[c].uin
  while i > 0:
    k = (e_in[i].rsn - e_chan[c].inrsn) & 65535
    if k > far or k is far and e_in[i].usn >= usn:
      break
    p = i
    i = e_in[i].next
  if i > 0 and e_in[i].rsn is rsn and e_in[i].usn is usn:
    return i
  n = e_in_new(2048)
  if n is 0:
    return -1
  e_in[n].rsn = rsn
  e_in[n].usn = usn
  e_in[n].left = -1
  e_in[n].next = i
  if p > 0:
    e_in[p].next = n
  elif loose:
    e_chan[c].uin = n
  else:
    e_chan[c].rin = n
  return n

def e_fill(i.int, p.int, chan.int, data.str):
  e_in[i].peer = p
  e_in[i].chan = chan
  e_in[i].data = data
  e_in[i].left = 0

// satu potongan. false = isinya ngaco
def e_piece.bool(p.int, chan.int, rsn.int, d.str, at.int, loose.bool):
  start.int = byte(d, at + 4, 2)
  size.int = byte(d, at + 6, 2)
  count.int = byte(d, at + 8, 4)
  part.int = byte(d, at + 12, 4)
  total.int = byte(d, at + 16, 4)
  offset.int = byte(d, at + 20, 4)
  c.int = 0
  i.int = 0
  k.int = 0
  n.int = 0
  f.int = 0
  if chan >= e_peer[p].channels or not e_live(p):
    return false
  if count < 1 or count > 65536 or part < 0 or part >= count or total < count or total > 16000000 or offset < 0 or offset >= total or size > total - offset:
    return false
  c = e_at(p, chan)
  if loose:
    if not e_near(c, rsn) or rsn is e_chan[c].inrsn and start <= e_chan[c].inusn:
      return true
    i = e_seat(c, rsn, true, start)
  else:
    if not e_near(c, start) or start is e_chan[c].inrsn:
      return true
    i = e_seat(c, start, false, 0)
  if i < 0:
    return false
  if e_in[i].left < 0:
    e_in[i].peer = p
    e_in[i].chan = chan
    e_in[i].data = ""
    e_in[i].count = count
    e_in[i].left = count
    e_in[i].total = total
    e_in[i].part = 0
  if e_in[i].count isnot count or e_in[i].total isnot total:
    return false
  if e_in[i].left is 0 or part < e_in[i].part:
    return true
  if part > e_in[i].part:
    // kecepetan: disimpen dulu
    k = e_in[i].kids
    while k > 0 and e_in[k].part < part:
      f = k
      k = e_in[k].next
    if k > 0 and e_in[k].part is part:
      return true
    n = e_in_new(2048)
    if n is 0:
      return false
    e_in[n].part = part
    e_in[n].total = offset
    e_in[n].data = cutbyte(d, at + 24, size)
    e_in[n].next = k
    if f > 0:
      e_in[f].next = n
    else:
      e_in[i].kids = n
    return true
  if offset isnot e_in[i].data.size:
    return false
  e_in[i].data += cutbyte(d, at + 24, size)
  e_in[i].part += 1
  k = e_in[i].kids
  while k > 0 and e_in[k].part is e_in[i].part:
    if e_in[k].total isnot e_in[i].data.size:
      return false
    e_in[i].data += e_in[k].data
    e_in[i].part += 1
    e_in[i].kids = e_in[k].next
    e_in_free(k)
    k = e_in[i].kids
  if e_in[i].part is count:
    if e_in[i].data.size isnot total:
      return false
    e_in[i].left = 0
    if loose:
      e_loose(c)
    else:
      e_deliver(c)
  return true

// perintah i bukan yang di-ack? yang belum pernah dikirim ga mungkin di-ack
def e_not.bool(i.int, rsn.int, chan.int):
  if e_out[i].rsn is rsn and e_out[i].chan is chan and e_out[i].tries > 0:
    return false
  return true

// ack nomor rsn -> jenis perintah yang di-ack, 0 kalo ga ada
def e_acked.int(p.int, rsn.int, chan.int):
  q.int = p * 3
  i.int = e_list[q].head
  c.int = 0
  w.int = 0
  kind.int = 0
  while i > 0 and e_not(i, rsn, chan):
    i = e_out[i].next
  if i is 0:
    // mungkin lagi nunggu dikirim ulang
    q -= 2
    i = e_list[q].head
    while i > 0 and e_not(i, rsn, chan):
      i = e_out[i].next
    if i is 0:
      return 0
  else:
    e_peer[p].transit -= e_out[i].size
  if chan isnot 255 and chan < e_peer[p].channels:
    c = e_at(p, chan)
    w = (c - 1) * 16 + (rsn >> 12) + 1
    if e_windows[w] > 0:
      e_windows[w] -= 1
      if e_windows[w] is 0:
        e_chan[c].used &= ~(1 << (rsn >> 12))
  kind = e_out[i].kind & 15
  e_cut(q, i)
  e_out_free(i)
  i = e_list[p * 3].head
  if i > 0:
    e_peer[p].next = e_out[i].sent + e_out[i].wait
  return kind

def e_rtt(p.int, rtt.int):
  d.int = 0
  now.int = e_host.now
  if e_peer[p].heard > 0:
    // jatah pesan yang boleh ilang ikut lancarnya jaringan
    if e_peer[p].lastrtt <= e_peer[p].lastjit:
      e_peer[p].throttle = e_peer[p].limit
    elif rtt <= e_peer[p].lastrtt:
      e_peer[p].throttle += e_peer[p].accel
      if e_peer[p].throttle > e_peer[p].limit:
        e_peer[p].throttle = e_peer[p].limit
    elif rtt > e_peer[p].lastrtt + 2 * e_peer[p].lastjit:
      e_peer[p].throttle -= e_peer[p].decel
      if e_peer[p].throttle < 0:
        e_peer[p].throttle = 0
    e_peer[p].jitter -= e_peer[p].jitter / 4
    d = rtt - e_peer[p].rtt
    if d >= 0:
      e_peer[p].jitter += d / 4
      e_peer[p].rtt += d / 8
    else:
      e_peer[p].jitter -= d / 4
      e_peer[p].rtt += d / 8
  else:
    e_peer[p].rtt = rtt
    e_peer[p].jitter = (rtt + 1) / 2
  if e_peer[p].rtt < e_peer[p].lowrtt:
    e_peer[p].lowrtt = e_peer[p].rtt
  if e_peer[p].jitter > e_peer[p].highjit:
    e_peer[p].highjit = e_peer[p].jitter
  if e_peer[p].tepoch is 0 or now - e_peer[p].tepoch >= e_peer[p].interval:
    e_peer[p].lastrtt = e_peer[p].lowrtt
    e_peer[p].lastjit = e_peer[p].highjit
    if e_peer[p].lastjit < 1:
      e_peer[p].lastjit = 1
    e_peer[p].lowrtt = e_peer[p].rtt
    e_peer[p].highjit = e_peer[p].jitter
    e_peer[p].tepoch = now
  e_peer[p].heard = now
  e_peer[p].early = 0

def e_ack.bool(p.int, chan.int, d.str, at.int):
  rtt.int = (e_host.now - byte(d, at + 6, 2)) & 65535
  s.int = e_peer[p].state
  kind.int = 0
  if s is 0 or s is 9 or rtt >= 32768:
    return true
  if rtt < 1:
    rtt = 1
  e_rtt(p, rtt)
  kind = e_acked(p, byte(d, at + 4, 2), chan)
  if s is 2:
    if kind isnot 3:
      return false
    e_peer[p].state = 5
    e_host.recount = true
    e_report(p, 1, e_peer[p].value)
  elif s is 7:
    if kind isnot 4:
      return false
    e_gone(p, 0)
  return true

def e_hello.int(d.str, at.int, from.str):
  p.int = 0
  channels.int = byte(d, at + 16, 4)
  id.uint = byte(d, at + 40, 4)
  mtu.int = byte(d, at + 8, 4)
  window.uint = byte(d, at + 12, 4)
  mine.uint = 0
  k.int = 0
  if channels < 1 or channels > 255:
    return 0
  for i in range(1, e_host.peers):
    if e_peer[i].state is 0:
      if p is 0:
        p = i
    elif e_peer[i].state isnot 1 and e_peer[i].address is from and e_peer[i].connect is id:
      return 0
  if p is 0:
    return 0
  if channels > e_host.channels:
    channels = e_host.channels
  e_open(p, from, channels)
  e_peer[p].state = 2
  e_peer[p].connect = id
  e_peer[p].outid = byte(d, at + 4, 2)
  e_peer[p].inband = byte(d, at + 20, 4)
  e_peer[p].outband = byte(d, at + 24, 4)
  e_peer[p].interval = byte(d, at + 28, 4)
  e_peer[p].accel = byte(d, at + 32, 4)
  e_peer[p].decel = byte(d, at + 36, 4)
  e_peer[p].value = byte(d, at + 44, 4)
  // nomor sesinya maju tiap kali tempatnya dipake lagi
  k = byte(d, at + 6)
  if k is 255:
    k = e_peer[p].outsess
  k = (k + 1) & 3
  if k is e_peer[p].outsess:
    k = (k + 1) & 3
  e_peer[p].outsess = k
  k = byte(d, at + 7)
  if k is 255:
    k = e_peer[p].insess
  k = (k + 1) & 3
  if k is e_peer[p].insess:
    k = (k + 1) & 3
  e_peer[p].insess = k
  if mtu < 576:
    mtu = 576
  if mtu < e_peer[p].mtu:
    e_peer[p].mtu = mtu
  e_peer[p].window = e_window(e_host.outband, e_peer[p].inband)
  mine = e_window(e_host.inband, 0)
  if mine > window:
    mine = window
  if mine < 4096:
    mine = 4096
  e_queue(p, 131, 255, char(p - 1, 2) + char(e_peer[p].outsess) + char(e_peer[p].insess) + char(e_peer[p].mtu, 4) + char(mine, 4) + char(channels, 4) + char(e_host.inband, 4) + char(e_host.outband, 4) + cutbyte(d, at + 28, 16), 0, true)
  return p

def e_verify.bool(p.int, d.str, at.int):
  channels.int = byte(d, at + 16, 4)
  mtu.int = byte(d, at + 8, 4)
  window.int = byte(d, at + 12, 4)
  id.uint = byte(d, at + 40, 4)
  if e_peer[p].state isnot 1:
    return true
  if channels < 1 or channels > 255 or id isnot e_peer[p].connect or byte(d, at + 28, 4) isnot e_peer[p].interval or byte(d, at + 32, 4) isnot e_peer[p].accel or byte(d, at + 36, 4) isnot e_peer[p].decel:
    e_gone(p, 0)
    return false
  e_acked(p, 1, 255)
  if channels < e_peer[p].channels:
    e_peer[p].channels = channels
  e_peer[p].outid = byte(d, at + 4, 2)
  e_peer[p].insess = byte(d, at + 6)
  e_peer[p].outsess = byte(d, at + 7)
  if mtu < 576:
    mtu = 576
  if mtu < e_peer[p].mtu:
    e_peer[p].mtu = mtu
  if window < 4096:
    window = 4096
  if window < e_peer[p].window:
    e_peer[p].window = window
  e_peer[p].inband = byte(d, at + 20, 4)
  e_peer[p].outband = byte(d, at + 24, 4)
  e_peer[p].state = 5
  e_host.recount = true
  e_report(p, 1, e_peer[p].value)
  return true

def e_bye(p.int, kind.int, value.uint):
  s.int = e_peer[p].state
  if s is 0 or s is 9 or s is 8:
    return
  if s is 7 or s is 1:
    e_gone(p, value)
  elif s is 2:
    e_reset(p)
  elif (kind & 128) isnot 0:
    e_clear(p)
    e_host.recount = true
    e_peer[p].state = 8
    e_peer[p].value = value
  else:
    e_gone(p, value)

// pesan yang ga urut: nomor grupnya belum pernah dateng?
def e_fresh.bool(p.int, group.int):
  k.int = group % 1024
  w.int = (p - 1) * 32 + k / 32 + 1
  j.int = 0
  if group < e_peer[p].ingroup:
    group += 65536
  if group >= e_peer[p].ingroup + 32768:
    return false
  group = (group & 65535) - k
  if group isnot e_peer[p].ingroup:
    e_peer[p].ingroup = group
    for j in range(1, 32):
      e_seen[(p - 1) * 32 + j] = 0
  elif (e_seen[w] & (1 << (k & 31))) isnot 0:
    return false
  e_seen[w] |= 1 << (k & 31)
  return true

// pesan utuh jenis 6, 7, 9. false = berhenti, jangan di-ack
def e_message.bool(p.int, kind.int, chan.int, rsn.int, extra.int, data.str):
  c.int = 0
  i.int = 0
  if chan >= e_peer[p].channels or not e_live(p):
    return false
  if e_peer[p].state is 6:
    return true
  c = e_at(p, chan)
  if kind is 9:
    if not e_fresh(p, extra):
      return true
    i = e_in_new(2048)
    if i is 0:
      return false
    e_fill(i, p, chan, data)
    e_event(i, 3)
    return true
  if not e_near(c, rsn):
    return true
  if kind is 6:
    if rsn is e_chan[c].inrsn:
      return true
    i = e_seat(c, rsn, false, 0)
  else:
    if rsn is e_chan[c].inrsn and extra <= e_chan[c].inusn:
      return true
    i = e_seat(c, rsn, true, extra)
  if i < 0:
    return false
  if e_in[i].left >= 0:
    return true
  e_fill(i, p, chan, data)
  if kind is 6:
    e_deliver(c)
  else:
    e_loose(c)
  return true

def e_want_ack(p.int, kind.int, chan.int, rsn.int, sent.str):
  w.int = rsn >> 12
  cur.int = 0
  c.int = 0
  s.int = e_peer[p].state
  if s is 0 or s is 2 or s is 7 or s is 9 or s is 8 and (kind & 15) isnot 4:
    return
  if chan < e_peer[p].channels:
    c = e_at(p, chan)
    cur = e_chan[c].inrsn >> 12
    if rsn < e_chan[c].inrsn:
      w += 16
    if w >= cur + 7 and w <= cur + 8:
      return
  e_peer[p].acks += char(1) + char(chan) + char(rsn, 2) + char(rsn, 2) + sent

def e_handle(d.str, from.str):
  p.int = 0
  id.int = 0
  flag.int = 0
  head.int = 2
  at.int = 0
  kind.int = 0
  chan.int = 0
  rsn.int = 0
  size.int = 0
  n.int = 0
  c.uint = 0
  seed.uint = 0
  sent.str = ""
  body.str = ""
  front.str = ""
  ok.bool = true
  if e_host.growtopia and e_host.port > 0:
    if d.size < 8:
      return
    front = cutbyte(d, 1, 6)
    d = cutbyte(d, 7)
  if d.size < 2:
    return
  flag = byte(d, 1, 2)
  id = flag & 4095
  if (flag & 32768) isnot 0:
    head = 4
  if e_host.checksum:
    head += 4
  if d.size < head:
    return
  if id isnot 4095:
    if id >= e_host.peers:
      return
    p = id + 1
    if e_peer[p].state is 0 or e_peer[p].state is 9 or e_peer[p].address isnot from:
      return
    if e_peer[p].outid < 4095 and ((flag >> 12) & 3) isnot e_peer[p].insess:
      return
    if front.size > 0:
      n = byte(front, 1, 2)
      if n > e_host.port or (n ^ byte(front, 3, 2)) isnot e_host.port:
        return
      n = byte(front, 5, 2)
      if n is e_peer[p].nonce:
        return
      e_peer[p].nonce = n
    seed = e_peer[p].connect
  if (flag & 16384) isnot 0:
    if not e_host.compress:
      return
    body = enet_unpack(cutbyte(d, head + 1), 4096 - head)
    if body.size is 0:
      return
    d = cutbyte(d, 1, head) + body
  if e_host.checksum:
    c = e_crc_more(0xFFFFFFFF, front)
    c = e_crc_more(c, cutbyte(d, 1, head - 4))
    c = e_crc_more(c, char(seed, 4))
    c = ~e_crc_more(c, cutbyte(d, head + 1))
    if c isnot uint(byte(d, head - 3, 4)):
      return
  if (flag & 32768) isnot 0:
    sent = cutbyte(d, 3, 2)
  at = head + 1
  while ok and at + 3 <= d.size:
    kind = byte(d, at)
    chan = byte(d, at + 1)
    rsn = byte(d, at + 2, 2)
    n = kind & 15
    if n < 1 or n > 12:
      break
    size = byte(e_host.sizes, n)
    if at + size - 1 > d.size or p is 0 and n isnot 2:
      break
    // yang ada isinya: panjangnya di dua byte terakhir kepalanya, kecuali potongan
    if n is 6 or n is 7 or n is 9:
      size += byte(d, at + size - 2, 2)
    elif n is 8 or n is 12:
      size += byte(d, at + 6, 2)
    if at + size - 1 > d.size:
      break
    if n is 1:
      ok = e_ack(p, chan, d, at)
    elif n is 2:
      if p > 0:
        break
      p = e_hello(d, at, from)
      if p is 0:
        break
    elif n is 3:
      ok = e_verify(p, d, at)
    elif n is 4:
      e_bye(p, kind, byte(d, at + 4, 4))
    elif n is 6:
      ok = e_message(p, 6, chan, rsn, 0, cutbyte(d, at + 6, size - 6))
    elif n is 7 or n is 9:
      ok = e_message(p, n, chan, rsn, byte(d, at + 4, 2), cutbyte(d, at + 8, size - 8))
    elif n is 8:
      ok = e_piece(p, chan, rsn, d, at, false)
    elif n is 12:
      ok = e_piece(p, chan, rsn, d, at, true)
    elif n is 10 and e_live(p):
      e_peer[p].inband = byte(d, at + 4, 4)
      e_peer[p].outband = byte(d, at + 8, 4)
      e_peer[p].window = e_window(e_peer[p].inband, e_host.outband)
    elif n is 11 and e_live(p):
      e_peer[p].interval = byte(d, at + 4, 4)
      e_peer[p].accel = byte(d, at + 8, 4)
      e_peer[p].decel = byte(d, at + 12, 4)
    if ok and (kind & 128) isnot 0:
      if sent.size is 0:
        break
      e_want_ack(p, kind, chan, rsn, sent)
    at += size

// ---------------------------------------------------------------- yang dipake program

// port 0 = client. false kalo portnya udah dipake
def enet_open.bool(port.int, peers.int, channels.int):
  if peers < 1 or peers > 1024 or channels < 1 or channels > 255 or peers * channels > 4096:
    return false
  if e_host.sock isnot 0:
    enet_close()
  e_host.sock = udp(port)
  if e_host.sock is 0:
    return false
  e_host.port = port
  e_host.peers = peers
  e_host.channels = channels
  e_host.sizes = char(8) + char(48) + char(44) + char(8) + char(4) + char(6) + char(8) + char(24) + char(8) + char(12) + char(16) + char(24)
  e_host.epoch = time()
  if e_crc[2] is 0:
    e_crc_init()
  for p in range(1, peers):
    e_peer[p].state = 0
    e_peer[p].insess = 255
    e_peer[p].outsess = 255
  return true

def enet_close():
  for p in range(1, e_host.peers):
    e_clear(p)
    e_peer[p].state = 0
  while e_host.first > 0:
    e_take()
  if e_host.sock isnot 0:
    close(e_host.sock)
  e_host.sock = 0

// checksum sama kompresinya harus sama di dua ujungnya
def enet_checksum(on.bool):
  e_host.checksum = on

def enet_compress(on.bool):
  e_host.compress = on

// client growtopia nambahin 6 byte di depan paketnya. servernya yang ngecek, balesannya paket biasa
def enet_growtopia(on.bool):
  e_host.growtopia = on

// batas jaringan dalam byte tiap detik, 0 = ga dibatesin
def enet_limit(inband.uint, outband.uint):
  e_host.inband = inband
  e_host.outband = outband
  e_host.recount = true

// -> nomor tamunya, 0 kalo tempatnya abis. kejadian 1 dateng kalo udah nyambung, 2 kalo gagal
def enet_connect.int(address.str, channels.int, value.uint):
  p.int = 0
  for i in range(1, e_host.peers):
    if p is 0 and e_peer[i].state is 0:
      p = i
  if p is 0:
    return 0
  if channels > e_host.channels:
    channels = e_host.channels
  if cut(address, 1, 10) is "localhost:":
    address = "127.0.0.1:" + cut(address, 11)
  e_open(p, address, channels)
  e_peer[p].state = 1
  e_peer[p].connect = random(1, 2147483647)
  e_peer[p].window = e_window(e_host.outband, 0)
  e_queue(p, 130, 255, char(p - 1, 2) + char(e_peer[p].insess) + char(e_peer[p].outsess) + char(e_peer[p].mtu, 4) + char(e_peer[p].window, 4) + char(channels, 4) + char(e_host.inband, 4) + char(e_host.outband, 4) + char(5000, 4) + char(2, 4) + char(2, 4) + char(e_peer[p].connect, 4) + char(value, 4), 0, true)
  return p

def enet_send.bool(p.int, chan.int, data.str, flag.int):
  c.int = 0
  most.int = 0
  count.int = 0
  start.int = 0
  kind.int = 136
  i.int = 0
  first.bool = true
  rest.str = ""
  if p < 1 or p > e_host.peers:
    return false
  if e_peer[p].state isnot 5 or chan < 0 or chan >= e_peer[p].channels:
    return false
  c = e_at(p, chan)
  most = e_peer[p].mtu - 28 - e_front()
  if e_host.checksum:
    most -= 4
  if data.size > most:
    count = (data.size + most - 1) / most
    if e_pool.outused + count > 30000:
      return false
    start = (e_chan[c].outrsn + 1) & 65535
    if (flag & 9) is 8 and e_chan[c].outusn < 65535:
      kind = 12
      start = e_chan[c].outusn + 1
    for i in range(1, count):
      rest = cutbyte(data, (i - 1) * most + 1, most)
      e_queue(p, kind, chan, char(start, 2) + char(rest.size, 2) + char(count, 4) + char(i - 1, 4) + char(data.size, 4) + char((i - 1) * most, 4) + rest, rest.size, first)
      first = false
    return true
  if (flag & 3) is 2:
    kind = 73
  elif (flag & 1) is 1 or e_chan[c].outusn >= 65535:
    kind = 134
  else:
    kind = 7
  return e_queue(p, kind, chan, char(data.size, 2) + data, data.size, true)

def enet_broadcast(chan.int, data.str, flag.int):
  for p in range(1, e_host.peers):
    if e_peer[p].state is 5:
      enet_send(p, chan, data, flag)

// putus baik-baik: kejadian 2 dateng kalo di sana udah tau
def enet_disconnect(p.int, value.uint):
  s.int = e_peer[p].state
  if s is 0 or s >= 7:
    return
  e_forget(p)
  e_clear(p)
  if s is 5 or s is 6:
    e_host.recount = true
    e_queue(p, 132, 255, char(value, 4), 0, true)
    e_peer[p].state = 7
  else:
    e_queue(p, 68, 255, char(value, 4), 0, true)
    e_flush_peer(p, false)
    e_reset(p)

// putus sesudah semua pesannya nyampe
def enet_disconnect_later(p.int, value.uint):
  q.int = p * 3 - 2
  if e_peer[p].state is 5 and e_list[q].head + e_list[q + 1].head + e_list[q + 2].head > 0:
    e_peer[p].state = 6
    e_peer[p].value = value
  else:
    enet_disconnect(p, value)

// putus sekarang juga, ga ada kejadiannya
def enet_disconnect_now(p.int, value.uint):
  if e_peer[p].state is 0:
    return
  e_forget(p)
  if e_peer[p].state isnot 9 and e_peer[p].state isnot 7:
    e_clear(p)
    e_queue(p, 68, 255, char(value, 4), 0, true)
    e_flush_peer(p, false)
  e_reset(p)

def enet_reset(p.int):
  e_forget(p)
  e_reset(p)

def enet_timeout(p.int, tries.int, least.int, most.int):
  e_peer[p].tries = tries
  e_peer[p].minout = least
  e_peer[p].maxout = most

def enet_ping_every(p.int, ms.int):
  e_peer[p].ping = ms

def enet_throttle(p.int, interval.int, accel.int, decel.int):
  e_peer[p].interval = interval
  e_peer[p].accel = accel
  e_peer[p].decel = decel
  e_queue(p, 139, 255, char(interval, 4) + char(accel, 4) + char(decel, 4), 0, true)

def enet_address.str(p.int):
  return e_peer[p].address

def enet_rtt.int(p.int):
  return e_peer[p].rtt

def enet_connected.bool(p.int):
  if e_peer[p].state is 5:
    return true
  return false

def e_take.int():
  i.int = e_host.first
  enet.kind = e_in[i].kind
  enet.peer = e_in[i].peer
  enet.channel = e_in[i].chan
  enet.data = e_in[i].data
  enet.value = e_in[i].value
  e_host.first = e_in[i].next
  if e_host.first is 0:
    e_host.last = 0
  e_in_free(i)
  if enet.kind is 2 and e_peer[enet.peer].state is 9:
    e_reset(enet.peer)
  return enet.kind

// kejadian berikutnya, nunggunya paling lama ms -> 0 = ga ada, 1 = nyambung, 2 = putus, 3 = pesan
def enet_service.int(ms.int):
  stop.int = 0
  wait.int = 0
  got.int = 0
  d.str = ""
  if e_host.first > 0:
    return e_take()
  stop = time() + 1 + ms
  while true:
    e_flush_all(true)
    if e_host.first > 0:
      return e_take()
    wait = stop
    if e_host.due < wait:
      wait = e_host.due
    wait -= e_host.now
    if wait < 0:
      wait = 0
    // semua yang udah dateng diterima dulu dan langsung dikirimin tanda terima, baru kejadiannya dikasih.
    // kalo kebalik, tanda terimanya nungguin programnya dan jaringannya jadi keliatan lambat
    got = 0
    while got < 256 and e_pool.inused < 16384:
      d = recv(e_host.sock, wait)
      if d is null:
        break
      e_host.now = time() + 1
      e_handle(d, sender())
      wait = 0
      got += 1
    if e_host.first > 0:
      e_flush_all(true)
      return e_take()
    if got is 0 and time() + 1 >= stop:
      enet.kind = 0
      return 0
