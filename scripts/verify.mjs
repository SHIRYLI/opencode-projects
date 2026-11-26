// Byte-level verification for the built app.asar.
//
// Usage:
//   bun verify.mjs <pristine-extract> <built-extract> <staged-renderer> <install-unpacked> <built-unpacked>
//
// Checks:
//   1. Every file outside out/renderer in the rebuilt asar is byte-identical to the pristine 2.4.2 asar.
//   2. out/renderer in the rebuilt asar is byte-identical to the staged renderer that was packed.
//   3. app.asar.unpacked is byte-identical to the one shipped by the installation.
//
// Exit code 0 means every check passed.

import { createHash } from "node:crypto"
import { existsSync, readdirSync, readFileSync, statSync } from "node:fs"
import { join, relative, sep } from "node:path"

const [pristine, rebuilt, stagedRenderer, installUnpacked, builtUnpacked] = process.argv.slice(2)

if (!pristine || !rebuilt || !stagedRenderer || !installUnpacked || !builtUnpacked) {
  console.error("usage: bun verify.mjs <pristine-extract> <built-extract> <staged-renderer> <install-unpacked> <built-unpacked>")
  process.exit(2)
}

function walk(root) {
  const files = []
  const stack = [root]
  while (stack.length) {
    const dir = stack.pop()
    for (const entry of readdirSync(dir, { withFileTypes: true })) {
      const full = join(dir, entry.name)
      if (entry.isDirectory()) stack.push(full)
      else if (entry.isFile()) files.push(relative(root, full).split(sep).join("/"))
    }
  }
  return files
}

const hashes = new Map()
function hash(file) {
  const cached = hashes.get(file)
  if (cached) return cached
  const value = createHash("sha256").update(readFileSync(file)).digest("hex")
  hashes.set(file, value)
  return value
}

function compare(label, leftRoot, rightRoot, options = {}) {
  const leftStrip = options.leftStrip ?? ""
  const skip = options.skip ?? (() => false)
  const left = walk(leftRoot)
    .filter((item) => !skip(item))
    .filter((item) => !leftStrip || item.startsWith(leftStrip))
    .map((item) => (leftStrip ? item.slice(leftStrip.length) : item))
  const right = walk(rightRoot).filter((item) => !skip(item))
  const rightSet = new Set(right)
  const leftSet = new Set(left)
  const onlyLeft = left.filter((item) => !rightSet.has(item))
  const onlyRight = right.filter((item) => !leftSet.has(item))
  const changed = left.filter((item) => {
    if (!rightSet.has(item)) return false
    const a = join(leftRoot, leftStrip + item)
    const b = join(rightRoot, item)
    return statSync(a).size !== statSync(b).size || hash(a) !== hash(b)
  })
  const differences = onlyLeft.length + onlyRight.length + changed.length
  console.log(
    JSON.stringify(
      {
        check: label,
        compared: left.length,
        onlyInPristine: onlyLeft.slice(0, 10),
        onlyInPristineCount: onlyLeft.length,
        onlyInRebuilt: onlyRight.slice(0, 10),
        onlyInRebuiltCount: onlyRight.length,
        changed: changed.slice(0, 10),
        changedCount: changed.length,
        differences,
      },
      null,
      2,
    ),
  )
  return differences
}

let failures = 0

failures += compare("payload outside out/renderer vs pristine 2.4.2", pristine, rebuilt, {
  skip: (item) => item.startsWith("out/renderer/"),
})

failures += compare("out/renderer vs staged renderer", rebuilt, stagedRenderer, {
  leftStrip: "out/renderer/",
})

if (existsSync(installUnpacked) && existsSync(builtUnpacked)) {
  failures += compare("app.asar.unpacked vs installation", installUnpacked, builtUnpacked)
} else {
  console.log(JSON.stringify({ check: "app.asar.unpacked vs installation", skipped: true, installUnpacked, builtUnpacked }, null, 2))
  failures += 1
}

console.log(`TOTAL_DIFFERENCES=${failures}`)
process.exit(failures === 0 ? 0 : 1)
