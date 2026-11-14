// Night City radio stations; each media player tunes to one by its name.
.pragma library

var LIST = [
  "88.9 PACIFIC DREAMS", "89.3 RADIO VEXELSTROM", "89.7 GROWL FM", "91.9 ROYAL BLUE RADIO",
  "92.9 NIGHT FM", "95.2 SAMIZDAT RADIO", "96.1 RITUAL FM", "98.7 BODY HEAT RADIO",
  "99.9 IMPULSE", "101.9 THE DIRGE", "103.5 RADIO PEBKAC", "107.3 MORRO ROCK RADIO"
]

function forName(name) {
  var h = 0
  name = String(name || "")
  for (var i = 0; i < name.length; i++) h = (h * 31 + name.charCodeAt(i)) % 9973
  return LIST[h % LIST.length]
}
