#!/usr/bin/env python3
"""Brings AGR players together. Everybody who connects comes to server 1. When that is
full they go to the lowest-numbered one that has a place left, and only when all are full
is another one opened. Those are all in here, and one closes when the last player leaves
it. Whatever a player sends goes to the others through here, so nobody needs to open a
port and nobody learns where the others are. All it writes down is who is banned
everywhere, and the lap times, ghosts and crash logs that players send in.

The first player on a server is its host. When the host leaves, whoever has been there
longest is the next one. Whoever's connection is lost during a race keeps their place in it,
and gets it back with the token they had. Whoever has the key of --key can do what a host can, on every
server, and can take the host's place between two races.

Whatever is said in the chat and starts with a / is a command. The host's count for their
own server. The ones from the console, which is what `agr` next to this talks to, count
for all of them.

    python3 agr_server.py [--host ::] [--port 24680] [--keep FOLDER] [--key FILE]
                          [--console SOCKET]

Control messages are lines of JSON over TCP. Where the ships are comes over UDP on the
same port, as it is out of date a moment later anyway:
    to the server:    8 bytes that say who it is, 1 byte kind, the rest
    from the server:  1 byte kind, the rest
Kind 0 is a ping, which comes straight back. Kind 1 is a report, which goes to everybody
on that server together with the others that came in just then, each as 1 byte who it is
from, 1 byte how many milliseconds it waited here, 2 bytes how long it is, and itself.
It needs nothing but Python 3.8 or newer."""

import argparse
import asyncio
import collections
import hmac
import itertools
import json
import math
import os
import re
import secrets
import socket
import time

PROTOCOL = 2
MOST_SERVERS = 200
MOST_PLAYERS = 32
# Enough for a full server in one house.
MOST_FROM_ONE_PLACE = 40
LONGEST_LINE = 16384
LONGEST_PACKET = 1100
LONGEST_BUNDLE = 1200
# Seconds reports are gathered before they go out together. On a full server that makes
# 2 thousand packets a second out of 30 thousand.
GATHER = 1 / 60
# How much one player may send in a second, and in one go.
LINES_A_SECOND, LINES_AT_ONCE = 20.0, 60.0
PACKETS_A_SECOND, PACKETS_AT_ONCE = 90.0, 180.0
# Seconds without a word after which a player is gone. The game says something every 4,
# but not while it loads a track.
SILENCE = 30.0
# The same in a race, where the others wait for them.
SILENCE_RACING = 10.0
# Seconds a race is kept for when nobody is there any more, but might come back.
HOLD = 60.0
# Seconds somebody gets to say what they want.
FIRST_WORD = 8.0
# Bytes waiting for a player who doesn't take them.
MOST_WAITING = 262144
# Letters in a name and in one line of chat, and lines from one player.
LONGEST_NAME, LONGEST_CHAT = 16, 200
CHATS_A_SECOND, CHATS_AT_ONCE = 1.0, 6.0
# Lines the console shows of before it was opened.
LINES_KEPT = 50
# Lap times sent in, by everybody together, and how many are kept: maps, shapes of one
# map, and players for each of those.
POSTS_A_SECOND, POSTS_AT_ONCE = 10.0, 200.0
MOST_IN_A_POST = 50
MOST_MAPS, MOST_SHAPES, MOST_TIMES = 100, 3, 500
SHORTEST_LAP, LONGEST_LAP = 5.0, 3600.0
# Ghosts sent in: bytes in one, seconds one may take to get here, how many of a player's
# are kept for each map and version of the game, and the bytes for all of them together.
# On the disk even the smallest takes up a whole block.
BIGGEST_GHOST, SLOWEST_GHOST, MOST_GHOSTS, ROOM_FOR_GHOSTS, BLOCK = 2000000, 30.0, 20, 2000000000, 4096
# Ghosts that a player shares go in folders of their own, each under a code that others type
# in. It has no vowels, so that it is never a word, and nothing that looks like something else.
CODE_LETTERS, CODE_LENGTH = "BCDFGHJKMNPQRSTVWXYZ23456789", 4
SHARED_FOLDERS = {"3lap": "3lap", "online": "3lap", "best lap": "lap"}
SHARED_FILE = re.compile(r"([A-Z0-9]{4}) \[.+\]\.ghost")
# Logs of games that crashed: bytes in one, and for all of them together.
BIGGEST_CRASH, ROOM_FOR_CRASHES = 1500000, 500000000
CRASH_AT = re.compile(r"[0-9]{2}\.[0-9]{2}\.[0-9]{2} [0-9]{4}-[0-9]{2}-[0-9]{2}")
GHOST_KINDS = ("3lap", "best lap", "online")
# The best of these can be raced by everybody, this many for each map. Ships are far quicker
# since that version, so older runs don't count.
LEADER_KINDS, LEADERS, FAIR_SINCE = ("3lap", "best lap"), 3, [0, 26]
# Logos that a player shares: bytes in one, and for all of them together. Each has a code of its own
# too, like the ghosts.
BIGGEST_LOGO, ROOM_FOR_LOGOS = 20000, 200000000
LOGO_FILE = re.compile(r"([A-Z0-9]{4}) .+\.logo")
# How often all players together can ask for that, or for a ghost.
LOOKS_A_SECOND, LOOKS_AT_ONCE = 20, 100
GHOST_FILE = re.compile(r"ghost(\d+) \[(\d+)\.(\d\d)\.(\d\d\d)\] (.+)\.ghost")

# Seconds between two looks whether there is a newer version for those in a lobby.
LOOK_EVERY = 3.0

# By what version of the game they are for, and number.
servers = {}
by_token = {}
places = {}
# Who may not come on any server: by address, {name, on}.
bans = {}
# Lap times sent in: by map, by its shape, by player, {name, time, on}.
records = {}
# Bytes that the ghosts take up.
ghost_bytes = 0
# Where the shared ones are, by code.
shared = {}
# The same for the logos, and the bytes that they take up.
logos = {}
logo_bytes = 0
# What the first line of a ghost says, by its path, with the time the file was written.
heads = {}
# Bytes that the crash logs take up.
crash_bytes = 0
# Where those are written down, and what proves that somebody may host anywhere.
kept_in = None
# With --open, ghosts, lap times and crash logs go in folders in there, for whoever runs the server to
# look at. The rest stays in the closed one, as the bans have people's addresses.
open_in = None
OPEN = {"ghosts": "ghosts", "logos": "logos", "crashes": "crashes", "records.json": os.path.join("lap_times", "records.json")}
host_key = None
# Everybody ever here has a number of their own for the console, as those the players see
# start again on each server.
serials = itertools.count(1)
consoles = set()
past = collections.deque(maxlen=LINES_KEPT)


class Allowance:
    """Fills up at a steady rate, and says no when it is empty."""

    def __init__(self, a_second, at_once):
        self.rate, self.most, self.left, self.at = a_second, at_once, at_once, time.monotonic()

    def take(self):
        now = time.monotonic()
        self.left = min(self.most, self.left + (now - self.at) * self.rate)
        self.at = now
        if self.left < 1.0:
            return False
        self.left -= 1.0
        return True


class Player:
    def __init__(self, writer, place):
        self.writer = writer
        self.place = place
        self.id = 0
        self.serial = next(serials)
        self.server = None
        self.about = {}
        self.name = "Player"
        # One sum of all the files of their game, and whether they still have to show the
        # key, as they have none.
        self.files = ""
        self.unproven = False
        # Whether they have the key.
        self.master = False
        # Seconds for each lap of the race under way, or of the last one.
        self.laps = []
        self.token = secrets.token_bytes(8)
        self.address = None
        # Whether their game says goodbye when it leaves, as those after 0.25 do. Only then
        # does silence mean that the connection was lost.
        self.says_bye = False
        # The server they have a place on while they are away.
        self.kept_by = None
        self.heard = time.monotonic()
        self.lines = Allowance(LINES_A_SECOND, LINES_AT_ONCE)
        self.packets = Allowance(PACKETS_A_SECOND, PACKETS_AT_ONCE)
        self.chats = Allowance(CHATS_A_SECOND, CHATS_AT_ONCE)

    def tells_about(self, about, hosts=False):
        self.about = dictionary(about)
        if not hosts:
            # Only those with a host's rights have a say in what the others hear.
            self.about.pop("sync", None)
        self.name = self.about["name"] = clean(self.about.get("name"), LONGEST_NAME) or "Player"

    def tell(self, message):
        if self.writer.is_closing():
            return
        if self.writer.transport.get_write_buffer_size() > MOST_WAITING:
            self.writer.close()
            return
        self.writer.write(json.dumps(message, separators=(",", ":")).encode() + b"\n")


class Server:
    def __init__(self, number, game):
        self.number = number
        self.game = game
        # By number, whoever has been here longest first.
        self.players = {}
        # The number of the one who picks what is raced and flies the bots.
        self.host = 0
        self.settings = {}
        # What the host said to start it, while there is one.
        self.race = None
        # The numbers of those who left during it, which nobody else gets meanwhile.
        self.gone = set()
        # By number, those whose connection was lost during it.
        self.away = {}
        # Who the host doesn't want here: names by address. It goes when the server does.
        self.banned = {}
        # What was raced last.
        self.raced = ""
        self.reports = []

    def report(self, player, data, transport):
        if not self.reports:
            asyncio.get_running_loop().call_later(GATHER, self.pass_on, transport)
        self.reports.append((time.monotonic(), player.id, data))

    def pass_on(self, transport):
        now = time.monotonic()
        bundles = [b"\x01"]
        for at, who, data in self.reports:
            waited = min(int((now - at) * 1000), 255)
            report = bytes((who, waited)) + len(data).to_bytes(2, "little") + data
            if len(bundles[-1]) + len(report) > LONGEST_BUNDLE:
                bundles.append(b"\x01")
            bundles[-1] += report
        self.reports = []
        for player in self.players.values():
            if player.address:
                for bundle in bundles:
                    transport.sendto(bundle, player.address)

    def tell(self, message, but=None):
        for player in list(self.players.values()):
            if player is not but:
                player.tell(message)

    def add(self, player):
        if not self.players:
            # Whoever was in a race here before is gone for good.
            self.race = None
            self.gone.clear()
            self.away.clear()
            self.host = 0
        # Whoever was the last to lose their connection is only in away.
        player.id = next(n for n in range(1, 256) if n not in self.players and n not in self.gone and n not in self.away)
        player.server = self
        self.players[player.id] = player
        by_token[player.token] = player
        self.host = self.host or player.id

    def take_back(self, player, was):
        """Somebody who was away has their place again."""
        del self.away[was.id]
        self.gone.discard(was.id)
        player.id, player.laps, player.server = was.id, was.laps, self
        if not self.players:
            self.host = was.id
        self.players[player.id] = player
        by_token[player.token] = player

    def note(self, text, but=None):
        """Something the players should know that nobody of them said."""
        self.tell({"is": "note", "text": text}, but)

    def has_rights(self, player):
        return player.id == self.host or player.master

    def has_place(self):
        return len(self.players) + len(self.away) < MOST_PLAYERS and len(self.players) + len(self.gone) < 255

    def next_host(self):
        """The one who has been here longest. During a race that is one of those who
        have it in front of them, as the bots have to be flown on."""
        longest = list(self.players.values())
        racing = [player for player in longest if player.about.get("racing") is True] if self.race is not None else []
        self.host = (racing or longest)[0].id
        self.tell({"is": "host", "id": self.host})


def dictionary(value):
    return value if isinstance(value, dict) else {}


def clean(text, longest):
    """Only letters that show, so that nobody can mess up the chat or the console."""
    return "".join(letter for letter in text if letter.isprintable()).strip()[:longest].strip() if isinstance(text, str) else ""


def find_place(game, place):
    """The lowest-numbered server with a place left, or a new one when all are full. A
    different version of the game has servers of its own, as those two can't race. A
    server whose host banned the player is as good as full."""
    own = sorted((server for server in servers.values() if server.game == game), key=lambda server: server.number)
    for server in own:
        if server.has_place() and place not in server.banned:
            return server
    if len(servers) >= MOST_SERVERS:
        return None
    taken = {server.number for server in own}
    server = Server(next(n for n in itertools.count(1) if n not in taken), game)
    servers[game, server.number] = server
    return server


def was_here(player, message):
    """The one who lost their connection and is back now, if the race is still on."""
    try:
        token = bytes.fromhex(message.get("back"))
    except (TypeError, ValueError):
        return None
    before = by_token.get(token)
    if before is not None and before.server is not None and before.server.race is not None:
        # That one's line is dead, only nobody has noticed yet.
        leave(before, "lost the connection", True)
        before.writer.close()
    for server in servers.values():
        for was in server.away.values():
            if hmac.compare_digest(was.token, token) and server.game == str(message.get("game", ""))[:64] and player.place not in server.banned:
                return was
    return None


def enter(player, message):
    """The first message. Returns why not, if the player can't come in."""
    if message.get("protocol") != PROTOCOL:
        return "version"
    if player.place in bans:
        return "barred"
    if message.get("do") == "lap times":
        return take_times(message)
    if message.get("do") != "play":
        return "nonsense"
    player.files = clean(message.get("files"), 64)
    known = newest()
    if known and not fits(player, known):
        # Another version, or somebody changed a file. The project itself isn't a build and
        # has no files to show, so it says that with "", and needs the key.
        if message.get("files") != "" or not host_key:
            return "version"
        player.unproven = True
    player.says_bye = isinstance(message.get("back"), str)
    was = was_here(player, message)
    server = was.kept_by if was else find_place(str(message.get("game", ""))[:64], player.place)
    if server is None:
        return "busy"
    if not server.players and not was:
        server.settings = dictionary(message.get("settings"))
    player.tells_about(message.get("about"))
    if was:
        server.take_back(player, was)
    else:
        server.add(player)
    log(server, "%s %s" % (player.name, "is back" if was else "came"))
    player.tell({"is": "in", "back": was is not None, "away": {str(n): other.about for n, other in server.away.items()}, "server": server.number, "you": player.id, "host": server.host, "token": player.token.hex(), "settings": server.settings, "race": server.race,
                 "players": {str(n): other.about for n, other in server.players.items()}})
    server.tell({"is": "joined", "id": player.id, "about": player.about}, player)
    return ""


def follow(player, message):
    """Everything after that."""
    server = player.server
    hosts = server.has_rights(player)
    do = message.get("do")
    if do == "bye":
        leave(player)
    elif do == "say":
        said = {"is": "said", "from": player.id, "what": dictionary(message.get("what"))}
        to = message.get("to")
        if to is None:
            server.tell(said, player)
        elif isinstance(to, int) and to in server.players:
            server.players[to].tell(said)
    elif do == "chat":
        chat(player, clean(message.get("text"), LONGEST_CHAT))
    elif do == "lap":
        seconds = lap_time(message.get("time"))
        if seconds and message.get("number") == len(player.laps) + 1:
            player.laps.append(seconds)
    elif do == "prove":
        if host_key and hmac.compare_digest(str(message.get("with")).encode(), hmac.new(host_key, b"agr host " + player.token.hex().encode(), "sha256").hexdigest().encode()):
            player.master = True
            player.unproven = False
            player.tell({"is": "rights"})
    elif do == "about":
        player.tells_about(message.get("about"), hosts)
        server.tell({"is": "about", "id": player.id, "about": player.about}, player)
    elif hosts and do == "settings":
        server.settings = dictionary(message.get("settings"))
        server.tell({"is": "settings", "settings": server.settings}, player)
    elif hosts and do == "start":
        send_out_old(server)
        if player.server is None:
            return
        server.race = dictionary(message.get("race"))
        server.raced = map_name(server.race.get("track"))
        server.gone.clear()
        server.away.clear()
        for other in server.players.values():
            other.laps = []
        server.tell({"is": "start", "race": server.race})
        log(server, "a race starts on %s" % server.raced)
    elif hosts and do == "hurry" and server.host in server.players:
        # Whoever has the key doesn't want to wait for those still loading.
        server.players[server.host].tell({"is": "hurry"})
    elif player.master and do == "claim" and server.race is None and server.host != player.id:
        # Not during a race, as the host's computer flies the bots.
        server.host = player.id
        server.tell({"is": "host", "id": server.host})
        log(server, "%s is the host now" % player.name)
    elif hosts and do == "over":
        server.race = None
        server.gone.clear()
        server.away.clear()
        server.tell({"is": "over"}, player)


def refusal(why):
    return {"is": "refused", "why": why, "version": newest().get("version", "")}


def send_out_old(server):
    """Whoever has another version than the newest one has to get that first. Nobody is
    taken out of a race for it."""
    known = newest()
    if not known or server.race is not None:
        return
    for player in list(server.players.values()):
        if player.files and not fits(player, known):
            player.tell(refusal("version"))
            leave(player, "needs the new version")
            player.writer.close()


async def look_for_newer():
    while True:
        await asyncio.sleep(LOOK_EVERY)
        for server in list(servers.values()):
            send_out_old(server)


def leave(player, how="left", dropped=False):
    """`dropped` is when they never said so. In a race the others then fly their ship on."""
    by_token.pop(player.token, None)
    server = player.server
    if server is None:
        return
    player.server = None
    server.players.pop(player.id, None)
    dropped = dropped and player.says_bye and server.race is not None and player.about.get("racing") is True
    log(server, "%s %s" % (player.name, "lost the connection" if dropped else how))
    if dropped:
        server.away[player.id] = player
        player.kept_by = server
    if not server.players:
        if server.away:
            asyncio.get_running_loop().call_later(HOLD, give_up, server)
        else:
            servers.pop((server.game, server.number), None)
        return
    if server.race is not None:
        server.gone.add(player.id)
    server.tell({"is": "left", "id": player.id, "dropped": dropped})
    if player.id == server.host:
        server.next_host()


def give_up(server):
    """Nobody came back to it."""
    if not server.players and servers.get((server.game, server.number)) is server:
        servers.pop((server.game, server.number))


# --- Chat and commands ---

def chat(player, text):
    if not text:
        return
    if not player.chats.take():
        player.tell({"is": "note", "text": "That's a lot at once. Wait a moment."})
    elif text.startswith("/"):
        answer = command(text[1:], player.server, player)
        if answer:
            player.tell({"is": "note", "text": answer})
    else:
        player.server.tell({"is": "chat", "from": player.id, "text": text})
        log(player.server, "%s: %s" % (player.name, text))


def log(server, text):
    """For the console."""
    line = "%s  [%s]  %s" % (time.strftime("%H:%M"), server.number if server else "all", text)
    past.append(line)
    for console in list(consoles):
        if console.transport.get_write_buffer_size() > MOST_WAITING:
            consoles.discard(console)
            console.close()
        else:
            console.write(line.encode() + b"\n")


def command(text, server=None, asker=None):
    """Does what a command says, and returns what to answer. `server` is the one it was
    said on. From the console it is None, and the command goes for all of them."""
    word, _, rest = text.partition(" ")
    word = {"list": "players", "times": "laps"}.get(word.lower(), word.lower())
    what, who, _says = COMMANDS.get(word, (None, CONSOLE, ""))
    if what is None or who == CONSOLE and server:
        return "There is no /%s. /help shows what there is." % word
    if who == HOST and server and not server.has_rights(asker):
        return "Only the host can do that."
    return what(rest.strip(), server, asker)


def say_help(_rest, server, asker):
    may = [ANYBODY] + ([HOST] if not server or server.has_rights(asker) else []) + ([] if server else [CONSOLE])
    return "\n".join("/%s  %s" % (word, says) for word, (_what, who, says) in COMMANDS.items() if who in may)


def all_servers():
    return sorted(servers.values(), key=lambda server: (server.game, server.number))


def called(server):
    """What the console calls a server. Two versions of the game each have a server 1."""
    more = len({other.game for other in servers.values()}) > 1
    return "Server %d%s" % (server.number, " of version %s" % server.game[:6] if more else "")


def list_players(_rest, server, _asker):
    lines = []
    for one in [server] if server else all_servers():
        names = []
        for player in one.players.values():
            is_now = [word for word, yes in (("host", player.id == one.host), ("racing", player.about.get("racing") is True), ("ready", player.about.get("ready") is True)) if yes]
            names.append("%d %s%s" % (player.id if server else player.serial, player.name, " (%s)" % ", ".join(is_now) if is_now else ""))
        lines.append("%s%d / %d players: %s" % ("" if server else called(one) + ", ", len(names), MOST_PLAYERS, ", ".join(names)))
    return "\n".join(lines) or "Nobody is on."


def shown(seconds):
    return "%d:%06.3f" % (seconds // 60, seconds % 60)


def list_laps(_rest, server, _asker):
    lines = []
    for one in [server] if server else all_servers():
        drove = sorted((player for player in one.players.values() if player.laps), key=lambda player: min(player.laps))
        if drove:
            lines.append("%s%s, best lap first:" % ("" if server else called(one) + ", ", one.raced))
            lines += ["%s  %s" % (player.name, "  ".join(shown(lap) for lap in player.laps)) for player in drove]
    return "\n".join(lines) or "No laps yet."


def find(who, server):
    """The player meant by a name or a number, and what to say if that isn't clear."""
    among = [player for one in ([server] if server else all_servers()) for player in one.players.values()]
    if not who:
        return None, "Say who: a name, or a number from /players."
    if who.isdecimal():
        found = [player for player in among if str(player.id if server else player.serial) == who]
    else:
        found = [player for player in among if player.name.lower() == who.lower()]
    if len(found) == 1:
        return found[0], ""
    if not found:
        return None, "Nobody here is %s. /players shows who is." % who
    return None, "There are %d of those. Use the number: %s." % (len(found), ", ".join(str(player.id if server else player.serial) for player in found))


def throw_out(player, why, how, asker):
    server = player.server
    player.tell({"is": "refused", "why": why})
    leave(player, "%s by %s" % (how, asker.name if asker else "the console"))
    player.writer.close()
    server.note("%s %s." % (player.name, how), asker)


def may_not(player, server, asker):
    """Why a player can't be sent away, if they can't."""
    if player is asker:
        return "That's you."
    if server and player.master:
        return "%s runs these servers and stays." % player.name
    return ""


def kick(who, server, asker):
    player, why = find(who, server)
    why = why or may_not(player, server, asker)
    if why:
        return why
    throw_out(player, "kicked", "was kicked", asker)
    return "%s was kicked, and can come back." % player.name


def ban(who, server, asker):
    """Goes by the address, as a name is changed in no time."""
    player, why = find(who, server)
    why = why or may_not(player, server, asker)
    if why:
        return why
    if server and any(player.place == other.place for other in server.players.values() if other is asker or server.has_rights(other)):
        return "%s has the same internet connection as you or the host, so a ban would shut you out too. /kick works." % player.name
    there = [other.name for one in ([server] if server else all_servers()) for other in one.players.values() if other is not player and other.place == player.place]
    if server:
        server.banned[player.place] = player.name
        throw_out(player, "banned", "was banned", asker)
        said = "%s was banned from this server for as long as it is open." % player.name
    else:
        bans[player.place] = {"name": player.name, "on": time.strftime("%Y-%m-%d")}
        throw_out(player, "barred", "was banned", asker)
        said = "%s was banned everywhere.%s" % (player.name, keep("bans.json", bans))
    return said + (" It goes for the whole internet connection, so also for %s." % ", ".join(there) if there else "")


def all_bans(server):
    """As (where it is written, address, name, how far it goes)."""
    found = [] if server else [(bans, place, one["name"], "everywhere, since %s" % one["on"]) for place, one in bans.items()]
    for one in [server] if server else all_servers():
        found += [(one.banned, place, name, "%s, by its host" % called(one)) for place, name in one.banned.items()]
    return found


def list_bans(_rest, server, _asker):
    found = all_bans(server)
    if not found:
        return "Nobody is banned%s." % (" from this server" if server else "")
    if server:
        return "Banned from this server: " + ", ".join("%d %s" % (i + 1, one[2]) for i, one in enumerate(found))
    return "\n".join("%d %s  %s" % (i + 1, one[2], one[3]) for i, one in enumerate(found))


def unban(who, server, _asker):
    found = all_bans(server)
    if not who:
        return "Say who: a name, or a number from /bans."
    if who.isdecimal():
        found = [one for i, one in enumerate(found) if str(i + 1) == who]
    else:
        found = [one for one in found if one[2].lower() == who.lower()]
    if not found:
        return "%s isn't banned. /bans shows who is." % who
    for where, place, _name, _far in found:
        where.pop(place, None)
    wrong = keep("bans.json", bans) if any(one[0] is bans for one in found) else ""
    return "%s can come back.%s" % (found[0][2], wrong)


def say(text, _server=None, _asker=None):
    """From the console to everybody."""
    text = clean(text, LONGEST_CHAT)
    if not text:
        return "Say what?"
    heard = 0
    for server in all_servers():
        server.tell({"is": "chat", "from": 0, "text": text})
        heard += len(server.players)
    log(None, "SERVER: " + text)
    return "%d heard it." % heard if heard else "Nobody is on to hear it."


# --- Lap times from Time Trial ---

def map_name(track):
    return clean(track, 40).replace("_", " ").title()


def lap_time(value):
    """Seconds, or 0 if it can't be a lap."""
    if isinstance(value, bool) or not isinstance(value, (int, float)) or not math.isfinite(value):
        return 0.0
    return float(value) if SHORTEST_LAP <= value <= LONGEST_LAP else 0.0


def take_times(message):
    """Keeps each player's best on each map. A map that has changed starts afresh."""
    who, name = clean(message.get("who"), 32), clean(message.get("name"), LONGEST_NAME) or "Player"
    laps = message.get("laps")
    if not who or not isinstance(laps, list):
        return "nonsense"
    better = False
    for lap in laps[:MOST_IN_A_POST]:
        lap = dictionary(lap)
        seconds, track, shape = lap_time(lap.get("time")), clean(lap.get("track"), 40), clean(lap.get("shape"), 20)
        if not seconds or not track or not shape:
            continue
        if not posts.take():
            return "busy"
        shapes = records.setdefault(track, {}) if track in records or len(records) < MOST_MAPS else {}
        # The shape sent in last is the last one here, and the oldest go.
        times = shapes[shape] = shapes.pop(shape, {})
        while len(shapes) > MOST_SHAPES:
            del shapes[next(iter(shapes))]
        if who in times and times[who]["time"] <= seconds:
            continue
        times[who] = {"name": name, "time": round(seconds, 3), "on": time.strftime("%Y-%m-%d")}
        if len(times) > MOST_TIMES:
            del times[max(times, key=lambda one: times[one]["time"])]
        better = True
        log(None, "%s sent in %s on %s" % (name, shown(seconds), map_name(track)))
    if better:
        keep("records.json", records)
    return "thanks"


# --- Ghosts from Time Trial and online races, for the racers to learn from ---

def as_folder(text):
    """Makes a name fit for a file, without a way out of the folder it goes in."""
    return re.sub(r'[\x00-\x1f/\\:*?"<>|]', "_", text).strip(" .") or "Player"


def block(size):
    return -(-size // BLOCK) * BLOCK


def taken_by(name):
    return sum(block(os.path.getsize(os.path.join(folder, file))) for folder, _folders, files in os.walk(place_of(name)) for file in files)


async def read_ghost(message, reader, kinds):
    """Its bytes, and what it says about itself, or why it is no good."""
    size, name = message.get("size"), clean(message.get("name"), LONGEST_NAME) or "Player"
    if isinstance(size, bool) or not isinstance(size, int) or not 0 < size <= BIGGEST_GHOST:
        return "nonsense"
    if not posts.take():
        return "busy"
    data = await asyncio.wait_for(reader.readexactly(size), SLOWEST_GHOST)
    try:
        # Its first line says what it is.
        head = dictionary(json.loads(data[:2000].split(b"\n", 1)[0]))
    except (ValueError, RecursionError):
        return "nonsense"
    kind, track, game, seconds = head.get("kind"), clean(head.get("map"), 40), clean(head.get("game"), 10), lap_time(head.get("time"))
    if kind not in kinds or not track or not game or not seconds:
        return "nonsense"
    return data, kind, name, track, as_folder(game), seconds


async def take_ghost(message, reader):
    ghost = await read_ghost(message, reader, GHOST_KINDS)
    return ghost if isinstance(ghost, str) else keep_ghost(*ghost)


async def share_ghost(message, reader):
    """ghosts/shared/NAME/3lap/MAP/K7QF [0.49.650].ghost. Returns its code, or why not."""
    global ghost_bytes
    ghost = await read_ghost(message, reader, SHARED_FOLDERS)
    if isinstance(ghost, str):
        return ghost
    data, kind, name, track, _game, seconds = ghost
    if kept_in is None or ghost_bytes + block(len(data)) > ROOM_FOR_GHOSTS:
        return "busy"
    folder = os.path.join(place_of("ghosts"), "shared", as_folder(name), SHARED_FOLDERS[kind], as_folder(track))
    try:
        os.makedirs(folder, exist_ok=True)
        for file in os.listdir(folder):
            fits = SHARED_FILE.fullmatch(file)
            if fits and os.path.getsize(os.path.join(folder, file)) == len(data):
                with open(os.path.join(folder, file), "rb") as same:
                    if same.read() == data:
                        # It has one already.
                        return {"is": "thanks", "code": fits[1]}
        code = None
        while code is None or code in shared:
            code = "".join(secrets.choice(CODE_LETTERS) for _ in range(CODE_LENGTH))
        thousandths = round(seconds * 1000)
        path = os.path.join(folder, "%s [%d.%02d.%03d].ghost" % (code, thousandths // 60000, thousandths // 1000 % 60, thousandths % 1000))
        with open(path + ".new", "wb") as file:
            file.write(data)
        os.replace(path + ".new", path)
        shared[code] = path
        ghost_bytes += block(len(data))
    except OSError as wrong:
        print("Can't share a ghost: %s" % wrong, flush=True)
        return "busy"
    log(None, "%s shared a ghost as %s: %s on %s" % (name, code, shown(seconds), map_name(track)))
    return {"is": "thanks", "code": code}


async def share_logo(message, reader):
    """logos/NAME/K7QF Night fox.logo. Returns its code, or why not. It is a list of shapes, and
    the game takes nothing in it for granted."""
    global logo_bytes
    size, name = message.get("size"), clean(message.get("name"), LONGEST_NAME) or "Player"
    if isinstance(size, bool) or not isinstance(size, int) or not 0 < size <= BIGGEST_LOGO:
        return "nonsense"
    if not posts.take():
        return "busy"
    data = await asyncio.wait_for(reader.readexactly(size), SLOWEST_GHOST)
    try:
        head = dictionary(json.loads(data[:1000].split(b"\n", 1)[0]))
    except (ValueError, RecursionError):
        return "nonsense"
    if head.get("kind") != "logo":
        return "nonsense"
    if kept_in is None or logo_bytes + block(len(data)) > ROOM_FOR_LOGOS:
        return "busy"
    called = as_folder(clean(head.get("name"), 30) or "Logo")
    folder = os.path.join(place_of("logos"), as_folder(name))
    try:
        os.makedirs(folder, exist_ok=True)
        for file in os.listdir(folder):
            fits = LOGO_FILE.fullmatch(file)
            if fits and os.path.getsize(os.path.join(folder, file)) == len(data):
                with open(os.path.join(folder, file), "rb") as same:
                    if same.read() == data:
                        # It has one already.
                        return {"is": "thanks", "code": fits[1]}
        code = None
        while code is None or code in logos:
            code = "".join(secrets.choice(CODE_LETTERS) for _ in range(CODE_LENGTH))
        path = os.path.join(folder, "%s %s.logo" % (code, called))
        with open(path + ".new", "wb") as file:
            file.write(data)
        os.replace(path + ".new", path)
        logos[code] = path
        logo_bytes += block(len(data))
    except OSError as wrong:
        print("Can't share a logo: %s" % wrong, flush=True)
        return "busy"
    log(None, "%s shared a logo as %s: %s" % (name, code, called))
    return {"is": "thanks", "code": code}


def fetch_logo(message):
    """What to tell somebody who typed in the code of a logo, and the logo, or why there is none."""
    if not looks.take():
        return "busy", b""
    try:
        with open(logos[message.get("code")], "rb") as file:
            data = file.read()
    except (KeyError, TypeError, OSError):
        return "no logo", b""
    return {"is": "logo", "size": len(data)}, data


def head_of(path):
    """What the first line of a ghost says, or nothing if it is gone."""
    try:
        written = os.stat(path).st_mtime_ns
        if heads.get(path, (0,))[0] != written:
            with open(path, "rb") as file:
                heads[path] = written, dictionary(json.loads(file.readline(2000)))
        return heads[path][1]
    except (OSError, ValueError, RecursionError):
        heads.pop(path, None)
        return {}


def is_fair(game):
    """Whether that version of the game has ships that turn like they do now."""
    try:
        return game == "dev" or [int(part) for part in str(game).split(".")] >= FAIR_SINCE
    except ValueError:
        return False


def best_ghosts(message):
    """The fastest ghosts on a map as it is now, by anybody. One player can have them all."""
    kind, track, shape = message.get("kind"), clean(message.get("map"), 40), message.get("shape")
    if kind not in LEADER_KINDS or not track:
        return "nonsense"
    if not looks.take():
        return "busy"
    found = []
    everybody = os.path.join(place_of("ghosts"), kind)
    for who in os.listdir(everybody) if kept_in and os.path.isdir(everybody) else ():
        folder = os.path.join(everybody, who, as_folder(track))
        for file in os.listdir(folder) if os.path.isdir(folder) else ():
            path = os.path.join(folder, file)
            head = head_of(path) if GHOST_FILE.fullmatch(file) else {}
            seconds = lap_time(head.get("time"))
            if seconds and head.get("shape") == shape and is_fair(head.get("game")):
                found.append((seconds, str(head.get("on")), who, clean(head.get("game"), 10), "/".join((kind, who, as_folder(track), file))))
    found.sort()
    return {"is": "top", "runs": [{"time": seconds, "on": on[:20], "by": who, "game": game, "file": file} for seconds, on, who, game, file in found[:LEADERS]]}


def fetch_ghost(message):
    """What to tell somebody who typed in a code or picked one of the best, and the ghost,
    or why there is none."""
    code, best = message.get("code"), message.get("file")
    if not looks.take():
        return "busy", b""
    try:
        # Only one that was on the list, so that nobody gets at any other file.
        path = os.path.join(place_of("ghosts"), *best.split("/")) if isinstance(best, str) else shared[code]
        if isinstance(best, str) and path not in heads:
            return "no ghost", b""
        with open(path, "rb") as file:
            data = file.read()
    except (KeyError, TypeError, OSError):
        return "no ghost", b""
    return {"is": "ghost", "size": len(data)}, data


def keep_ghost(data, kind, name, track, game, seconds):
    """ghosts/3lap/NAME/MAP/ghost1 [0.49.650] 0.17.ghost"""
    global ghost_bytes
    if kept_in is None:
        return "thanks"
    if ghost_bytes + block(len(data)) > ROOM_FOR_GHOSTS:
        return "busy"
    folder = os.path.join(place_of("ghosts"), kind, as_folder(name), as_folder(track))
    thousandths = round(seconds * 1000)
    try:
        os.makedirs(folder, exist_ok=True)
        # By time, those of this version of the game.
        there, last = [], 0
        for file in os.listdir(folder):
            fits = GHOST_FILE.fullmatch(file)
            if fits:
                last = max(last, int(fits[1]))
                if fits[5] == game:
                    there.append(((int(fits[2]) * 60 + int(fits[3])) * 1000 + int(fits[4]), os.path.join(folder, file)))
        there.sort()
        for time_of_it, path in there:
            if time_of_it == thousandths and os.path.getsize(path) == len(data):
                # Sent again, as the first thanks got lost.
                return "thanks"
        if len(there) >= MOST_GHOSTS:
            if there[-1][0] <= thousandths:
                return "thanks"
            slowest = there[-1][1]
            size = os.path.getsize(slowest)
            os.remove(slowest)
            ghost_bytes -= block(size)
        path = os.path.join(folder, "ghost%d [%d.%02d.%03d] %s.ghost" % (last + 1, thousandths // 60000, thousandths // 1000 % 60, thousandths % 1000, game))
        with open(path + ".new", "wb") as file:
            file.write(data)
        os.replace(path + ".new", path)
        ghost_bytes += block(len(data))
    except OSError as wrong:
        print("Can't keep a ghost: %s" % wrong, flush=True)
        return "busy"
    log(None, "%s sent in a ghost: %s on %s" % (name, shown(seconds), map_name(track)))
    return "thanks"


# --- Logs of games that crashed ---

async def take_crash(message, reader):
    """crashes/NAME/18.10.27 2026-12-25.log, by the clock of the player's computer"""
    global crash_bytes
    size, name, at = message.get("size"), clean(message.get("name"), LONGEST_NAME) or "Player", message.get("at")
    if isinstance(size, bool) or not isinstance(size, int) or not 0 < size <= BIGGEST_CRASH:
        return "nonsense"
    if not isinstance(at, str) or not CRASH_AT.fullmatch(at):
        return "nonsense"
    if not posts.take() or crash_bytes + block(size) > ROOM_FOR_CRASHES:
        return "busy"
    data = await asyncio.wait_for(reader.readexactly(size), SLOWEST_GHOST)
    if kept_in is None:
        return "thanks"
    folder = os.path.join(place_of("crashes"), as_folder(name))
    try:
        os.makedirs(folder, exist_ok=True)
        path, number = os.path.join(folder, at + ".log"), 1
        while os.path.exists(path):
            with open(path, "rb") as file:
                if file.read() == data:
                    # Sent again, as the first thanks got lost.
                    return "thanks"
            number += 1
            path = os.path.join(folder, "%s (%d).log" % (at, number))
        with open(path, "wb") as file:
            file.write(data)
        crash_bytes += block(size)
    except OSError as wrong:
        print("Can't keep a crash log: %s" % wrong, flush=True)
        return "busy"
    log(None, "%s sent in the log of a crash" % name)
    return "thanks"


# --- The newest version of the game ---

def fits(player, known):
    """Whether these files are the newest version's. No other one gets in, not even one that
    only the third number sets apart, as in 0.26.1 and 0.26.2."""
    return player.files == known["sum"]


def newest():
    """Its version, and one sum of all its files, which a game has to show to get in.
    "tools/Set version on the server.bat" puts it here. Without it anybody gets in."""
    path = os.path.join(kept_in or "", "newest.json")
    try:
        at = os.stat(path).st_mtime_ns
        if newest_known.get("at") != at:
            with open(path, "rb") as file:
                what = dictionary(json.load(file))
            newest_known.update(at=at, version=clean(what.get("version"), 10), sum=clean(what.get("sum"), 64))
    except (OSError, ValueError):
        newest_known.clear()
    return newest_known if kept_in and newest_known.get("sum") else {}


def list_records(_rest, server, _asker):
    lines = []
    for track in [server.settings.get("track")] if server else sorted(records):
        shapes = records.get(track) if isinstance(track, str) else None
        if shapes:
            best = sorted(list(shapes.values())[-1].values(), key=lambda one: one["time"])[:10]
            lines.append("Best laps in Time Trial on %s:" % map_name(track))
            lines += ["%d %s  %s" % (i + 1, one["name"], shown(one["time"])) for i, one in enumerate(best)]
    return "\n".join(lines) or "No times yet%s." % (" on this map" if server else "")


def forget(who, _server, _asker):
    gone = 0
    for shapes in records.values():
        for times in shapes.values():
            for one in [one for one in times if times[one]["name"].lower() == who.lower()]:
                del times[one]
                gone += 1
    return "%d times by %s are gone.%s" % (gone, who, keep("records.json", records)) if gone else "There are no times by %s." % (who or "nobody")


def reset(_rest, _server, _asker):
    """Puts the ghosts that count for the leaderboard aside, in ghosts/old/DATE."""
    aside = os.path.join(place_of("ghosts"), "old", time.strftime("%Y-%m-%d %H.%M.%S"))
    moved = 0
    try:
        for kind in LEADER_KINDS:
            folder = os.path.join(place_of("ghosts"), kind)
            if kept_in and os.path.isdir(folder):
                moved += sum(len(files) for _folder, _folders, files in os.walk(folder))
                os.makedirs(aside, exist_ok=True)
                os.replace(folder, os.path.join(aside, kind))
    except OSError as wrong:
        return "That didn't work: %s" % wrong
    heads.clear()
    return "The leaderboard is empty. Its %d ghosts are in %s now." % (moved, aside) if moved else "The leaderboard is empty already."


# Who a command is for.
ANYBODY, HOST, CONSOLE = range(3)
COMMANDS = {
    "players": (list_players, ANYBODY, "who is here"),
    "laps": (list_laps, ANYBODY, "lap times of this race, or the last one"),
    "records": (list_records, ANYBODY, "best laps sent in from Time Trial"),
    "kick": (kick, HOST, "NAME  sends somebody away, who can come back"),
    "ban": (ban, HOST, "NAME  sends somebody away for good"),
    "unban": (unban, HOST, "NAME  lets them back in"),
    "bans": (list_bans, HOST, "who is banned"),
    "say": (say, CONSOLE, "TEXT  tells everybody on all servers"),
    "forget": (forget, CONSOLE, "NAME  takes their times out of the records"),
    "reset": (reset, CONSOLE, "empties the leaderboard, and puts its ghosts aside"),
    "help": (say_help, ANYBODY, "this list"),
}
posts = Allowance(POSTS_A_SECOND, POSTS_AT_ONCE)
looks = Allowance(LOOKS_A_SECOND, LOOKS_AT_ONCE)
# What the newest version is, and when that was written down.
newest_known = {}


def place_of(name):
    return os.path.join(open_in, OPEN[name]) if open_in and name in OPEN else os.path.join(kept_in, name)


def keep(name, what):
    """Writes something down so that it is still there after a restart. Returns what is
    wrong, if it can't."""
    if kept_in is None:
        return " It is forgotten when the server restarts."
    path = place_of(name)
    try:
        with open(path + ".new", "w", encoding="utf-8") as file:
            json.dump(what, file, ensure_ascii=False, indent=1)
        os.replace(path + ".new", path)
    except OSError as wrong:
        print("Can't write %s: %s" % (path, wrong), flush=True)
        return " It can't be written down, so it is forgotten when the server restarts."
    return ""


def kept(name):
    path = place_of(name)
    try:
        with open(path, encoding="utf-8") as file:
            return dictionary(json.load(file))
    except FileNotFoundError:
        return {}
    except (OSError, ValueError) as wrong:
        # It is put aside, so that somebody can still look at it.
        print("Can't read %s: %s" % (path, wrong), flush=True)
        try:
            os.replace(path, path + ".bad")
        except OSError:
            pass
        return {}


async def console(reader, writer):
    """Somebody on the machine itself, with `agr`. A line that starts with a / is a
    command, and any other goes to everybody."""
    try:
        while True:
            line = await reader.readline()
            if not line.endswith(b"\n"):
                break
            text = clean(line.decode("utf-8", "replace"), LONGEST_CHAT + 20)
            if text == "/watch":
                consoles.add(writer)
                answer = "\n".join(past)
            elif text.startswith("/"):
                answer = command(text[1:])
            else:
                answer = say(text) if text else ""
            if answer:
                writer.write(answer.encode() + b"\n")
            await writer.drain()
    except (ConnectionError, ValueError, OSError):
        pass
    finally:
        consoles.discard(writer)
        writer.close()


async def read_line(reader, seconds):
    line = await asyncio.wait_for(reader.readline(), seconds)
    if not line.endswith(b"\n"):
        return None
    try:
        return dictionary(json.loads(line))
    except (ValueError, RecursionError):
        return {}


async def serve(reader, writer):
    place = writer.get_extra_info("peername")[0]
    if places.get(place, 0) >= MOST_FROM_ONE_PLACE:
        writer.close()
        return
    places[place] = places.get(place, 0) + 1
    player = Player(writer, place)
    try:
        writer.get_extra_info("socket").setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        message = await read_line(reader, FIRST_WORD)
        if message is None:
            return
        if message.get("do") == "ghost":
            why = "barred" if place in bans else await take_ghost(message, reader)
        elif message.get("do") == "share":
            why = "barred" if place in bans else await share_ghost(message, reader)
        elif message.get("do") == "top":
            why = best_ghosts(message)
        elif message.get("do") == "fetch":
            why, file = fetch_ghost(message)
        elif message.get("do") == "share logo":
            why = "barred" if place in bans else await share_logo(message, reader)
        elif message.get("do") == "fetch logo":
            why, file = fetch_logo(message)
        elif message.get("do") == "crash":
            why = "barred" if place in bans else await take_crash(message, reader)
        else:
            why = enter(player, message)
        if isinstance(why, dict):
            player.tell(why)
            if why["is"] in ("ghost", "logo"):
                writer.write(file)
            await asyncio.wait_for(writer.drain(), SLOWEST_GHOST)
            # The other side hangs up once it has everything.
            await asyncio.wait_for(reader.read(1), SLOWEST_GHOST)
            return
        if why == "thanks":
            player.tell({"is": "thanks"})
            await asyncio.wait_for(writer.drain(), 5.0)
            return
        if why:
            player.tell(refusal(why))
            await asyncio.wait_for(writer.drain(), 5.0)
            return
        while player.server:
            message = await read_line(reader, SILENCE_RACING if player.says_bye and player.server.race is not None and player.about.get("racing") is True else SILENCE)
            if message is None or not player.lines.take():
                break
            follow(player, message)
            if player.unproven:
                # That should have been the key.
                player.tell(refusal("version"))
                break
    except (asyncio.TimeoutError, ConnectionError, EOFError, ValueError, OSError):
        # Silent, gone, or a line that never ends. A ghost that stops halfway is an
        # IncompleteReadError, which is an EOFError.
        pass
    finally:
        leave(player, dropped=True)
        places[place] -= 1
        if places[place] <= 0:
            del places[place]
        writer.close()


class Ships(asyncio.DatagramProtocol):
    def connection_made(self, transport):
        self.transport = transport

    def datagram_received(self, data, address):
        if len(data) < 9 or len(data) > LONGEST_PACKET:
            return
        player = by_token.get(data[:8])
        # Only from where the player's other connection comes from, so that nobody can
        # have a server's traffic sent somewhere else.
        if player is None or address[0] != player.place or not player.packets.take():
            return
        player.address = address
        if data[8] == 0:
            self.transport.sendto(b"\x00" + data[9:41], address)
        elif data[8] == 1:
            player.server.report(player, data[9:], self.transport)

    def error_received(self, _error):
        pass


async def main():
    global kept_in, open_in, host_key, ghost_bytes, logo_bytes, crash_bytes
    said = argparse.ArgumentParser(description="Brings AGR players together.")
    said.add_argument("--host", default="0.0.0.0")
    said.add_argument("--port", type=int, default=24680)
    said.add_argument("--keep", help="the folder to write bans, lap times, ghosts and crash logs down in")
    said.add_argument("--open", help="the folder with folders called ghosts, lap_times and crashes, to keep those apart from the rest")
    said.add_argument("--key", help="a file with what lets its owner host on every server")
    said.add_argument("--console", help="where `agr` reaches it: a socket, or an address:port to try it out")
    said = said.parse_args()
    if said.keep:
        kept_in, open_in = said.keep, said.open
        bans.update(kept("bans.json"))
        records.update(kept("records.json"))
        ghost_bytes, logo_bytes, crash_bytes = taken_by("ghosts"), taken_by("logos"), taken_by("crashes")
        for folder, _folders, files in os.walk(os.path.join(place_of("ghosts"), "shared")):
            shared.update((file[:CODE_LENGTH], os.path.join(folder, file)) for file in files if SHARED_FILE.fullmatch(file))
        for folder, _folders, files in os.walk(place_of("logos")):
            logos.update((file[:CODE_LENGTH], os.path.join(folder, file)) for file in files if LOGO_FILE.fullmatch(file))
    if said.key:
        with open(said.key, "rb") as file:
            host_key = file.read().strip() or None
    if said.console:
        address, colon, port = said.console.rpartition(":")
        if colon:
            await asyncio.start_server(console, address, int(port))
        else:
            await asyncio.start_unix_server(console, said.console)
    loop = asyncio.get_running_loop()
    await loop.create_datagram_endpoint(Ships, local_addr=(said.host, said.port))
    door = await asyncio.start_server(serve, said.host, said.port, limit=LONGEST_LINE)
    print("AGR server on port %d" % said.port, flush=True)
    looking = asyncio.create_task(look_for_newer())
    async with door:
        await asyncio.gather(door.serve_forever(), looking)


if __name__ == "__main__":
    try:
        asyncio.run(main())
    except KeyboardInterrupt:
        pass
