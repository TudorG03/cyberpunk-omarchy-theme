// Workspace slot (1-10) to Night City district and sub-district.
.pragma library

var list = [
  ["WATSON", "LITTLE CHINA"],
  ["WESTBROOK", "JAPANTOWN"],
  ["CITY CENTER", "CORPO PLAZA"],
  ["HEYWOOD", "THE GLEN"],
  ["SANTO DOMINGO", "ARROYO"],
  ["PACIFICA", "COASTVIEW"],
  ["WATSON", "KABUKI"],
  ["WESTBROOK", "CHARTER HILL"],
  ["DOGTOWN", "COMBAT ZONE"],
  ["BADLANDS", "ROCKY RIDGE"]
]

function forWorkspace(id) {
  if (!id || id < 1) return ["NIGHT CITY", "UNKNOWN SECTOR"]
  return list[(id - 1) % 10]
}
