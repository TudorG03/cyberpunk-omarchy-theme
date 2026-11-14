// The game's item tiers, earned by how often an app gets launched.
.pragma library

var TIERS = [
  { name: "COMMON", color: "#9a9590", min: 0 },
  { name: "UNCOMMON", color: "#3df5a0", min: 1 },
  { name: "RARE", color: "#3d9bff", min: 4 },
  { name: "EPIC", color: "#c45aff", min: 12 },
  { name: "LEGENDARY", color: "#ffb21a", min: 30 }
]

function of(count) {
  var tier = TIERS[0]
  for (var i = 0; i < TIERS.length; i++) if ((count || 0) >= TIERS[i].min) tier = TIERS[i]
  return tier
}
