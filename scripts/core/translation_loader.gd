class_name TranslationLoader
## Loads localization CSVs at runtime into TranslationServer.
##
## The editor's CSV importer does not reliably produce .translation
## files in headless CI (only .md5 stubs were generated), so the
## game parses localization/*.csv itself. This keeps tr() working
## in every build without depending on the import cache.
##
## CSV format: header row "keys,<locale>", then "key,value" rows.
## Values may be quoted and contain commas.

const FILES: Array[String] = [
	"res://localization/en.csv",
	"res://localization/bn.csv",
]


static func load_all() -> void:
	for path in FILES:
		var translation := _load_csv(path)
		if translation != null:
			TranslationServer.add_translation(translation)


static func _load_csv(path: String) -> Translation:
	if not FileAccess.file_exists(path):
		push_warning("TranslationLoader: missing %s" % path)
		return null
	var rows := _parse_csv(FileAccess.get_file_as_string(path))
	if rows.is_empty():
		push_warning("TranslationLoader: empty CSV %s" % path)
		return null
	var header: Array = rows[0]
	if header.size() < 2 or str(header[0]).strip_edges() != "keys":
		push_warning("TranslationLoader: bad header in %s" % path)
		return null
	var translation := Translation.new()
	translation.locale = str(header[1]).strip_edges()
	for row in rows.slice(1):
		if row.size() < 2:
			continue
		var key := str(row[0]).strip_edges()
		if key != "":
			translation.add_message(key, str(row[1]), "")
	return translation


## Minimal RFC-4180 CSV parser: handles quoted fields, embedded
## commas, escaped double-quotes and CRLF line endings.
static func _parse_csv(text: String) -> Array:
	var rows: Array = []
	var row: Array = []
	var field := ""
	var in_quotes := false
	var i := 0
	while i < text.length():
		var ch := text[i]
		if in_quotes:
			if ch == "\"":
				if i + 1 < text.length() and text[i + 1] == "\"":
					field += "\""
					i += 1
				else:
					in_quotes = false
			else:
				field += ch
		elif ch == "\"":
			in_quotes = true
		elif ch == ",":
			row.append(field)
			field = ""
		elif ch == "\n" or ch == "\r":
			row.append(field)
			field = ""
			if not row.is_empty():
				rows.append(row)
			row = []
			if ch == "\r" and i + 1 < text.length() and text[i + 1] == "\n":
				i += 1
		else:
			field += ch
		i += 1
	if field != "" or not row.is_empty():
		row.append(field)
		rows.append(row)
	return rows
