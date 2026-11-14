.pragma library

// Integer maths in hex, binary and octal: "0xff + 0x10", "255 in hex", "1 << 12", "0b1010 & 0xc", "hex 4096".
// Precedence follows C: | below xor below & below shifts below + - below * / % below ** below unary - ~.
// "^" is xor next to a 0x, 0b or 0o literal and a power otherwise, so "2^10 in hex" still means 1024.
// Whole numbers up to 2^53 work exactly; a negative result shows as 32-bit two's complement in the other bases.

var BASES = { hex: 16, hexadecimal: 16, bin: 2, binary: 2, oct: 8, octal: 8, dec: 10, decimal: 10 }
var WORDS = { and: "&", or: "|", xor: "xor", not: "~", shl: "<<", shr: ">>", mod: "%" }
var TWO32 = 4294967296

function tokenize(text) {
  var tokens = []
  var pattern = /^\s*(0x[0-9a-f_]+|0b[01_]+|0o[0-7_]+|\d[\d_]*|\*\*|<<|>>|[&|^~+\-*\/%()]|[a-z]+)/
  var rest = text
  while (!/^\s*$/.test(rest)) {
    var match = rest.match(pattern)
    if (!match) return null
    rest = rest.slice(match[0].length)
    var token = match[1]
    if (/^[a-z]+$/.test(token)) {
      if (!WORDS.hasOwnProperty(token)) return null
      token = WORDS[token]
    }
    tokens.push(token)
  }
  return tokens
}

function literal(token) {
  var clean = token.replace(/_/g, "")
  var prefix = clean.slice(0, 2)
  if (prefix === "0x") return { value: parseInt(clean.slice(2), 16), base: 16 }
  if (prefix === "0b") return { value: parseInt(clean.slice(2), 2), base: 2 }
  if (prefix === "0o") return { value: parseInt(clean.slice(2), 8), base: 8 }
  return { value: parseInt(clean, 10), base: 10 }
}

// JavaScript's own bitwise operators stop at 32 bits, so larger numbers go a half at a time.
function bitwise(op, a, b) {
  if (op === "xor") op = "^"
  if (a >= -2147483648 && a <= 2147483647 && b >= -2147483648 && b <= 2147483647) {
    return op === "&" ? a & b : op === "|" ? a | b : a ^ b
  }
  if (a < 0 || b < 0) throw new Error("negative wide bitwise")
  var high = [Math.floor(a / TWO32), Math.floor(b / TWO32)]
  var low = [a % TWO32, b % TWO32]
  function apply(x, y) { return (op === "&" ? x & y : op === "|" ? x | y : x ^ y) >>> 0 }
  return apply(high[0], high[1]) * TWO32 + apply(low[0], low[1])
}

function parse(tokens) {
  var at = 0
  var firstBase = 0
  var or

  function binary(next, ops, apply) {
    return function() {
      var value = next()
      while (ops.indexOf(tokens[at]) >= 0) {
        var op = tokens[at++]
        value = apply(op, value, next())
      }
      return value
    }
  }

  function atom() {
    var token = tokens[at++]
    if (token === "(") {
      var value = or()
      if (tokens[at++] !== ")") throw new Error("unbalanced")
      return value
    }
    if (token === undefined || !/^\d/.test(token)) throw new Error("number expected")
    var parsed = literal(token)
    if (!firstBase) firstBase = parsed.base
    return parsed.value
  }

  function unary() {
    if (tokens[at] === "-") { at++; return -unary() }
    if (tokens[at] === "~") { at++; return ~unary() }
    return atom()
  }

  function power() {
    var base = unary()
    if (tokens[at] !== "**") return base
    at++
    return Math.pow(base, power())
  }

  var multiplicative = binary(power, ["*", "/", "%"], function(op, a, b) {
    if (op === "*") return a * b
    if (b === 0) throw new Error("division by zero")
    return op === "/" ? Math.trunc(a / b) : a % b
  })
  var additive = binary(multiplicative, ["+", "-"], function(op, a, b) { return op === "+" ? a + b : a - b })
  var shift = binary(additive, ["<<", ">>"], function(op, a, b) {
    if (b < 0 || b > 63) throw new Error("bad shift")
    return op === "<<" ? a * Math.pow(2, b) : Math.floor(a / Math.pow(2, b))
  })
  var and = binary(shift, ["&"], bitwise)
  var xor = binary(and, ["xor"], bitwise)
  or = binary(xor, ["|"], bitwise)

  var result = or()
  if (at !== tokens.length) throw new Error("trailing input")
  return { value: result, firstBase: firstBase }
}

function digits(value, base) {
  if (value < 0 && value >= -2147483648 && base !== 10) value += TWO32
  if (value < 0) return "-" + digits(-value, base)
  return value.toString(base).toUpperCase()
}

function grouped(text, size) {
  var sign = text.charAt(0) === "-" ? "-" : ""
  var body = sign ? text.slice(1) : text
  var parts = []
  for (var end = body.length; end > 0; end -= size) parts.unshift(body.slice(Math.max(0, end - size), end))
  return sign + parts.join(" ")
}

function format(value, base) {
  if (base === 16) { var hex = digits(value, 16); return { label: "Hex", text: "0x" + grouped(hex, 4), value: "0x" + hex } }
  if (base === 2) { var bin = digits(value, 2); return { label: "Binary", text: "0b" + grouped(bin, 4), value: "0b" + bin } }
  if (base === 8) { var oct = digits(value, 8); return { label: "Octal", text: "0o" + oct, value: "0o" + oct } }
  return { label: "Decimal", text: String(value).replace(/\B(?=(\d{3})+(?!\d))/g, ","), value: String(value) }
}

// Returns { expression, value, results: [main, ...others], twosComplement } or null.
function evaluate(text) {
  var input = String(text).trim().toLowerCase()
  var target = 0
  var match = input.match(/^(.*\S)\s+(?:in|to|as)\s+([a-z]+)$/)
  if (match && BASES.hasOwnProperty(match[2])) {
    input = match[1]
    target = BASES[match[2]]
  } else {
    match = input.match(/^([a-z]+)\s+(.+)$/)
    if (match && BASES.hasOwnProperty(match[1])) {
      input = match[2]
      target = BASES[match[1]]
    }
  }

  var tokens = tokenize(input)
  if (!tokens || tokens.length === 0) return null
  var prefixed = tokens.some(function(token) { return /^0[xbo]/.test(token) })
  tokens = tokens.map(function(token) { return token === "^" ? (prefixed ? "xor" : "**") : token })
  var bitOps = tokens.some(function(token) { return /^(<<|>>|&|\||xor|~)$/.test(token) })
  // Plain decimal sums belong to the ordinary calculator.
  if (!target && !prefixed && !bitOps) return null

  var parsed
  try {
    parsed = parse(tokens)
  } catch (error) {
    return null
  }
  var value = parsed.value
  if (!isFinite(value) || Math.abs(value) > Number.MAX_SAFE_INTEGER) return null

  // Without a target, a lone literal converts to decimal, and a sum answers in the base it was written in.
  var main = target || (tokens.length === 1 ? (parsed.firstBase === 10 ? 16 : 10) : parsed.firstBase)
  var order = [main].concat([16, 10, 2, 8].filter(function(base) { return base !== main }))
  return {
    expression: text.trim(),
    value: value,
    results: order.map(function(base) { return format(value, base) }),
    twosComplement: value < 0 && value >= -2147483648
  }
}
