// Separate process so CPU and peak RSS exclude clients. Count HTTP/1.1 bytes
// on both sides of each exchange once, including framing and headers.
import { listen } from '../server/main.mjs'

const { server, url } = await listen({ book:[2000,1000], ip:[4000,2000] })
const sockets = new Set()
let closed = 0
server.on('connection', socket => {
  sockets.add(socket)
  socket.on('close', () => {
    closed += socket.bytesRead + socket.bytesWritten
    sockets.delete(socket)
  })
})
process.on('message', () => {
  const cpu = process.cpuUsage()
  let bytes = closed
  for (const socket of sockets) bytes += socket.bytesRead + socket.bytesWritten
  process.send({ cpu: cpu.user + cpu.system, peakKiB: process.resourceUsage().maxRSS, bytes })
})
process.on('disconnect', () => process.exit())
process.send(url)
