"""Lists what is in a build's .zip, for the small updates: a game that is a bit older gets
only the files that changed out of the .zip on the internet, instead of all of it.

    python tools/list_files.py Builds/0.26.1.zip

makes Builds/0.26.1.json. It goes online next to the .zip, and belongs to that very .zip:
for each file it says its sum, its size, and where in the .zip it is.

    python tools/list_files.py --changes Builds/0.26.json Builds/0.26.1.json

only says how much somebody with the first one gets to have the second."""
import concurrent.futures, hashlib, json, os, sys, zipfile


def piece(path, entry):
    """Of one file: [sum, size, where its data starts in the .zip, size in there, whether it is packed, crc]"""
    with open(path, "rb") as raw:
        raw.seek(entry.header_offset)
        head = raw.read(30)
        if head[:4] != b"PK\x03\x04" or entry.compress_type not in (zipfile.ZIP_STORED, zipfile.ZIP_DEFLATED):
            raise SystemExit("The .zip isn't as expected at " + entry.filename)
        at = entry.header_offset + 30 + int.from_bytes(head[26:28], "little") + int.from_bytes(head[28:30], "little")
    with zipfile.ZipFile(path) as whole, whole.open(entry) as file:
        total = hashlib.sha256()
        while part := file.read(1 << 20):
            total.update(part)
    return [total.hexdigest(), entry.file_size, at, entry.compress_size, int(entry.compress_type == zipfile.ZIP_DEFLATED), entry.CRC]


if sys.argv[1] == "--changes":
    old, new = (json.load(open(path, encoding="utf-8"))["files"] for path in sys.argv[2:4])
    changed = [name for name, about in new.items() if name not in old or old[name][0] != about[0]]
    print("Changed since the version before: %d files, %.1f MB to get." % (len(changed), sum(new[name][3] for name in changed) / 1e6))
    raise SystemExit

path = sys.argv[1]
with zipfile.ZipFile(path) as whole:
    entries = [entry for entry in whole.infolist() if not entry.is_dir() and not entry.filename.endswith("\\")]
with concurrent.futures.ThreadPoolExecutor(4) as crew:
    pieces = list(crew.map(lambda entry: piece(path, entry), entries))
# Everything in there is in one folder, which carries the version's name.
files = {entry.filename.replace("\\", "/").split("/", 1)[1]: one for entry, one in zip(entries, pieces)}
if not {"SCRAMJET.exe", "project.binary", "data.pak"} <= files.keys():
    raise SystemExit("Files of the game are missing in the .zip.")
to = os.path.splitext(path)[0] + ".json"
with open(to, "w", encoding="utf-8", newline="\n") as out:
    json.dump({"zip": os.path.basename(path), "size": os.path.getsize(path), "files": files}, out, ensure_ascii=False, separators=(",", ":"))
print("%s: %d files, %d KB" % (to, len(files), os.path.getsize(to) // 1024))
