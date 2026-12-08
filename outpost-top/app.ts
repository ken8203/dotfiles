import { execFile } from "node:child_process"
import { createChart, drawBox, drawMeter, type Frame, inset, Listbox, type Rect, runApp, split, text, truncate } from "tui"

const REFRESH = 5000
const HISTORY = 120

interface Agent {
  name: string
  up: string
  idle: string
  status: string
  dir: string
}

interface Host {
  name: string
  disk: string
  status: string
  type: string
  uptime: string
  cpu: number
  vcpus: number
  load: string
  memUsed: number
  memTotal: number
  idleStop: string
  agents: Agent[]
  cpuHistory: number[]
  loadHistory: number[]
}

let hosts: Host[] = []
let error = ""
let updated = ""
let fetching = false

function run(args: string[]): Promise<string> {
  return new Promise((resolve, reject) => {
    execFile("outpost", args, { timeout: 15000 }, (err, stdout, stderr) => {
      if (err) reject(new Error(stderr.trim() || err.message))
      else resolve(stdout)
    })
  })
}

function field(out: string, key: string) {
  const line = out.split("\n").find((l) => l.startsWith(key))
  return line ? line.slice(key.length).trim() : ""
}

function parseStatus(disk: string, out: string, prev: Host | undefined): Host {
  const [cpu = "0", , vcpus = "0"] = field(out, "CPU").split(/\s+/)
  const mem = field(out, "Memory").split(/\s+/)
  const lines = out.split("\n")
  const head = lines.findIndex((l) => l.startsWith("AGENT"))
  const agents =
    head < 0
      ? []
      : lines
          .slice(head + 1)
          .filter((l) => l.trim())
          .map((l) => {
            const [name = "", up = "", idle = "", status = "", ...dir] = l.trim().split(/\s+/)
            return { name, up, idle, status, dir: dir.join(" ").replace("/home/outpost/code/", "") }
          })
  const load = field(out, "Load")
  const h: Host = {
    name: disk ? `outpost-${disk}` : "outpost",
    disk,
    status: field(out, "Status") || "unknown",
    type: field(out, "Type"),
    uptime: field(out, "Uptime"),
    cpu: Number.parseFloat(cpu) || 0,
    vcpus: Number.parseInt(vcpus, 10) || 0,
    load,
    memUsed: Number.parseFloat(mem[0] ?? "") || 0,
    memTotal: Number.parseFloat(mem[3] ?? "") || 0,
    idleStop: field(out, "Idle stop").replace(" unless used", ""),
    agents,
    cpuHistory: prev?.cpuHistory ?? [],
    loadHistory: prev?.loadHistory ?? [],
  }
  if (h.status === "running") {
    h.cpuHistory = [...h.cpuHistory, h.cpu].slice(-HISTORY)
    h.loadHistory = [...h.loadHistory, Number.parseFloat(load) || 0].slice(-HISTORY)
  }
  return h
}

async function refresh() {
  if (fetching) return
  fetching = true
  app.redraw()
  try {
    const disks = (await run(["list"]))
      .split("\n")
      .slice(1)
      .filter((l) => l.trim())
      .map((l) => {
        const cols = l.trim().split(/\s+/)
        return { disk: cols[0] === "-" ? "" : (cols[0] ?? ""), instance: cols.at(-1) }
      })
    hosts = await Promise.all(
      disks.map(async ({ disk, instance }) => {
        const prev = hosts.find((h) => h.disk === disk)
        if (instance === "-") return parseStatus(disk, "Status released", prev)
        try {
          return parseStatus(disk, await run(disk ? ["status", disk] : ["status"]), prev)
        } catch {
          return parseStatus(disk, "Status unreachable", prev)
        }
      }),
    )
    error = ""
    // toLocaleTimeString needs ICU data the native build doesn't carry.
    updated = new Date().toTimeString().slice(0, 8)
  } catch (e) {
    error = e instanceof Error ? e.message : String(e)
  }
  fetching = false
  app.redraw()
}

const CARD_WIDTH = 46
const CARD_ROWS = 12
const SIDEBAR = 30
const CPU = "#52a8ff"
const LOAD = "#ffb224"

let selected = ""

function tone(frame: Frame, share: number) {
  return share >= 0.85 ? frame.theme.destructive : share >= 0.6 ? frame.theme.warning : frame.theme.success
}

function loadShare(h: Host) {
  return (Number.parseFloat(h.load) || 0) / (h.vcpus || 1)
}

function padded(values: number[]) {
  return [...Array<number>(HISTORY - values.length).fill(Number.NaN), ...values]
}

function gauge(frame: Frame, x: number, y: number, columns: number, label: string, share: number, value: string) {
  text(frame, x, y, label, frame.theme.muted)
  const bar = columns - label.length - value.length - 2
  drawMeter(frame, { x: x + label.length + 1, y, columns: bar, rows: 1 }, Math.min(1, share), { style: tone(frame, share) })
  text(frame, x + columns - value.length, y, value, tone(frame, share))
}

function drawCard(frame: Frame, rect: Rect, h: Host) {
  const hot = Math.max(h.cpu / 100, loadShare(h), h.memTotal ? h.memUsed / h.memTotal : 0)
  const inside = drawBox(frame.cells, rect, {
    border: "rounded",
    style: frame.styles.style(hot >= 0.85 ? frame.theme.destructive : frame.theme.border),
    title: ` ${h.name} `,
    titleStyle: frame.styles.style(frame.theme.heading),
  })
  const box = inset(inside, [0, 1])
  const { theme } = frame
  const stop = `idle stop ${h.idleStop}`
  text(frame, box.x, box.y, truncate(`${h.type} · up ${h.uptime}`, box.columns - stop.length - 1), theme.muted)
  text(frame, box.x + box.columns - stop.length, box.y, stop, theme.muted)

  const half = (box.columns - 2) >> 1
  const mem = h.memTotal ? h.memUsed / h.memTotal : 0
  gauge(frame, box.x, box.y + 1, half, "CPU", h.cpu / 100, `${h.cpu}%`)
  gauge(frame, box.x + half + 2, box.y + 1, box.columns - half - 2, "Mem", mem, `${Math.round(mem * 100)}%`)
  const load = `load ${h.load} / ${h.vcpus} vCPU`
  text(frame, box.x, box.y + 2, truncate(load, box.columns - 16), tone(frame, loadShare(h)))
  const legend = box.x + box.columns - 14
  text(frame, legend, box.y + 2, "━ cpu", { fg: CPU })
  text(frame, legend + 7, box.y + 2, "━ load", { fg: LOAD })

  const shown = Math.min(h.agents.length, Math.max(1, box.rows - 8))
  const chartRows = box.rows - 4 - shown - (h.agents.length > shown ? 1 : 0)
  // A chart keeps its pixels between draws, so a reused one leaves the old line behind.
  createChart().draw(frame, { x: box.x, y: box.y + 3, columns: box.columns, rows: chartRows }, {
    series: [
      { values: padded(h.cpuHistory), style: { fg: CPU } },
      { values: padded(h.loadHistory.map((l) => (l / (h.vcpus || 1)) * 100)), style: { fg: LOAD } },
    ],
    min: 0,
    max: Math.max(100, ...h.loadHistory.map((l) => (l / (h.vcpus || 1)) * 100)),
    format: (v) => `${Math.round(v)}%`,
  })

  let y = box.y + 4 + chartRows
  if (!h.agents.length) text(frame, box.x, y, "no agents", theme.muted)
  for (const a of h.agents.slice(0, shown)) {
    const busy = a.status === "busy"
    text(frame, box.x, y, busy ? "●" : "○", busy ? theme.warning : theme.muted)
    const meta = `${a.status} ${a.up.padStart(6)}`
    text(frame, box.x + 2, y, truncate(a.dir, box.columns - meta.length - 3), busy ? undefined : theme.muted)
    text(frame, box.x + box.columns - meta.length, y, meta, theme.muted)
    y++
  }
  if (h.agents.length > shown) text(frame, box.x, y, `+${h.agents.length - shown} more`, theme.muted)
}

function label(h: Host) {
  const name = h.disk || "outpost"
  if (h.status !== "running") return `○ ${name}  ${h.status}`
  const busy = h.agents.filter((a) => a.status === "busy").length
  return `● ${name.padEnd(12)} ${String(h.cpu).padStart(3)}%${busy ? ` ${busy}⚡` : ""}`
}

function drawSidebar(frame: Frame, rect: Rect) {
  const inside = drawBox(frame.cells, rect, {
    border: "rounded",
    style: frame.styles.style(frame.theme.border),
    title: " hosts ",
    titleStyle: frame.styles.style(frame.theme.heading),
  })
  const items = [{ value: "", label: "All running" }, ...hosts.map((h) => ({ value: h.name, label: label(h) }))]
  Listbox.Root(
    frame,
    { id: "hosts", label: "Hosts", items, value: selected, activation: "automatic", onValueChange: (v) => (selected = v) },
    (root) => Listbox.Content(root, inset(inside, [0, 1])),
  )
}

function drawGrid(frame: Frame, rect: Rect) {
  const running = hosts.filter((h) => h.status === "running")
  if (!running.length) {
    text(frame, rect.x + 1, rect.y, hosts.length ? "No outpost host is running." : "", frame.theme.muted)
    return
  }
  const across = Math.max(1, Math.floor(rect.columns / CARD_WIDTH))
  const down = Math.max(1, Math.floor(rect.rows / CARD_ROWS))
  const width = Math.floor(rect.columns / Math.min(across, running.length))
  const height = running.length <= across ? rect.rows : Math.floor(rect.rows / Math.min(down, Math.ceil(running.length / across)))
  const fit = across * down
  running.slice(0, fit).forEach((h, i) => {
    drawCard(frame, { x: rect.x + (i % across) * width, y: rect.y + Math.floor(i / across) * height, columns: width, rows: height }, h)
  })
  if (running.length > fit) {
    const more = ` +${running.length - fit} more · pick one in hosts `
    text(frame, rect.x + rect.columns - more.length - 1, rect.y + rect.rows - 1, more, frame.theme.warning)
  }
}

function view(frame: Frame) {
  const { theme } = frame
  const [header, body, footer] = split(frame.rect, "rows", [1, -1, 1])
  let x = text(frame, 1, header.y, "Outpost", theme.primary)
  x = text(frame, x + 2, header.y, updated ? `updated ${updated}` : "loading…", theme.muted)
  if (fetching) text(frame, x + 1, header.y, "↻", theme.info)
  if (error) text(frame, x + 4, header.y, truncate(error, frame.rect.columns - x - 5), theme.destructive)
  text(frame, 1, footer.y, "↑↓ pick host · r refresh · q/esc quit", theme.muted)

  const [side, main] = split(body, "columns", [SIDEBAR, -1])
  drawSidebar(frame, side)
  const host = hosts.find((h) => h.name === selected)
  if (!host) drawGrid(frame, main)
  else if (host.status === "running") drawCard(frame, main, host)
  else text(frame, main.x + 1, main.y, `${host.name} is ${host.status}; run outpost-up ${host.disk}`, theme.muted)
}

const app = runApp({
  view,
  keys: (key) => {
    if (key.name === "escape") app.stop()
    else if (key.name !== "char") return false
    else if (key.text === "q") app.stop()
    else if (key.text === "r") void refresh()
    else return false
    return true
  },
})

void refresh()
const timer = setInterval(refresh, REFRESH)
await app.done()
clearInterval(timer)
