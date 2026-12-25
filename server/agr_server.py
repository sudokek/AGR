#!/usr/bin/env python3
"""Brings AGR players together. A room has a code, and whatever one player in it sends
goes to the others through here, so nobody needs to open a port and nobody learns where
the others are. Rooms live in memory only: nothing is written down.

    python3 agr_server.py [--host ::] [--port 24680]

Control messages are lines of JSON over TCP. Where the ships are comes over UDP on the
same port, as it is out of date a moment later anyway:
    to the server:    8 bytes that say who it is, 1 byte kind, the rest
    from the server:  1 byte kind, the rest
Kind 0 is a ping, which comes straight back. Kind 1 is a report, which goes to everybody
in the room together with the others that came in just then, each as 1 byte who it is
from, 1 byte how many milliseconds it waited here, 2 bytes how long it is, and itself.
It needs nothing but Python 3.8 or newer."""

import argparse
import asyncio
import json
import secrets
import socket
import time

PROTOCOL = 1
MOST_ROOMS = 200
MOST_PLAYERS = 32
# Enough for a full room in one house.
MOST_FROM_ONE_PLACE = 40
# Letters that can't be taken for one another.
LETTERS = "ABCDEFGHJKMNPQRSTUVWXYZ"
CODE_LENGTH = 4
LONGEST_LINE = 16384
LONGEST_PACKET = 1100
LONGEST_BUNDLE = 1200
# Seconds reports are gathered before they go out together. In a full room that makes
# 2 thousand packets a second out of 30 thousand.
GATHER = 1 / 60
# How much one player may send in a second, and in one go.
LINES_A_SECOND, LINES_AT_ONCE = 20.0, 60.0
PACKETS_A_SECOND, PACKETS_AT_ONCE = 90.0, 180.0
# Seconds without a word after which a player is gone. The game says something every 4,
# but not while it loads a track.
SILENCE = 30.0
# Seconds somebody gets to say what they want.
FIRST_WORD = 8.0
# Bytes waiting for a player who doesn't take them.
MOST_WAITING = 262144

rooms = {}
by_token = {}
places = {}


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
        self.room = None
        self.about = {}
        self.token = secrets.token_bytes(8)
        self.address = None
        self.heard = time.monotonic()
        self.lines = Allowance(LINES_A_SECOND, LINES_AT_ONCE)
        self.packets = Allowance(PACKETS_A_SECOND, PACKETS_AT_ONCE)

    def tell(self, message):
        if self.writer.is_closing():
            return
        if self.writer.transport.get_write_buffer_size() > MOST_WAITING:
            self.writer.close()
            return
        self.writer.write(json.dumps(message, separators=(",", ":")).encode() + b"\n")


class Room:
    def __init__(self, code, game):
        self.code = code
        self.game = game
        self.players = {}
        self.settings = {}
        # What the host said to start it, while there is one.
        self.race = None
        # The numbers of those who left during it, which nobody else gets meanwhile.
        self.gone = set()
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
        player.id = next(n for n in range(1, 256) if n not in self.players and n not in self.gone)
        player.room = self
        self.players[player.id] = player
        by_token[player.token] = player


def dictionary(value):
    return value if isinstance(value, dict) else {}


def new_code():
    while True:
        code = "".join(secrets.choice(LETTERS) for _ in range(CODE_LENGTH))
        if code not in rooms:
            return code


def enter(player, message):
    """The first message: a room of one's own, or somebody else's. Returns why not."""
    if message.get("protocol") != PROTOCOL:
        return "version"
    game = str(message.get("game", ""))[:64]
    player.about = dictionary(message.get("about"))
    if message.get("do") == "host":
        if len(rooms) >= MOST_ROOMS:
            return "busy"
        room = Room(new_code(), game)
        room.settings = dictionary(message.get("settings"))
        rooms[room.code] = room
    elif message.get("do") == "join":
        room = rooms.get(str(message.get("code", "")).upper())
        if room is None:
            return "no room"
        if room.game != game:
            return "version"
        if len(room.players) >= MOST_PLAYERS or len(room.players) + len(room.gone) >= 255:
            return "full"
    else:
        return "nonsense"
    room.add(player)
    player.tell({"is": "in", "code": room.code, "you": player.id, "token": player.token.hex(), "settings": room.settings, "race": room.race,
                 "players": {str(n): other.about for n, other in room.players.items()}})
    room.tell({"is": "joined", "id": player.id, "about": player.about}, player)
    return ""


def follow(player, message):
    """Everything after that. The host is always player 1."""
    room = player.room
    do = message.get("do")
    if do == "say":
        said = {"is": "said", "from": player.id, "what": dictionary(message.get("what"))}
        to = message.get("to")
        if to is None:
            room.tell(said, player)
        elif isinstance(to, int) and to in room.players:
            room.players[to].tell(said)
    elif do == "about":
        player.about = dictionary(message.get("about"))
        room.tell({"is": "about", "id": player.id, "about": player.about}, player)
    elif player.id == 1 and do == "settings":
        room.settings = dictionary(message.get("settings"))
        room.tell({"is": "settings", "settings": room.settings}, player)
    elif player.id == 1 and do == "start":
        room.race = dictionary(message.get("race"))
        room.gone.clear()
        room.tell({"is": "start", "race": room.race})
    elif player.id == 1 and do == "over":
        room.race = None
        room.gone.clear()
        room.tell({"is": "over"}, player)


def leave(player):
    by_token.pop(player.token, None)
    room = player.room
    if room is None:
        return
    player.room = None
    room.players.pop(player.id, None)
    if player.id == 1:
        # Without the host there is no race.
        rooms.pop(room.code, None)
        for other in list(room.players.values()):
            other.tell({"is": "closed"})
            other.room = None
            by_token.pop(other.token, None)
            other.writer.close()
    else:
        if room.race is not None:
            room.gone.add(player.id)
        room.tell({"is": "left", "id": player.id})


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
        why = enter(player, message)
        if why:
            player.tell({"is": "refused", "why": why})
            await asyncio.wait_for(writer.drain(), 5.0)
            return
        while player.room:
            message = await read_line(reader, SILENCE)
            if message is None or not player.lines.take():
                break
            follow(player, message)
    except (asyncio.TimeoutError, ConnectionError, ValueError, OSError):
        # Silent, gone, or a line that never ends.
        pass
    finally:
        leave(player)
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
        # have a room's traffic sent somewhere else.
        if player is None or address[0] != player.place or not player.packets.take():
            return
        player.address = address
        if data[8] == 0:
            self.transport.sendto(b"\x00" + data[9:41], address)
        elif data[8] == 1:
            player.room.report(player, data[9:], self.transport)

    def error_received(self, _error):
        pass


async def main():
    said = argparse.ArgumentParser(description="Brings AGR players together.")
    said.add_argument("--host", default="0.0.0.0")
    said.add_argument("--port", type=int, default=24680)
    said = said.parse_args()
    loop = asyncio.get_running_loop()
    await loop.create_datagram_endpoint(Ships, local_addr=(said.host, said.port))
    server = await asyncio.start_server(serve, said.host, said.port, limit=LONGEST_LINE)
    print("AGR server on port %d" % said.port, flush=True)
    async with server:
        await server.serve_forever()


if __name__ == "__main__":
    try:
        asyncio.run(main())
    except KeyboardInterrupt:
        pass
